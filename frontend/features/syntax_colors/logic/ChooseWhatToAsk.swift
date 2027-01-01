import Foundation

/// Chooses the next part of the text to ask about.
extension HighlightPlan {
    /// The next part to ask the core about, or nil when there is nothing to do or an answer is on its way.
    /// `ahead` adds the margin around the screen: while scrolling, or when typing has paused.
    public mutating func next(visible: NSRange, ahead: Bool, _ text: NSString, _ lines: LineIndex) -> Request? {
        guard waiting == nil, text.length > 0 else { return nil }
        if let dirty {
            let above = NSRange(location: window.location, length: dirty.location - window.location)
            let start = safeEnd(above, text, lines) ?? sliceStart(for: dirty.location, text, lines)
            let end = min(window.end, around(dirty, HighlightPlan.look, text, lines).end)
            if end - start <= HighlightPlan.maxSlice {
                return ask(NSRange(location: start, length: end - start), from: dirty.location, repairs: dirty)
            }
            window.length = dirty.location - window.location
            safe = nil
            self.dirty = nil
        }
        let screen = NSIntersectionRange(visible, NSRange(location: 0, length: text.length))
        // Ask when half of the margin is used up, not after every line scrolled.
        let margin = ahead ? HighlightPlan.margin : 0
        let near = around(screen, margin / 2, text, lines)
        if window.length > 0, near.location >= window.location, near.end <= window.end { return nil }

        let wide = around(screen, margin, text, lines)
        var (from, end) = (wide.location, wide.end)
        var start: Int
        if window.length > 0 || safe != nil, wide.location >= window.location, wide.location <= window.end {
            from = window.end
            start = safe ?? sliceStart(for: from, text, lines)
        } else {
            if window.location > from, window.location < end { end = window.location }
            start = sliceStart(for: from, text, lines)
        }
        if end - start > HighlightPlan.maxSlice {
            start = from
            end = min(end, start + HighlightPlan.maxSlice)
        }
        guard end > start else { return nil }
        return ask(NSRange(location: start, length: end - start), from: from, repairs: nil)
    }

    private mutating func ask(_ range: NSRange, from: Int, repairs: NSRange?) -> Request? {
        waiting = Request(range: range, from: from, repairs: repairs, revision: revision)
        return waiting
    }

    /// The last line start in `range` that comes after a line ending in plain code. Nil if there is none.
    func safeEnd(_ range: NSRange, _ text: NSString, _ lines: LineIndex) -> Int? {
        var line = lines.line(at: range.end)
        while line > 1 {
            let above = lines.range(ofLine: line - 1)
            if above.location < range.location { return nil }
            if endsPlain(above, text, tokens) { return above.end }
            line -= 1
        }
        return nil
    }

    /// An empty line says nothing about the string or comment it may be in, so it doesn't count.
    func endsPlain(_ line: NSRange, _ text: NSString, _ tokens: [Int32]) -> Bool {
        var end = line.end
        while end > line.location, isBlank(text.character(at: end - 1)) || text.character(at: end - 1) == 10 { end -= 1 }
        if end == line.location { return false }
        let i = firstToken(endingAfter: end - 1, tokens)
        guard i < tokens.count, tokens[i] < end else { return true }
        return tokens[i + 2] != 2 && tokens[i + 2] != 4
    }

    private func sliceStart(for from: Int, _ text: NSString, _ lines: LineIndex) -> Int {
        if from <= HighlightPlan.exactLimit { return 0 }
        let first = lines.line(at: from)
        for line in stride(from: first, through: max(1, first - 300), by: -1) {
            let start = lines.start(ofLine: line)
            if from - start > 30_000 { break }
            // Text in the first column that isn't the end of something.
            if start < text.length, !" \t\n})]*\"'`".utf16.contains(text.character(at: start)) { return start }
        }
        return lines.start(ofLine: first)
    }

    /// Whole lines around `range` and `extra` units on both sides.
    func around(_ range: NSRange, _ extra: Int, _ text: NSString, _ lines: LineIndex) -> NSRange {
        let start = max(0, range.location - extra), end = min(text.length, range.end + extra)
        return lines.lines(around: NSRange(location: start, length: end - start))
    }
}
