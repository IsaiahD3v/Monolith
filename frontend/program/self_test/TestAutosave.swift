import AppKit
import MonolithKit

/// Autosave, and what is left after a crash.
extension SnapshotRun {
    func autosave(_ path: String) async {
        guard let text else { return }
        let menu = NSMenu()
        controller.fillAutosaveMenu(menu)
        check("the menu offers the times", menu.items.map(\.title) == ["Every Second", "Every 5 Seconds", "Every 10 Seconds", "Every 15 Seconds", "", "Never"],
              menu.items.map(\.title).joined(separator: ", "))
        text.setSelectedRange(NSRange(location: 0, length: 0))
        typeIn("# not saved\n")
        await pause(1.5)
        check("with Never nothing is written", !onDisk(path).hasPrefix("#"))
        let kept = editor.pane?.journal.map { Journal.left(in: $0.url.deletingLastPathComponent()).map(\.unsaved) } ?? []
        let back = NSMutableString(string: onDisk(path))
        if let kept = kept.first, kept.start + kept.removed <= back.length {
            back.replaceCharacters(in: NSRange(location: kept.start, length: kept.removed), with: kept.inserted)
        }
        check("but the journal has it", kept.count == 1 && back as String == text.string, "\(kept.count): \(kept)")
        model.settings.autosave = 1
        await wait("every second it is", seconds: 3) { onDisk(path).hasPrefix("# not saved\n") && !editor.isEdited }
        check("and the journal is gone", editor.pane?.journal == nil)
        typeIn("# more\n")
        check("the title says nothing about it", main.subtitle == "", main.subtitle)
        await wait("the next edit is saved too", seconds: 3) { onDisk(path).hasPrefix("# not saved\n# more\n") }
    }

    /// As if Monolith had stopped with unsaved text in this file.
    func crash(_ path: String) async {
        guard let file = try? await model.client.read(path), let journal = Journal(in: EditorViewController.journals) else {
            return check("a journal can be made", false)
        }
        model.settings.autosave = 0
        journal.write(UnsavedText(path: path, version: file.version, start: 0, removed: 0, inserted: "# not lost\n", cursor: 3))
        editor.recover()
        await wait("unsaved text is back after a crash", found: { text?.string ?? "" }) {
            editor.currentPath == path && text?.string == "# not lost\n" + file.text && editor.isEdited
        }
        check("its journal is replaced by a new one", !FileManager.default.fileExists(atPath: journal.url.path) && editor.pane?.journal != nil)
        text?.undoManager?.undo()
        check("and undo takes it out", text?.string == file.text && !editor.isEdited && editor.pane?.journal == nil)
        model.settings.autosave = 1
    }
}
