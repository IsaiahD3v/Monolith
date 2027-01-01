import AppKit
import MonolithKit

/// Goes to where a name is defined.
extension EditorViewController {
    /// The definition of the name at the cursor.
    func goToDefinition() {
        guard let pane, let name = pane.name() else { return NSSound.beep() }
        goToDefinition(name.text, name.range)
    }

    /// A click with Command. False if there is no name there.
    func goToDefinition(at offset: Int) -> Bool {
        guard let pane, let name = pane.name(at: offset) else { return false }
        goToDefinition(name.text, name.range)
        return true
    }

    func goToDefinition(_ name: String, _ range: NSRange) {
        hover?.cancel()
        let task = definitions(of: name, range)
        Task { [weak self] in
            let found = await task.value
            guard let self else { return }
            self.lookup = nil // files change: ask again the next time
            self.pane?.underline(nil)
            guard let found, let first = found.first else { return NSSound.beep() }
            if found.count == 1 { return self.open(path: first.path, line: first.line, column: first.column) }
            self.openPicker("Definitions of \(name)") { panel in
                panel.onText = { [weak self, weak panel] typed in
                    let shown = typed.isEmpty ? found : found.filter { $0.rel.localizedCaseInsensitiveContains(typed) }
                    panel?.show(shown.map { symbol in
                        PickerPanel.Row(text: symbol.name, detail: "\(symbol.kind)   \(symbol.rel):\(symbol.line)") {
                            self?.open(path: symbol.path, line: symbol.line, column: symbol.column)
                        }
                    }, message: "None of them is in a file like that")
                }
            }
        }
    }
}
