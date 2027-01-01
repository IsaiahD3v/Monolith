import AppKit
import MonolithKit

/// Finds a text in every file of the folder.
extension EditorViewController {
    func searchInFolder() {
        var asked: String?
        openPicker("Search in Folder", width: 720) { panel in
            @MainActor func start(_ query: String, after wait: Duration) {
                ask(SearchText(query: query), after: wait, in: panel) { [weak self, weak panel] answer in
                    guard let self else { return }
                    asked = query
                    // One row for a line, however often the text is in it.
                    let found = answer.matches
                    let rows = found.indices
                        .filter { $0 == 0 || found[$0].line != found[$0 - 1].line || found[$0].path != found[$0 - 1].path }
                        .map { self.matchRow(found[$0]) }
                    panel?.show(rows, message: "Nothing found")
                }
            }
            panel.onText = { [weak self, weak panel] typed in
                asked = nil
                if typed.isEmpty {
                    self?.search?.cancel()
                    panel?.show([])
                } else {
                    start(typed, after: .milliseconds(300))
                }
            }
            // Return doesn't wait. Once the answer is there, it opens the chosen row.
            panel.onReturn = { typed in
                if typed.isEmpty || asked == typed { return false }
                start(typed, after: .zero)
                return true
            }
        }
    }

    private func matchRow(_ match: SearchText.Match) -> PickerPanel.Row {
        let text = match.preview.trimmingCharacters(in: .whitespaces)
        return PickerPanel.Row(text: text, detail: "\(match.rel):\(match.line)") { [weak self] in
            self?.open(path: match.path, line: match.line, column: match.column)
        }
    }
}
