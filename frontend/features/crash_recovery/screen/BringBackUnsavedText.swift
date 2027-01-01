import AppKit
import MonolithKit

/// After a crash: puts the unsaved text back.
extension EditorViewController {
    /// Brings back what wasn't saved when Monolith stopped without being asked to.
    func recover() {
        for (url, unsaved) in Journal.left(in: Self.journals) {
            Task { [weak self, client = model.client] in
                let file = try? await client.read(unsaved.path)
                guard let self else { return }
                let isBack = file.map { self.bringBack(unsaved, $0) } ?? false
                if isBack || self.keep(unsaved) { try? FileManager.default.removeItem(at: url) }
            }
        }
    }

    /// Puts the text into its file again, as an unsaved change that can be undone. False: the file is another one now.
    private func bringBack(_ unsaved: UnsavedText, _ file: FileRead.Response) -> Bool {
        let length = (file.text as NSString).length
        guard file.version == unsaved.version, unsaved.start + unsaved.removed <= length else { return false }
        let pane = pane(for: file)
        guard !pane.document.isEdited, !pane.document.isLocked else { return false }
        addPane(pane)
        pane.document.apply([TextEdit(NSRange(location: unsaved.start, length: unsaved.removed), unsaved.inserted)])
        pane.document.textChanged()
        pane.textView.setSelectedRange(NSRange(location: min(unsaved.cursor, pane.textView.textStorage?.length ?? 0), length: 0))
        writeJournals()
        show(pane)
        return true
    }

    /// The file changed or is gone: the text goes into a file of its own, and the user hears where.
    private func keep(_ unsaved: UnsavedText) -> Bool {
        if unsaved.inserted.isEmpty { return true }
        let files = FileManager.default
        let folder = files.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Monolith/Recovered")
        let url = folder.appendingPathComponent("\(UUID().uuidString.prefix(8)) \(Paths.name(unsaved.path)).txt")
        do {
            try files.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
            try Data(unsaved.inserted.utf8).write(to: url, options: .atomic)
        } catch { return false }
        guard let window = view.window, window.attachedSheet == nil else { return true }
        let alert = NSAlert()
        alert.messageText = "“\(Paths.name(unsaved.path))” had unsaved text"
        alert.informativeText = "The file has changed since, so Monolith put that text into a file of its own."
        alert.addButton(withTitle: "Show in Finder")
        alert.addButton(withTitle: "OK")
        alert.beginSheetModal(for: window) { answer in
            if answer == .alertFirstButtonReturn { NSWorkspace.shared.activateFileViewerSelecting([url]) }
        }
        return true
    }
}
