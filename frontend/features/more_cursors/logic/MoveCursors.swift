import Foundation

/// Moves every cursor by a letter, a word or a line.
extension Cursors {
    public enum Step: Sendable { case left, right, up, down, wordLeft, wordRight, lineStart, lineEnd, textStart, textEnd }

    /// The arrow keys. `selecting`: with Shift, which leaves the other end of each selection where it is.
    public mutating func move(_ step: Step, selecting: Bool, in text: NSString, lines: LineIndex) {
        for i in heads.indices {
            let range = self[i]
            if !selecting, range.length > 0, step == .left || step == .right {
                heads[i] = step == .left ? range.location : range.end
            } else {
                heads[i] = Self.place(step, from: heads[i], text, lines)
            }
            if !selecting { anchors[i] = heads[i] }
        }
        settle()
    }

    static func place(_ step: Step, from at: Int, _ text: NSString, _ lines: LineIndex) -> Int {
        let line = lines.line(at: at)
        switch step {
        case .left: return at == 0 ? 0 : text.rangeOfComposedCharacterSequence(at: at - 1).location
        case .right: return at >= text.length ? text.length : text.rangeOfComposedCharacterSequence(at: at).end
        case .up: return line == 1 ? 0 : lines.offset(line: line - 1, column: lines.column(at: at))
        case .down: return line == lines.lineCount ? text.length : lines.offset(line: line + 1, column: lines.column(at: at))
        case .lineStart:
            // To the first letter, and from there to the very start.
            let own = lines.range(ofLine: line)
            var first = own.location
            while first < own.end, isBlank(text.character(at: first)) { first += 1 }
            return at == first ? own.location : first
        case .lineEnd: return lines.offset(line: line, column: .max / 2)
        case .textStart: return 0
        case .textEnd: return text.length
        case .wordLeft:
            var to = at
            while to > 0, !isPart(text, to - 1) { to -= 1 }
            while to > 0, isPart(text, to - 1) { to -= 1 }
            return to
        case .wordRight:
            var to = at
            while to < text.length, !isPart(text, to) { to += 1 }
            while to < text.length, isPart(text, to) { to += 1 }
            return to
        }
    }

    private static func isPart(_ text: NSString, _ i: Int) -> Bool { TextPlaces.isPartOfName(text, i) }
}
