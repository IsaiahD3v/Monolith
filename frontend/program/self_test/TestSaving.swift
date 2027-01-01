import AppKit
import MonolithKit

/// Typing, saving and undo.
extension SnapshotRun {
    func saveAndUndo() async {
        guard let text = editor.pane?.textView, let path = editor.currentPath else { return }
        func onDisk() -> String { (try? String(contentsOfFile: path, encoding: .utf8)) ?? "" }
        let before = text.string
        text.setSelectedRange(NSRange(location: (before as NSString).length, length: 0))
        text.insertText("# written by the test\n", replacementRange: NSRange(location: NSNotFound, length: 0))
        check("typing marks the file as edited", editor.isEdited && main.subtitle == "Edited", main.subtitle)
        check("typing alone writes nothing", onDisk() == before)
        controller.perform(.save)
        await wait("saving ends") { !editor.isEdited }
        check("the typed text is on disk", onDisk() == text.string && text.string == before + "# written by the test\n")

        text.undoManager?.undo()
        check("undo brings the old text back, also after saving", text.string == before)
        controller.perform(.save)
        await wait("saving again ends") { !editor.isEdited }
        check("the file is as it was", onDisk() == before)
        text.setSelectedRange(NSRange(location: 0, length: 0))
        text.scrollRangeToVisible(NSRange(location: 0, length: 0))
    }
}
