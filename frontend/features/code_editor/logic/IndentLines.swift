import Foundation

/// What Tab and Shift-Tab do.
extension EditPlan {
    /// Tab: moves every selected line one step in, or types up to the next stop when nothing spans lines.
    public static func indent(_ text: NSString, _ selection: NSRange, lines: LineIndex, unit: String) -> EditPlan {
        let touched = touchedLines(selection, lines)
        if touched.count == 1 && selection != lines.range(ofLine: touched.lowerBound) || selection.length == 0 {
            var step = unit
            if unit != "\t" {
                let column = lines.column(at: selection.location) - 1
                step = String(repeating: " ", count: unit.count - column % unit.count)
            }
            return EditPlan([TextEdit(selection, step)],
                            NSRange(location: selection.location + step.utf16.count, length: 0))
        }
        let edits = touched.reversed().compactMap { line -> TextEdit? in
            let range = lines.range(ofLine: line)
            if range.length == 0 || text.character(at: range.location) == 10 { return nil }
            return TextEdit(NSRange(location: range.location, length: 0), unit)
        }
        return spanning(edits, selection, lines, touched)
    }

    public static func outdent(_ text: NSString, _ selection: NSRange, lines: LineIndex, unit: String) -> EditPlan {
        let width = unit == "\t" ? 4 : unit.count
        let touched = touchedLines(selection, lines)
        let edits = touched.reversed().compactMap { line -> TextEdit? in
            let range = lines.range(ofLine: line)
            var count = 0
            while count < min(range.length, width) {
                let unit = text.character(at: range.location + count)
                if unit == tab { count += 1; break }
                if unit != space { break }
                count += 1
            }
            return count == 0 ? nil : TextEdit(NSRange(location: range.location, length: count), "")
        }
        return spanning(edits, selection, lines, touched)
    }
}
