import Foundation
#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

/// Keeps the unsaved part of one file where a crash can't take it: a small file in the caches folder that is
/// mapped into memory. Writing it is a copy of a few bytes, without a system call and without waiting for the disk.
///
///     0   magic, 8 bytes. Written last, and cleared first, so half an entry never counts
///     8   checksum of everything after it
///     16  start, removed, cursor, and the lengths of path, version and text in bytes: 8 bytes each
///     64  zeroes up to 128, then path, version and text as UTF-8
///
/// The file has room for 4 KB from the start and doubles when that is too little.
public final class Journal {
    static let magic: UInt64 = 0x314E_5255_4F4A_4E4D // "MNJOURN1"
    static let headerSize = 128
    static let smallest = 4096

    /// More than this isn't kept. The largest file that opens is 20 MB.
    static let largest = 64 << 20

    public let url: URL
    private let descriptor: Int32
    private var memory: UnsafeMutableRawPointer
    private var size: Int

    /// Nil if the file can't be made.
    public init?(in folder: URL) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        url = folder.appendingPathComponent(UUID().uuidString + ".bin")
        // Only the user may read it: it holds what they typed.
        descriptor = open(url.path, O_RDWR | O_CREAT | O_EXCL | O_CLOEXEC, 0o600)
        guard descriptor >= 0 else { return nil }
        guard let memory = Self.map(descriptor, Self.smallest) else {
            close(descriptor)
            unlink(url.path)
            return nil
        }
        (self.memory, size) = (memory, Self.smallest)
    }

    deinit {
        munmap(memory, size)
        close(descriptor)
    }

    static func map(_ descriptor: Int32, _ size: Int) -> UnsafeMutableRawPointer? {
        // The room is taken on the disk now: writing to a mapped file on a full disk would end the app.
        guard reserve(descriptor, size), ftruncate(descriptor, off_t(size)) == 0 else { return nil }
        let memory = mmap(nil, size, PROT_READ | PROT_WRITE, MAP_SHARED, descriptor, 0)
        return memory == MAP_FAILED ? nil : memory
    }

    private static func reserve(_ descriptor: Int32, _ size: Int) -> Bool {
        #if canImport(Darwin)
        var info = stat()
        guard fstat(descriptor, &info) == 0 else { return false }
        if info.st_size >= off_t(size) { return true }
        var room = fstore_t(fst_flags: UInt32(F_ALLOCATEALL), fst_posmode: F_PEOFPOSMODE, fst_offset: 0,
                            fst_length: off_t(size) - info.st_size, fst_bytesalloc: 0)
        return fcntl(descriptor, F_PREALLOCATE, &room) != -1
        #else
        return posix_fallocate(descriptor, 0, off_t(size)) == 0
        #endif
    }

    /// Replaces what the journal holds. False: there was no room, and it holds nothing now.
    @discardableResult
    public func write(_ unsaved: UnsavedText) -> Bool {
        memory.storeBytes(of: 0, as: UInt64.self)
        let parts = [Array(unsaved.path.utf8), Array(unsaved.version.utf8), Array(unsaved.inserted.utf8)]
        let needed = Self.headerSize + parts.reduce(0) { $0 + $1.count }
        guard needed <= Self.largest, needed <= size || grow(to: needed) else { return false }

        let numbers = [unsaved.start, unsaved.removed, unsaved.cursor] + parts.map(\.count)
        for (i, number) in numbers.enumerated() { memory.storeBytes(of: Int64(number).littleEndian, toByteOffset: 16 + 8 * i, as: Int64.self) }
        var at = Self.headerSize
        for part in parts {
            part.withUnsafeBytes { bytes in
                if let from = bytes.baseAddress { (memory + at).copyMemory(from: from, byteCount: bytes.count) }
            }
            at += part.count
        }
        let sum = Self.checksum(UnsafeRawBufferPointer(start: memory + 16, count: needed - 16))
        memory.storeBytes(of: sum.littleEndian, toByteOffset: 8, as: UInt64.self)
        memory.storeBytes(of: Self.magic.littleEndian, as: UInt64.self)
        return true
    }

    private func grow(to needed: Int) -> Bool {
        var wanted = size
        while wanted < needed { wanted *= 2 }
        guard let larger = Self.map(descriptor, wanted) else { return false }
        munmap(memory, size)
        (memory, size) = (larger, wanted)
        return true
    }

    /// The text was saved, or the user doesn't want it.
    public func remove() { unlink(url.path) }
}
