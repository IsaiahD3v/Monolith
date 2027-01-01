import Foundation

/// One replacement in a text, in UTF-16 units.
public struct TextEdit: Equatable, Sendable {
    public var range: NSRange
    public var text: String

    public init(_ range: NSRange, _ text: String) {
        self.range = range
        self.text = text
    }

    /// The small edits that turn `old` into `new`, from the last one to the first, so each can be applied
    /// as it is. A file that changed on disk is loaded this way: untouched text keeps its cursor,
    /// scroll position and undo steps.
    ///
    /// It pairs the lines that appear exactly once on both sides and replaces only what lies between them.
    public static func changes(from old: NSString, to new: NSString) -> [TextEdit] {
        let a = old.units(NSRange(location: 0, length: old.length))
        let b = new.units(NSRange(location: 0, length: new.length))
        let whole = trimmed(a, 0..<a.count, b, 0..<b.count)
        if whole.a.isEmpty && whole.b.isEmpty { return [] }

        var pieces: [(a: Range<Int>, b: Range<Int>)] = []
        var fromA = whole.a.lowerBound, fromB = whole.b.lowerBound
        for line in commonLines(a, whole.a, b, whole.b) {
            pieces.append((fromA..<line.a.lowerBound, fromB..<line.b.lowerBound))
            (fromA, fromB) = (line.a.upperBound, line.b.upperBound)
        }
        pieces.append((fromA..<whole.a.upperBound, fromB..<whole.b.upperBound))
        pieces = pieces.map { trimmed(a, $0.a, b, $0.b) }.filter { !$0.a.isEmpty || !$0.b.isEmpty }
        // Hundreds of separate edits mean another text. One big edit is quicker then.
        if pieces.count > 200 { pieces = [whole] }

        return pieces.reversed().map { piece in
            TextEdit(NSRange(location: piece.a.lowerBound, length: piece.a.count),
                     String(decoding: b[piece.b], as: UTF16.self))
        }
    }

    /// Where a selection ends up after `edits`, given from the last one to the first.
    /// Text that was selected stays selected. A cursor inside replaced text goes to the nearest place left.
    public static func move(_ range: NSRange, by edits: [TextEdit]) -> NSRange {
        let start = move(range.location, by: edits)
        let end = range.length == 0 ? start : max(start, move(range.end, by: edits))
        return NSRange(location: start, length: end - start)
    }

    /// Text put in exactly at `offset` lands after it, or before it when `pushed` is true.
    public static func move(_ offset: Int, by edits: [TextEdit], pushed: Bool = false) -> Int {
        var result = offset
        for edit in edits where edit.range.location < offset || (pushed && edit.range == NSRange(location: offset, length: 0)) {
            let newLength = edit.text.utf16.count
            if edit.range.end <= offset {
                result += newLength - edit.range.length
            } else {
                result += min(offset - edit.range.location, newLength) - (offset - edit.range.location)
            }
        }
        return result
    }

    /// One edit that does the same as `edits`, given from the last one to the first.
    public static func joined(_ edits: [TextEdit], in text: NSString) -> TextEdit? {
        guard let first = edits.last, let last = edits.first else { return nil }
        let result = NSMutableString(string: "")
        var at = first.range.location
        for edit in edits.reversed() {
            result.append(text.substring(with: NSRange(location: at, length: edit.range.location - at)))
            result.append(edit.text)
            at = edit.range.end
        }
        let range = NSRange(location: first.range.location, length: last.range.end - first.range.location)
        return TextEdit(range, result as String)
    }

    /// Drops what both sides share at the start and the end, without cutting a surrogate pair in two.
    private static func trimmed(_ a: [UInt16], _ ra: Range<Int>, _ b: [UInt16], _ rb: Range<Int>)
        -> (a: Range<Int>, b: Range<Int>) {
        var (a0, a1, b0, b1) = (ra.lowerBound, ra.upperBound, rb.lowerBound, rb.upperBound)
        while a0 < a1, b0 < b1, a[a0] == b[b0] { a0 += 1; b0 += 1 }
        if a0 > ra.lowerBound, b0 > rb.lowerBound, UTF16.isLeadSurrogate(a[a0 - 1]) { a0 -= 1; b0 -= 1 }
        while a1 > a0, b1 > b0, a[a1 - 1] == b[b1 - 1] { a1 -= 1; b1 -= 1 }
        if a1 < ra.upperBound, b1 < rb.upperBound, UTF16.isTrailSurrogate(a[a1]) { a1 += 1; b1 += 1 }
        return (a0..<a1, b0..<b1)
    }

    private static func commonLines(_ a: [UInt16], _ ra: Range<Int>, _ b: [UInt16], _ rb: Range<Int>)
        -> [(a: Range<Int>, b: Range<Int>)] {
        func lines(_ units: [UInt16], _ range: Range<Int>) -> [Range<Int>] {
            var result: [Range<Int>] = [], start = range.lowerBound
            for i in range where units[i] == 10 { result.append(start..<i + 1); start = i + 1 }
            if start < range.upperBound { result.append(start..<range.upperBound) }
            return result
        }
        /// Each line that appears exactly once, with its position.
        func single(_ units: [UInt16], _ lines: [Range<Int>]) -> [ArraySlice<UInt16>: Int] {
            var seen: [ArraySlice<UInt16>: Int] = [:]
            for (i, line) in lines.enumerated() { seen[units[line]] = seen[units[line]] == nil ? i : -1 }
            return seen.filter { $0.value >= 0 }
        }
        let linesA = lines(a, ra), linesB = lines(b, rb)
        guard linesA.count > 1, linesB.count > 1 else { return [] }
        let inB = single(b, linesB)
        let pairs = single(a, linesA)
            .compactMap { line, i in inB[line].map { (a: i, b: $0) } }
            .sorted { $0.a < $1.a }
        return longestRising(pairs).map { (linesA[$0.a], linesB[$0.b]) }
    }

    /// The longest run of pairs that also keeps its order on the `b` side.
    private static func longestRising(_ pairs: [(a: Int, b: Int)]) -> [(a: Int, b: Int)] {
        var tails: [Int] = []                                   // the best last pair for each length
        var previous = [Int](repeating: -1, count: pairs.count)
        for i in pairs.indices {
            var low = 0, high = tails.count
            while low < high {
                let middle = (low + high) / 2
                if pairs[tails[middle]].b < pairs[i].b { low = middle + 1 } else { high = middle }
            }
            if low > 0 { previous[i] = tails[low - 1] }
            if low == tails.count { tails.append(i) } else { tails[low] = i }
        }
        var result: [(a: Int, b: Int)] = []
        var i = tails.last ?? -1
        while i >= 0 { result.append(pairs[i]); i = previous[i] }
        return result.reversed()
    }
}
