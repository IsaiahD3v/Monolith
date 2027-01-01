import AppKit
import MonolithKit

/// Opens the panel, and replaces in the line or the file on show.
extension EditorViewController {
    func showReplace() {
        guard let window = view.window else { return }
        let panel = replacePanel ?? ReplacePanel()
        replacePanel = panel
        panel.onReplace = { [weak self, weak panel] order in
            if let self, let panel { self.replace(order, panel) }
        }
        var selected: String?
        if let pane, case let range = pane.textView.selectedRange(), range.length > 0, range.length < 1000,
           case let text = pane.text.substring(with: range), !text.contains("\n") { selected = text }
        panel.open(over: window, selected: selected, hasFile: pane != nil, hasFolder: model.rootPath != nil)
    }

    private func replace(_ order: ReplacePanel.Order, _ panel: ReplacePanel) {
        if order.scope == .folder {
            Task {
                panel.isBusy = true
                await replaceInFolder(order, panel)
                panel.isBusy = false
            }
            return
        }
        guard let pane else { return panel.say("No file is open") }
        let range = order.scope == .line ? pane.selectedLines : NSRange(location: 0, length: pane.text.length)
        let count = pane.replace(order.find, with: order.replacement, in: range, matchCase: order.matchCase)
        panel.say(count == 0 ? "Not found" : "\(places(count)) replaced")
    }

    func places(_ count: Int) -> String { count == 1 ? "1 place" : "\(count) places" }
}
