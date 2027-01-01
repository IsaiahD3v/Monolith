import AppKit
import MonolithKit

/// Open Quickly: a file by a part of its name.
extension EditorViewController {
    /// Without text: the other open documents, the one used last first.
    func quickOpen() {
        openPicker("Open Quickly") { panel in
            panel.onText = { [weak self, weak panel] typed in
                guard let self, let panel else { return }
                let query = typed.trimmingCharacters(in: .whitespaces)
                if query.isEmpty {
                    self.search?.cancel()
                    panel.show(self.otherPaths.map { self.fileRow($0, Paths.relative($0, to: self.model.rootPath)) })
                    return
                }
                self.ask(SearchFiles(query: query), in: panel) { [weak self, weak panel] answer in
                    guard let self else { return }
                    panel?.show(answer.items.map { self.fileRow($0.path, $0.rel, $0.positions) }, message: "No file has a name like that")
                }
            }
        }
    }

    /// The name first, then its folder. `positions` are those of the matching letters in `rel`.
    private func fileRow(_ path: String, _ rel: String, _ positions: [Int] = []) -> PickerPanel.Row {
        let name = Paths.name(rel)
        let start = rel.utf16.count - name.utf16.count
        let matches = positions.filter { $0 >= start }.map { NSRange(location: $0 - start, length: 1) }
        let detail = Paths.folder(rel) + (editedPaths.contains(path) ? "   Edited" : "")
        return PickerPanel.Row(text: name, matches: matches, detail: detail) { [weak self] in
            self?.open(path: path)
            self?.focusEditor()
        }
    }
}
