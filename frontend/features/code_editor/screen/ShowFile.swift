import AppKit
import MonolithKit

/// Puts an open file, a notice or nothing at all on show.
extension EditorViewController {
    func show(_ pane: CodePane, line: Int? = nil, column: Int? = nil, isJump: Bool = true) {
        let before = self.pane?.place()
        if self.pane !== pane {
            let hadFocus = hasFocus
            if let other = slot(of: pane) {
                active = other
            } else {
                place(pane)
                active.shown = .document(pane)
                pane.shown()
            }
            if hadFocus || view.window?.firstResponder === view.window { focusEditor() }
        }
        used(pane)
        allowPinching()
        if let line {
            pane.go(toLine: line, column: column ?? 1)
            focusEditor()
        }
        if isJump, let before { leave(before) }
        updateBar(active)
        onStateChanged?()
    }

    /// The pane is the one used last now. While going through the recent files their order stays.
    func used(_ pane: CodePane) {
        if cycle != nil, panes.contains(where: { $0 === pane }) { return }
        panes.removeAll { $0 === pane }
        panes.insert(pane, at: 0)
        letGo()
    }

    /// The other side got the focus.
    func focused(_ pane: CodePane) {
        guard active.pane !== pane, let slot = slot(of: pane) else { return }
        active = slot
        lookup = nil
        used(pane)
        onStateChanged?()
    }

    /// Lets go of the documents used longest ago. Never of one with unsaved text or an open question.
    func letGo() {
        while panes.count > Self.mostDocuments,
              let last = panes.lastIndex(where: { slot(of: $0) == nil && !$0.document.isEdited && $0.document.problem == nil }) {
            panes.remove(at: last)
        }
        for pane in panes.dropFirst(Self.mostAwake) where slot(of: pane) == nil { pane.rest() }
    }

    func showNotice(_ path: String, _ error: Error) {
        let url = URL(fileURLWithPath: path)
        place(NoticeView.unreadable(path, error,
                                    reveal: { NSWorkspace.shared.activateFileViewerSelecting([url]) },
                                    openElsewhere: { NSWorkspace.shared.open(url) }))
        active.shown = .notice(path: path)
        updateBar(active)
        onStateChanged?()
    }

    func showEmpty() {
        let hint = model.rootPath == nil ? "Open a folder or a file with ⌘O" : "Choose a file in the tree, or press ⌘P"
        place(NoticeView(symbol: "doc.text", title: "No file open", message: hint))
        active.shown = .empty
        updateBar(active)
        onStateChanged?()
    }

    /// Puts a view in the place of the one on show.
    func place(_ new: NSView) {
        loadViewIfNeeded()
        pane?.hidden()
        lookup = nil
        active.place(new)
    }
}
