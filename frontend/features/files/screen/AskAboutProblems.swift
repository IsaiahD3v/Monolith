import AppKit
import MonolithKit

/// Asks the user when a file changed on disk, is gone or can't be saved.
extension EditorViewController {
    func documentChanged(_ pane: CodePane) {
        if pane.document.problem != .changedOnDisk, mustSaveAfterKeeping == ObjectIdentifier(pane) { mustSaveAfterKeeping = nil }
        if !pane.document.isEdited { dropJournal(of: pane) }
        guard let slot = slot(of: pane) else { return }
        pane.languageChanged()
        updateBar(slot)
        if slot === active { onStateChanged?() }
    }

    func updateBar(_ slot: EditorSlot) {
        let bar = slot.bar
        var isHidden = false
        if let pane = slot.pane, let problem = pane.document.problem {
            let document = pane.document
            switch problem {
            case .changedOnDisk:
                bar.show("Another program changed “\(document.name)” while you were editing it.",
                         ("Load from Disk", { document.loadFromDisk() }),
                         ("Keep Mine", { [weak self] in self?.keepMine(pane) }))
            case .deleted:
                bar.show("“\(document.name)” was deleted or moved. Its text is still here.",
                         ("Close", { [weak self] in self?.act(on: pane) { $0.closeCurrent() } }),
                         ("Save Again", { [weak self] in self?.act(on: pane) { $0.saveCurrent() } }))
            case .saveFailed(let reason):
                bar.show("“\(document.name)” isn’t saved. \(reason)",
                         ("Save a Copy…", { [weak self] in self?.saveCopy(of: pane) }),
                         ("Try Again", { [weak self] in self?.act(on: pane) { $0.saveCurrent() } }))
            }
        } else if let pane = slot.pane, let unseen = pane.unseen {
            bar.show("\(unseen.count == 1 ? "A hidden character" : "\(unseen.count) hidden characters") in this file can make code look different.",
                     ("Show", { [weak pane] in pane?.showHidden() }),
                     ("OK", { [weak self, weak pane] in
                         pane?.unseen = nil
                         self?.updateBar(slot)
                     }))
        } else if let pane = slot.pane, pane.document.isLocked, !pane.knowsLocked {
            let count = pane.document.unreadable
            bar.show("\(count == 1 ? "One place isn't" : "\(count) places aren't") valid \(pane.document.encodingTitle), so you can only read this.",
                     ("Choose Encoding…", { [weak self] in self?.model.openSettingsAction?() }),
                     ("OK", { [weak self, weak pane] in
                         pane?.knowsLocked = true
                         self?.updateBar(slot)
                     }))
        } else {
            isHidden = true
        }
        slot.isBarShown = !isHidden
    }

    /// The bar of the other side may have been clicked.
    private func act(on pane: CodePane, _ body: (EditorViewController) -> Void) {
        if let slot = slot(of: pane) { active = slot }
        body(self)
        onStateChanged?()
    }

    private func keepMine(_ pane: CodePane) {
        let mustSave = mustSaveAfterKeeping == ObjectIdentifier(pane)
        mustSaveAfterKeeping = nil
        pane.document.keepMine()
        autosave.edited()
        if mustSave { Task { await save(pane) } }
    }
}
