import AppKit
import MonolithKit

/// What a key does to the text: brackets, new lines, whole lines.
extension CodePane {
    func typed(_ typed: String) -> Bool {
        if typeAtCursors(typed) { return true }
        let selection = textView.selectedRange()
        guard let plan = pairs.typed(typed, text, selection, lines: lines, language: document.language)
                ?? EditPlan.closeBlock(typed, text, selection, lines: lines, unit: unit) else { return false }
        perform(plan)
        return true
    }

    /// False if the language has no comments.
    func toggleComment() -> Bool {
        guard !textView.hasMarkedText(),
              let plan = EditPlan.toggleComment(text, textView.selectedRange(), lines: lines, language: document.language)
        else { return false }
        perform(plan)
        return true
    }

    func moveLines(up: Bool) -> Bool { perform(EditPlan.moveLines(text, textView.selectedRange(), lines: lines, up: up)) }
    func duplicateLines() -> Bool { perform(EditPlan.duplicateLines(text, textView.selectedRange(), lines: lines)) }

    func perform(_ plan: EditPlan?) -> Bool {
        guard !textView.hasMarkedText(), let plan else { return false }
        perform(plan)
        return true
    }

    func perform(_ plan: EditPlan) {
        guard apply(plan.edits) else { return }
        pairs.applied(plan)
        textView.setSelectedRange(plan.selection)
        textView.scrollRangeToVisible(NSRange(location: plan.selection.end, length: 0))
    }

    /// The lines with the selection.
    var selectedLines: NSRange { lines.lines(around: textView.selectedRange()) }
}
