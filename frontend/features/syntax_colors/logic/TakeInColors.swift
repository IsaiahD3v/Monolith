import Foundation

/// Takes in an answer, and finds out what has to be painted again.
extension HighlightPlan {
    /// Takes the core's flat list of start, length, kind. Returns the part to paint, or nil for an old answer.
    public mutating func receive(_ request: Request, _ answer: [Int], _ text: NSString, _ lines: LineIndex) -> NSRange? {
        guard request == waiting else { return nil }
        waiting = nil
        let range = request.range
        var new: [Int32] = []
        new.reserveCapacity(answer.count)
        var at = range.location
        for i in stride(from: 0, to: answer.count - 2, by: 3) {
            let start = range.location + answer[i], length = answer[i + 1]
            guard start >= at, length > 0, start + length <= range.end else { continue }
            new += [Int32(start), Int32(length), Int32(answer[i + 2])]
            at = start + length
        }
        if let changed = request.repairs { return repair(changed, range, new, text, lines) }

        // The answer goes beside the colours that touch it. Others are from another part of the text.
        let touches = window.length > 0 && request.from <= window.end && range.end >= window.location
        if touches {
            replace(range, with: new)
            // Colours past the end were kept for the eye only.
            if range.end > window.end { cut(to: NSRange(location: 0, length: range.end)) }
        } else {
            tokens = new
        }
        let done = NSRange(location: request.from, length: range.end - request.from)
        let above = touches && window.location < done.location ? window.location : done.location
        let below = touches ? max(window.end, done.end) : done.end
        if !(touches && window.end > done.end) {
            safe = safeEnd(range, text, lines) ?? range.location
        }
        window = NSRange(location: above, length: below - above)

        // Let go of what is far away from the answer.
        let reach = around(done, 4 * HighlightPlan.margin, text, lines)
        if reach.end < window.end {
            window.length = reach.end - window.location
            safe = safeEnd(window, text, lines)
        }
        if reach.location > window.location {
            window = NSRange(location: reach.location, length: window.end - reach.location)
        }
        cut(to: window)
        return done
    }

    private mutating func repair(_ changed: NSRange, _ range: NSRange, _ new: [Int32],
                                 _ text: NSString, _ lines: LineIndex) -> NSRange {
        dirty = nil
        var line = lines.line(at: changed.end)
        while changed.end < range.end, line <= lines.lineCount {
            let own = lines.range(ofLine: line)
            if own.length == 0 || own.end > range.end { break }
            if endsPlain(own, text, new), endsPlain(own, text, tokens), pieces(new, own) == pieces(tokens, own) {
                replace(NSRange(location: range.location, length: own.location - range.location), with: new)
                return NSRange(location: changed.location, length: own.location - changed.location)
            }
            line += 1
        }
        // The change goes further, for example after opening a comment.
        replace(range, with: new)
        window.length = range.end - window.location
        safe = safeEnd(range, text, lines) ?? range.location
        return NSRange(location: changed.location, length: range.end - changed.location)
    }

    /// The core couldn't answer. That part stays plain until the text changes or the view moves on.
    public mutating func failed(_ request: Request, _ text: NSString, _ lines: LineIndex) {
        _ = receive(request, [], text, lines)
    }
}
