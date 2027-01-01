import AppKit
import MonolithKit

/// Opens files: reads them, and gives each a pane of its own.
extension EditorViewController {
    /// Shows a file and, if given, a place in it. Returns at once. A file that can't be shown says why in the pane.
    func open(path: String, line: Int? = nil, column: Int? = nil, isJump: Bool = true) {
        opening?.cancel()
        opening = nil
        if let pane = panes.first(where: { $0.document.path == path }) {
            show(pane, line: line, column: column, isJump: isJump)
            Task { await pane.document.checkDisk() }
            return
        }
        opening = Task { [weak self, client = model.client] in
            do {
                let file = try await client.read(path)
                guard let self, !Task.isCancelled else { return }
                self.opening = nil
                self.show(self.pane(for: file), line: line, column: column, isJump: isJump)
            } catch {
                guard let self, !Task.isCancelled, !(error is CancellationError) else { return }
                self.opening = nil
                self.showNotice(path, error)
            }
        }
    }

    /// Opens several files and shows the last one. Open Quickly, without text, lists the others.
    func open(paths: [String]) {
        guard let last = paths.last else { return }
        open(path: last)
        for path in paths.dropLast().suffix(Self.mostDocuments - 1) {
            Task { [weak self, client = model.client] in
                guard let file = try? await client.read(path), let self else { return }
                let pane = self.pane(for: file)
                if !self.panes.contains(where: { $0 === pane }) { self.panes.append(pane) }
                self.letGo()
            }
        }
    }

    /// The pane of a file that was read just now. It may be open already, under the path the core gives it.
    func pane(for file: FileRead.Response) -> CodePane {
        if let pane = panes.first(where: { $0.document.path == file.path }) { return pane }
        let pane = CodePane(file: file, model: model)
        pane.document.onChange = { [weak self, weak pane] in
            if let self, let pane { self.documentChanged(pane) }
        }
        pane.onEdited = { [weak self, weak pane] in
            guard let self, let pane else { return }
            self.autosave.edited()
            self.journaling.edited()
            if self.model.settings.checksCode, self.pane === pane { self.checker.check(pane.document, thoroughly: false) }
        }
        pane.onLinesChanged = { [weak self, weak pane] line, count in
            if let pane { self?.jumps.linesChanged(in: pane.document.path, after: line, by: count) }
        }
        pane.textView.onFocus = { [weak self, weak pane] in
            if let self, let pane { self.focused(pane) }
        }
        pane.textView.onClick = { [weak self, weak pane] before in
            if let self, let pane { self.leave(pane.place(at: before)) }
            self?.onCodeClicked?()
        }
        pane.textView.onCommandClick = { [weak self] offset, count in
            guard let self else { return false }
            return clickedBracket(at: offset, count: count) || goToDefinition(at: offset)
        }
        pane.textView.onCommandHover = { [weak self] in self?.hoverWithCommand($0) }
        return pane
    }

    func addPane(_ pane: CodePane) {
        if !panes.contains(where: { $0 === pane }) { panes.append(pane) }
    }
}
