import AppKit
import MonolithKit

/// Keeps the title, the path and the buttons right.
extension MainWindowController {
    /// The editor shows another file, or its state changed. Only what differs is set.
    func refresh() {
        guard let window else { return }
        let path = editor.currentPath
        let isEdited = editor.isEdited
        let title = path.map(Paths.name) ?? model.rootPath.map(Paths.name) ?? "Monolith"
        if window.title != title { window.title = title }
        // With autosave it is only a matter of a moment, and a word that comes and goes is a distraction.
        let isUnsaved = isEdited && !editor.savesByItself
        let subtitle = isUnsaved ? "Edited" : ""
        if window.subtitle != subtitle { window.subtitle = subtitle }
        if window.isDocumentEdited != isUnsaved { window.isDocumentEdited = isUnsaved }
        updatePathWidth()

        if path != run.path {
            // Closed, and nothing else is open: don't bring it back the next time.
            if path == nil, let old = run.path, Paths.isInside(old, model.rootPath) { model.folderState.openFile = nil }
            run.show(path: path)
            installPopover.close()
            detectLanguage()
            if let path {
                if Paths.isInside(path, model.rootPath) { model.folderState.openFile = path }
                tree.reveal(path: path)
            }
        } else if wasEdited, !isEdited {
            detectLanguage() // saved: the first line may name another interpreter now
        }
        wasEdited = isEdited
        updateRun()
        updateButtons()
    }

    func updatePathWidth() {
        guard let window else { return }
        toolbar.show(path: editor.currentPath, windowWidth: window.frame.width)
    }

    func updateButtons() {
        toolbar.show { split.isVisible($0) || $0 == .source && source.isWindowOpen }
    }
}
