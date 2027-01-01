import Foundation

/// Output of one terminal, waiting to be drawn. Bytes leave in the order they came, in small
/// slices so the main thread stays smooth, and are acknowledged only after they were fed.
public struct TerminalOutputQueue {
    /// The most bytes to feed at once.
    public static let sliceBytes = 16 * 1024
    /// The most bytes to acknowledge at once (CONTRACT.md, flow control).
    public static let ackBytes = 32 * 1024

    private var chunks: [Data] = []
    private var first = 0
    private var offset = 0
    public private(set) var waiting = 0
    public private(set) var unacknowledged = 0

    public init() {}

    public var isEmpty: Bool { waiting == 0 }

    public mutating func append(_ data: Data) {
        guard !data.isEmpty else { return }
        chunks.append(data)
        waiting += data.count
    }

    /// The next slice to feed, or nil when nothing is waiting.
    public mutating func next() -> Data? {
        guard first < chunks.count else { return nil }
        let chunk = chunks[first]
        let start = chunk.startIndex + offset
        let end = min(start + Self.sliceBytes, chunk.endIndex)
        let slice = chunk[start..<end]
        waiting -= slice.count
        if end == chunk.endIndex {
            first += 1
            offset = 0
            if first == chunks.count {
                chunks.removeAll(keepingCapacity: true)
                first = 0
            } else if first >= 64 {
                chunks.removeFirst(first)
                first = 0
            }
        } else {
            offset += slice.count
        }
        return slice
    }

    /// Call after a slice was fed. Returns how many bytes to acknowledge now, or nil to wait.
    /// The rest is always acknowledged once nothing is waiting, so the core never stalls.
    public mutating func fed(_ count: Int) -> Int? {
        unacknowledged += count
        guard unacknowledged > 0, isEmpty || unacknowledged + Self.sliceBytes > Self.ackBytes else { return nil }
        defer { unacknowledged = 0 }
        return unacknowledged
    }
}
