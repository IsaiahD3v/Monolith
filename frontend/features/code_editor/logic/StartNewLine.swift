import Foundation

/// What Return does, and a closing bracket on a line of its own.
extension EditPlan {
    /// Return keeps the indentation, adds a step after an opening bracket (or `:` in Python and YAML),
    /// and puts a closing bracket right after the cursor on a line of its own.
    public static func newline(_ text: NSString, _ selection: NSRange, lines: LineIndex,
                               unit: String, language: String?) -> EditPlan {
        let lineStart = lines.start(ofLine: lines.line(at: selection.location))
        let before = text.units(NSRange(location: lineStart, length: selection.location - lineStart))
        let indent = String(decoding: before.prefix { isBlank($0) }, as: UTF16.self)
        let last = before.last { !isBlank($0) } ?? 0
        let isComment = language.flatMap(Language.comment).map {
            String(decoding: before, as: UTF16.self).drop { $0 == " " || $0 == "\t" }.hasPrefix($0.open)
        } ?? false

        if let closer = closers[last], !isComment {
            let inner = "\n" + indent + unit
            var end = selection.end
            while end < text.length, isBlank(text.character(at: end)) { end += 1 }
            let cursor = NSRange(location: selection.location + inner.utf16.count, length: 0)
            if end < text.length, text.character(at: end) == closer {
                let range = NSRange(location: selection.location, length: end - selection.location)
                return EditPlan([TextEdit(range, inner + "\n" + indent)], cursor)
            }
            return EditPlan([TextEdit(selection, inner)], cursor)
        }
        let deeper = last == colon && !isComment && Language.colonIndents(language)
        let new = "\n" + indent + (deeper ? unit : "")
        return EditPlan([TextEdit(selection, new)], NSRange(location: selection.location + new.utf16.count, length: 0))
    }

    /// A closing bracket typed on an empty, indented line moves one step back. Nil: just type it.
    public static func closeBlock(_ typed: String, _ text: NSString, _ selection: NSRange,
                                  lines: LineIndex, unit: String) -> EditPlan? {
        guard ["}", "]", ")"].contains(typed), selection.length == 0 else { return nil }
        let line = lines.line(at: selection.location)
        let own = lines.range(ofLine: line)
        let before = text.units(NSRange(location: own.location, length: selection.location - own.location))
        guard line > 1, !before.isEmpty, before.allSatisfy(isBlank) else { return nil }
        for above in stride(from: line - 1, through: max(1, line - 200), by: -1) {
            let units = text.units(lines.range(ofLine: above)).filter { $0 != 10 }
            guard let last = units.last(where: { !isBlank($0) }) else { continue }
            var indent = String(decoding: units.prefix { isBlank($0) }, as: UTF16.self)
            if closers[last] == nil {
                guard indent.hasSuffix(unit) else { return nil }
                indent.removeLast(unit.count)
            }
            guard before.count > indent.utf16.count else { return nil }
            let range = NSRange(location: own.location, length: before.count)
            return EditPlan([TextEdit(range, indent + typed)],
                            NSRange(location: own.location + indent.utf16.count + 1, length: 0))
        }
        return nil
    }
}
