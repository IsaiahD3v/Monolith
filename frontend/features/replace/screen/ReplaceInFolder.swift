import AppKit
import MonolithKit

/// Replaces in every file of the folder.
extension EditorViewController {
    /// Counts first and asks, because this can't be undone from here.
    func replaceInFolder(_ order: ReplacePanel.Order, _ panel: ReplacePanel) async {
        var request = SearchReplace(query: order.find, replacement: order.replacement, caseSensitive: order.matchCase, dryRun: true)
        do {
            try await saveAll() // the files on disk are what is searched
            let found = try await model.client.send(request)
            guard found.matches > 0 else { return panel.say("Not found") }
            let alert = NSAlert()
            alert.messageText = "Replace \(places(found.matches)) in \(found.files == 1 ? "1 file" : "\(found.files) files")?"
            alert.informativeText = "“\(order.find.prefix(100))” becomes “\(order.replacement.prefix(100))”. "
                + "Files that aren’t open can’t be changed back with Undo."
            alert.addButton(withTitle: "Replace")
            alert.addButton(withTitle: "Cancel")
            guard await alert.beginSheetModal(for: panel) == .alertFirstButtonReturn else { return }
            try await saveAll()
            request.dryRun = false
            let done = try await model.client.send(request)
            for pane in openPanes { await pane.document.checkDisk() }
            if let first = done.failed.first {
                panel.say("\(places(done.matches)) replaced. \(done.failed.count) files not: \(first.message)")
            } else {
                panel.say("\(places(done.matches)) replaced")
            }
        } catch {
            panel.say(error.localizedDescription)
        }
    }
}
