import AppKit
import MonolithKit

/// Saves without being asked.
extension EditorViewController {
    /// Everything that may be written. A failure shows in the bar, without a sound, and the next edit tries again.
    func saveQuietly() async {
        for pane in openPanes where pane.document.canAutosave {
            // In the middle of an accent or a character from an input method: a moment later.
            if pane.textView.hasMarkedText() { autosave.edited(); continue }
            try? await pane.document.save()
        }
    }

    /// Autosave is on: closing and quitting needn't ask about what can be saved now.
    func saveBeforeQuitting() async {
        guard model.settings.autosave > 0 else { return }
        await saveQuietly()
    }
}
