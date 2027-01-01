import AppKit
import MonolithKit

/// Files that change, move or go away while they are open.
extension EditorViewController {
    func filesChanged(_ event: FsChanged) {
        // A changed path may be a folder, which then stands for everything in it.
        func isTouched(_ path: String) -> Bool {
            event.overflow || event.changes.contains { Paths.isInside(path, $0.path) }
        }
        let level = Attention.shared.level
        for pane in panes where isTouched(pane.document.path) {
            if level.follows(pane.document.path) {
                Task { await pane.document.checkDisk() }
            } else {
                Attention.shared.wait("files") { [weak self] in self?.becameActive() }
            }
        }
        if case .notice(let path) = active.shown, isTouched(path) {
            Attention.shared.whenUsed("notice") { [weak self] in
                guard let self, case .notice(path) = active.shown, opening == nil else { return }
                open(path: path)
            }
        }
    }

    /// Files outside the open folder send no events, so all are looked at when the user comes back.
    @objc func becameActive() {
        for pane in panes { Task { await pane.document.checkDisk() } }
    }

    /// Monolith can be seen again. What is there to be read comes up to date at once, the rest when it is touched.
    func cameOnScreen() {
        let level = Attention.shared.level
        for pane in panes where level.follows(pane.document.path) { Task { await pane.document.checkDisk() } }
    }

    func coreRestarted() {
        becameActive()
        slots.forEach { $0.pane?.coreRestarted() }
    }

    /// Another folder is open. Unsaved text comes along, everything else belongs to the old folder.
    func folderChanged(_ root: String?) {
        opening?.cancel()
        opening = nil
        panes.removeAll { !$0.document.isEdited && !Paths.isInside($0.document.path, root) }
        if isSideBySide, slots.contains(where: { slot in !panes.contains { $0 === slot.pane } }) { join(keeping: active) }
        if let pane, panes.contains(where: { $0 === pane }) { return }
        if isViewLoaded { showNext() }
    }

    /// The tree renamed or moved a file or a folder: open documents go along.
    func pathMoved(from: String, to: String) {
        jumps.moved(from: from, to: to)
        for pane in panes where Paths.isInside(pane.document.path, from) {
            let path = to + pane.document.path.dropFirst(from.count)
            pane.document.moved(to: path)
            Task { [client = model.client] in
                if let found = try? await client.send(LangDetect(path: path)), pane.document.path == path {
                    pane.document.language = found.language
                }
            }
        }
        if case .notice(let path) = active.shown, Paths.isInside(path, from) { open(path: to + path.dropFirst(from.count)) }
    }

    /// The tree moved a file or a folder to the Trash: its documents close. One with unsaved text stays.
    func pathTrashed(_ path: String) {
        jumps.removed(path)
        for pane in panes where Paths.isInside(pane.document.path, path) && !pane.document.isEdited { close(pane) }
        if case .notice(let shown) = active.shown, Paths.isInside(shown, path) { closeActive() }
    }
}
