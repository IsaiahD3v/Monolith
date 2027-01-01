import AppKit
import MonolithKit

/// Carries out edits, each as one step for undo.
extension CodePane {
    /// Replaces a plain text in a part of this one, as one step for undo. Gives how often it was there.
    func replace(_ find: String, with new: String, in range: NSRange, matchCase: Bool) -> Int {
        guard !textView.hasMarkedText(), !document.isLocked else { return 0 }
        let edits = TextEdit.replacing(find, with: new, in: text, range, matchCase: matchCase)
        load(edits)
        return edits.count
    }

    /// Carries out edits, given from the last one to the first, as one step for undo.
    func apply(_ edits: [TextEdit]) -> Bool {
        if edits.isEmpty { return true }
        var edits = edits
        if edits.count > 500, let one = TextEdit.joined(edits, in: text) { edits = [one] }
        let attributes = textView.typingAttributes
        var isDone = true
        textView.breakUndoCoalescing()
        undo.beginUndoGrouping()
        isApplying = true
        for edit in edits {
            guard textView.shouldChangeText(in: edit.range, replacementString: edit.text) else {
                isDone = false
                break
            }
            storage.replaceCharacters(in: edit.range, with: NSAttributedString(string: edit.text, attributes: attributes))
            textView.didChangeText()
        }
        isApplying = false
        undo.endUndoGrouping()
        textView.breakUndoCoalescing()
        changed()
        return isDone
    }

    /// The file changed on disk. The cursor and the text on screen stay where they are.
    func load(_ edits: [TextEdit]) {
        let selection = TextEdit.move(textView.selectedRange(), by: edits)
        if let first = left?.first { left?.first = TextEdit.move(first, by: edits) }
        isLoading = true
        defer { isLoading = false }
        keepingPlace(edits) {
            _ = apply(edits)
            textView.setSelectedRange(selection)
        }
        if settings.showsBoxes, edits.contains(where: { HiddenCharacters.find(in: $0.text) != nil }) { unseen = HiddenCharacters.find(in: text as String) }
    }

    /// A step for undo ends here, so that undoing goes back to what was saved.
    func endUndoStep() { textView.breakUndoCoalescing() }
}
