import Foundation
#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

/// Finds and checks what was left behind by a crash.
extension Journal {
    /// What the last run left behind. Call `remove` for each once its text is safe.
    public static func left(in folder: URL) -> [(url: URL, unsaved: UnsavedText)] {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "bin" }.sorted { $0.path < $1.path }.compactMap { url in
            guard let data = try? Data(contentsOf: url), let unsaved = read(data) else {
                try? FileManager.default.removeItem(at: url) // nothing was in it yet
                return nil
            }
            return (url, unsaved)
        }
    }

    static func read(_ data: Data) -> UnsavedText? {
        data.withUnsafeBytes { bytes -> UnsavedText? in
            guard bytes.count >= headerSize, bytes.loadUnaligned(as: UInt64.self).littleEndian == magic else { return nil }
            let numbers = (0..<6).map { Int(Int64(littleEndian: bytes.loadUnaligned(fromByteOffset: 16 + 8 * $0, as: Int64.self))) }
            let lengths = numbers[3...]
            guard numbers.allSatisfy({ (0...largest).contains($0) }), headerSize + lengths.reduce(0, +) <= bytes.count else { return nil }
            let end = headerSize + lengths.reduce(0, +)
            guard checksum(UnsafeRawBufferPointer(rebasing: bytes[16..<end])) == UInt64(littleEndian: bytes.loadUnaligned(fromByteOffset: 8, as: UInt64.self))
            else { return nil }
            var at = headerSize
            let parts = lengths.map { length -> String in
                defer { at += length }
                return String(decoding: bytes[at..<at + length], as: UTF8.self)
            }
            return UnsavedText(path: parts[0], version: parts[1], start: numbers[0], removed: numbers[1], inserted: parts[2], cursor: numbers[2])
        }
    }

    static func checksum(_ bytes: UnsafeRawBufferPointer) -> UInt64 {
        var sum: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in bytes { sum = (sum ^ UInt64(byte)) &* 0x100_0000_01b3 }
        return sum
    }
}
