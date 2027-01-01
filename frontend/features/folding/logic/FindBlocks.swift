import Foundation

/// Which lines belong together and can be folded.
extension Folds {
    /// What folding at a line hides: the deeper lines below it. In a line without any, the block around it.
    public static func region(at line: Int, in text: NSString, lines: LineIndex, tabWidth: Int) -> NSRange? {
        if let own = block(under: line, text, lines, tabWidth) { return own }
        var above = line, depth = indent(line, text, lines, tabWidth) ?? .max
        while above > 1, depth > 0 {
            above -= 1
            guard let its = indent(above, text, lines, tabWidth), its < depth else { continue }
            if let around = block(under: above, text, lines, tabWidth), around.end >= lines.start(ofLine: line) { return around }
            depth = its
        }
        return nil
    }

    /// Every outermost block of the text.
    public static func all(in text: NSString, lines: LineIndex, tabWidth: Int) -> [NSRange] {
        var found: [NSRange] = [], line = 1
        while line <= lines.lineCount {
            if let block = block(under: line, text, lines, tabWidth) {
                found.append(block)
                line = lines.line(at: block.end)
            }
            line += 1
        }
        return found
    }

    /// From the end of `line` to the end of the last line below it that is deeper.
    private static func block(under line: Int, _ text: NSString, _ lines: LineIndex, _ tabWidth: Int) -> NSRange? {
        guard let own = indent(line, text, lines, tabWidth) else { return nil }
        var last = line, next = line + 1
        while next <= lines.lineCount {
            if let its = indent(next, text, lines, tabWidth) {
                if its <= own { break }
                last = next
            }
            next += 1
        }
        guard last > line else { return nil }
        let start = lines.offset(line: line, column: .max / 2)
        return NSRange(location: start, length: lines.offset(line: last, column: .max / 2) - start)
    }

    /// How far a line is indented. Nil for an empty one.
    private static func indent(_ line: Int, _ text: NSString, _ lines: LineIndex, _ tabWidth: Int) -> Int? {
        let range = lines.range(ofLine: line)
        var width = 0
        for i in range.location..<range.end {
            switch text.character(at: i) {
            case space: width += 1
            case tab: width += tabWidth - width % tabWidth
            case 10: return nil
            default: return width
            }
        }
        return nil
    }
}
