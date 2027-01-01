// Moves whole lines up and down, and doubles them.

import Foundation

/// Moving and duplicating whole lines, and replacing text. Like the rest of `EditPlan`: pure functions.
extension EditPlan {
    /// Swaps the selected lines with the line above or below. Nil at the edge of the text.
    public static func moveLines(_ text: NSString, _ selection: NSRange, lines: LineIndex, up: Bool) -> EditPlan? {
        let touched = touchedLines(selection, lines)
        guard up ? touched.lowerBound > 1 : touched.upperBound < lines.lineCount else { return nil }
        let block = lines.lines(around: selection)
        let other = lines.range(ofLine: up ? touched.lowerBound - 1 : touched.upperBound + 1)
        let (first, second) = up ? (other, block) : (block, other)
        var (upper, lower) = (text.substring(with: second), text.substring(with: first))
        if !upper.hasSuffix("\n") {         // the last line of the text: the newline changes sides
            upper += "\n"
            lower.removeLast()
        }
        let shift = up ? -other.length : upper.utf16.count
        let start = selection.location + shift
        let end = min(selection.end + shift, text.length)
        return EditPlan([TextEdit(NSRange(location: first.location, length: first.length + second.length), upper + lower)],
                        NSRange(location: start, length: max(0, end - start)))
    }

    /// Puts a copy of the selected lines below them and goes on in the copy.
    public static func duplicateLines(_ text: NSString, _ selection: NSRange, lines: LineIndex) -> EditPlan {
        let block = lines.lines(around: selection)
        var copy = text.substring(with: block)
        if !copy.hasSuffix("\n") { copy += "\n" }
        return EditPlan([TextEdit(NSRange(location: block.location, length: 0), copy)],
                        NSRange(location: selection.location + copy.utf16.count, length: selection.length))
    }

    /// The text put in place of a selection, with the cursor after it.
    public static func insert(_ new: String, _ selection: NSRange) -> EditPlan {
        EditPlan([TextEdit(selection, new)], NSRange(location: selection.location + new.utf16.count, length: 0))
    }

    /// Deletes a selection, or one whole character beside the cursor. Nil if there is nothing to delete.
    public static func delete(_ text: NSString, _ selection: NSRange, forward: Bool) -> EditPlan? {
        var range = selection
        if range.length == 0 {
            guard forward ? range.location < text.length : range.location > 0 else { return nil }
            range = text.rangeOfComposedCharacterSequence(at: forward ? range.location : range.location - 1)
        }
        return EditPlan([TextEdit(range, "")], NSRange(location: range.location, length: 0))
    }
}
