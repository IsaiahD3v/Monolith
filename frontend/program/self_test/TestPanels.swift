import AppKit
import MonolithKit

/// The small panels for finding something.
extension SnapshotRun {
    func panels() async {
        let agents = (try? await model.client.send(AgentList()).agents) ?? []
        check("the core knows the agents", !agents.isEmpty)
        controller.perform(.toggleTerminal)
        await pause(0.3)
        if isTerminalVisible { controller.perform(.toggleTerminal) }
        await wait("the pane has the agent's card", seconds: 15) { !agent.agents.isEmpty }
        await picture("agents")
        let menu = NSMenu()
        controller.fillAgentMenu(menu)
        check("the Window menu has all agents", agents.allSatisfy { known in menu.items.contains { $0.title.hasPrefix(known.name) } },
              menu.items.map(\.title).joined(separator: "; "))

        controller.perform(.quickOpen)
        await search("inv", "quick open finds files")
        await picture("quick-open")
        (editor.picker?.firstResponder as? NSTextView)?.doCommand(by: #selector(NSResponder.insertNewline(_:)))
        await wait("Return opens the first one", found: { editor.currentPath ?? "" }) { editor.currentPath == root + "/web/invoice.ts" }

        controller.perform(.searchInFolder)
        await search("total", "search finds text")
        await picture("search")
        editor.picker?.dismiss()
    }

    func search(_ text: String, _ what: String) async {
        guard let picker = editor.picker, let field = picker.firstResponder as? NSTextView else { return check(what, false, "no field to type in") }
        field.insertText(text, replacementRange: NSRange(location: NSNotFound, length: 0))
        await wait(what) {
            guard picker.isVisible, let view = picker.contentView else { return false }
            return all(NSTableView.self, in: view).first?.numberOfRows ?? 0 > 0
        }
    }
}
