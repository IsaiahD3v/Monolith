import AppKit
import MonolithKit

/// Closes a file, and asks first if there is unsaved text.
extension EditorViewController {
    /// Closes the document on show and goes back to the one before it. Asks first if there is unsaved text.
    func closeCurrent() {
        guard let pane else {
            if case .notice = active.shown { closeActive() }
            return
        }
        guard pane.document.isEdited, let window = view.window else { return close(pane) }
        if savesByItself {
            Task {
                if await save(pane), !pane.document.isEdited { close(pane) }
            }
            return
        }
        guard window.attachedSheet == nil else { return NSSound.beep() }
        let alert = NSAlert()
        alert.messageText = "Save the changes to “\(pane.document.name)”?"
        alert.informativeText = "Your changes are lost if you don’t save them."
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.addButton(withTitle: "Don’t Save")
        alert.beginSheetModal(for: window) { [weak self] answer in
            switch answer {
            case .alertFirstButtonReturn:
                Task {
                    guard let self, await self.save(pane), !pane.document.isEdited else { return }
                    self.close(pane)
                }
            case .alertThirdButtonReturn: self?.close(pane)
            default: break
            }
        }
    }

    func close(_ pane: CodePane) {
        panes.removeAll { $0 === pane }
        dropJournal(of: pane)
        FreeMemory.soon()
        guard let slot = slot(of: pane) else { return }
        if slot === active { closeActive() } else { join(keeping: active) }
    }

    /// Side by side, the other one gets all the room.
    func closeActive() {
        if let other = slots.first(where: { $0 !== active }) { join(keeping: other) } else { showNext() }
    }

    func showNext() {
        if let next = panes.first(where: { slot(of: $0) == nil || $0 === pane }) { show(next, isJump: false) } else { showEmpty() }
    }
}
