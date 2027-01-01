import AppKit
import MonolithKit

/// Keeps what isn't saved yet safe from a crash.
extension EditorViewController {
    static var journals: URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(Bundle.main.bundleIdentifier ?? "Monolith").appendingPathComponent("Unsaved")
    }

    /// With a save every second the file itself is just as safe, so there is nothing to write twice.
    func writeJournals() {
        for pane in openPanes where pane.document.isEdited {
            if model.settings.autosave == 1, pane.document.canAutosave, pane.document.problem == nil { continue }
            if pane.journal == nil { pane.journal = Journal(in: Self.journals) }
            if let unsaved = pane.document.unsaved(cursor: pane.textView.selectedRange().location) { pane.journal?.write(unsaved) }
        }
    }

    /// The text is saved, or the user doesn't want it.
    func dropJournal(of pane: CodePane) {
        pane.journal?.remove()
        pane.journal = nil
    }

    func dropJournals() { openPanes.forEach(dropJournal) }
}
