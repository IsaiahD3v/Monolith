import Foundation

/// Keeps the colours in their places while the text changes.
extension HighlightPlan {
    /// Call after every change to the text. `text` and `lines` are those after the change.
    public mutating func replaced(_ old: NSRange, newLength: Int, _ text: NSString, _ lines: LineIndex) {
        revision += 1
        waiting = nil
        let delta = Int32(newLength - old.length)
        let (start, end) = (Int32(old.location), Int32(old.end))

        let first = firstToken(endingAfter: old.location)
        var last = first
        var kept: [Int32] = []
        while last < tokens.count, tokens[last] < end {
            // Typing inside a comment or string keeps its colour.
            if tokens[last] < start, tokens[last] + tokens[last + 1] >= end {
                kept += [tokens[last], tokens[last + 1] + delta, tokens[last + 2]]
            }
            last += 3
        }
        tokens.replaceSubrange(first..<last, with: kept)
        if delta != 0 {
            for i in stride(from: first + kept.count, to: tokens.count, by: 3) { tokens[i] += delta }
        }

        let line = lines.start(ofLine: lines.line(at: old.location))
        if line >= window.location, old.end < window.end {
            window.length += newLength - old.length
            if let safe, safe > old.location { self.safe = max(line, safe + newLength - old.length) }
            let first = min(old.location, dirty?.location ?? old.location)
            // With the line the change ends in: what is left of it may have lost its colour.
            let last = max(old.end + 1, dirty?.end ?? 0) + newLength - old.length
            dirty = lines.lines(around: NSRange(location: first, length: last - first))
        } else if line <= window.location {
            window = NSRange(location: line, length: 0)
            safe = nil
            dirty = nil
        } else if line < window.end {
            window.length = line - window.location
            if safe ?? .max > line { safe = safeEnd(window, text, lines) }
            if let changed = dirty { dirty = changed.location < line ? NSIntersectionRange(changed, window) : nil }
        }
    }

    mutating func replace(_ range: NSRange, with new: [Int32]) {
        tokens.replaceSubrange(pieces(tokens, range).indices, with: pieces(new, range))
    }

    mutating func cut(to range: NSRange) {
        var first = 0, last = tokens.count
        while first < last, tokens[first] < range.location { first += 3 }
        while last > first, tokens[last - 3] >= range.end { last -= 3 }
        if last - first < tokens.count { tokens = Array(tokens[first..<last]) }
    }

    /// The tokens that touch `range`.
    func pieces(_ tokens: [Int32], _ range: NSRange) -> ArraySlice<Int32> {
        let first = firstToken(endingAfter: range.location, tokens)
        var last = first
        while last < tokens.count, tokens[last] < range.end { last += 3 }
        return tokens[first..<last]
    }

    /// The position in `tokens` of the first one that ends after `offset`.
    func firstToken(endingAfter offset: Int) -> Int { firstToken(endingAfter: offset, tokens) }

    func firstToken(endingAfter offset: Int, _ tokens: [Int32]) -> Int {
        var low = 0, high = tokens.count / 3
        while low < high {
            let middle = (low + high) / 2
            if tokens[middle * 3] + tokens[middle * 3 + 1] > offset { high = middle } else { low = middle + 1 }
        }
        return low * 3
    }
}
