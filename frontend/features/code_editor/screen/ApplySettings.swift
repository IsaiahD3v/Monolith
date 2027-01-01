import AppKit
import MonolithKit

/// Takes over changed settings and looks.
extension EditorViewController {
    /// The text size or font changed.
    func applySettings() {
        panes.forEach { $0.settingsChanged() }
        (view as? PageView)?.applyLooks()
        let reading = model.settings.reading
        if reading != readAs {
            readAs = reading
            panes.filter { $0.document.dependsOnReading }.forEach { pane in
                Task {
                    guard await pane.document.readAgain() else { return }
                    pane.undo.removeAllActions() // the text from before belongs to the other encoding
                    pane.knowsLocked = false
                    if let slot = slot(of: pane) { updateBar(slot) }
                }
            }
            if case .notice(let path) = active.shown { open(path: path) }
        }
        if !model.settings.showsBoxes { panes.forEach { $0.unseen = nil } }
        slots.forEach { updateBar($0) }
        autosave.delay = .seconds(model.settings.autosave)
        if panes.contains(where: { $0.document.isEdited }) { autosave.edited() } // it was off until now
    }

    @objc func displayOptionsChanged() {
        (view as? PageView)?.applyLooks()
        panes.forEach { $0.applyBackground() }
    }
}
