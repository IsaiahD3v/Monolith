// Small helpers for places and ranges in a text.

import Foundation

extension Int {
    func clamped(_ low: Int, _ high: Int) -> Int { Swift.max(low, Swift.min(self, high)) }
}

extension NSRange {
    public var end: Int { location + length }
}

extension NSString {
    /// Reads UTF-16 units in pieces. One call per character is far too slow for a large file.
    func forEachChunk(in range: NSRange, _ body: (_ base: Int, _ units: UnsafeBufferPointer<UInt16>) -> Void) {
        let size = 16_384
        var buffer = [UInt16](repeating: 0, count: min(size, range.length))
        var at = range.location
        while at < range.end {
            let count = min(size, range.end - at)
            buffer.withUnsafeMutableBufferPointer { pointer in
                getCharacters(pointer.baseAddress!, range: NSRange(location: at, length: count))
                body(at, UnsafeBufferPointer(start: pointer.baseAddress!, count: count))
            }
            at += count
        }
    }

    /// All UTF-16 units of a range.
    func units(_ range: NSRange) -> [UInt16] {
        var units = [UInt16](repeating: 0, count: range.length)
        if range.length > 0 {
            units.withUnsafeMutableBufferPointer { getCharacters($0.baseAddress!, range: range) }
        }
        return units
    }
}

extension NSString {
    /// The range without half a character at either end.
    func whole(_ range: NSRange) -> NSRange {
        var (start, end) = (range.location, range.end)
        if start < end, UTF16.isTrailSurrogate(character(at: start)) { start += 1 }
        if end > start, UTF16.isLeadSurrogate(character(at: end - 1)) { end -= 1 }
        return NSRange(location: start, length: end - start)
    }
}
