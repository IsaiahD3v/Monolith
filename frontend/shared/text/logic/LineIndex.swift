import Foundation

/// Where every line starts, in UTF-16 units, so offsets and line numbers convert quickly in a large file.
/// Lines end at `\n` only, like in the core. Line and column numbers start at 1.
public struct LineIndex: Equatable, Sendable {
    private var starts: [Int] = [0]
    public private(set) var length = 0

    public init() {}

    public init(_ text: NSString) {
        starts += LineIndex.starts(in: text, NSRange(location: 0, length: text.length))
        length = text.length
    }

    public var lineCount: Int { starts.count }

    /// The line that holds `offset`. An offset past either end counts as the nearest one inside.
    public func line(at offset: Int) -> Int {
        firstStart(after: offset, from: 0).clamped(1, starts.count)
    }

    public func start(ofLine line: Int) -> Int {
        starts[line.clamped(1, starts.count) - 1]
    }

    /// The line with its `\n`.
    public func range(ofLine line: Int) -> NSRange {
        let line = line.clamped(1, starts.count)
        let end = line < starts.count ? starts[line] : length
        return NSRange(location: starts[line - 1], length: end - starts[line - 1])
    }

    /// Whole lines around `range`, with the last `\n`.
    public func lines(around range: NSRange) -> NSRange {
        let first = start(ofLine: line(at: range.location))
        let last = self.range(ofLine: line(at: max(range.location, range.end - 1)))
        return NSRange(location: first, length: last.end - first)
    }

    /// Where the cursor goes for a line and column. Numbers that are too large stop at the end of the line or file.
    public func offset(line: Int, column: Int = 1) -> Int {
        if line > starts.count { return length }
        let range = self.range(ofLine: line)
        let end = line < starts.count ? range.end - 1 : range.end
        return min(range.location + max(column, 1) - 1, end)
    }

    public func column(at offset: Int) -> Int {
        let offset = offset.clamped(0, length)
        return offset - start(ofLine: line(at: offset)) + 1
    }

    /// Follows an edit: `newLength` units of `text` (the text after the edit) now stand where `old` was.
    public mutating func replaced(_ old: NSRange, newLength: Int, in text: NSString) {
        let delta = newLength - old.length
        let first = firstStart(after: old.location, from: 0)
        let last = firstStart(after: old.end, from: first)
        let added = LineIndex.starts(in: text, NSRange(location: old.location, length: newLength))
        if delta != 0 {
            for i in last..<starts.count { starts[i] += delta }
        }
        starts.replaceSubrange(first..<last, with: added)
        length += delta
    }

    /// The index in `starts` of the first line that starts after `offset`.
    private func firstStart(after offset: Int, from: Int) -> Int {
        var low = from, high = starts.count
        while low < high {
            let middle = (low + high) / 2
            if starts[middle] > offset { high = middle } else { low = middle + 1 }
        }
        return low
    }

    private static func starts(in text: NSString, _ range: NSRange) -> [Int] {
        var found: [Int] = []
        text.forEachChunk(in: range) { base, units in
            for i in 0..<units.count where units[i] == 10 { found.append(base + i + 1) }
        }
        return found
    }
}
