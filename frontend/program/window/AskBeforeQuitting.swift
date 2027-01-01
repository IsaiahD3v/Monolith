import AppKit
import MonolithKit

/// Asks about unsaved text and running programs before the app quits.
extension MainWindowController {
    var needsToAskBeforeQuitting: Bool { !editor.editedPaths.isEmpty || !busyTitles.isEmpty }
    private var busyTitles: [String] { terminal.busyTitles + agent.busyTitles }

    /// Asks about unsaved text, then about programs that still run. True: quit.
    func askBeforeQuitting() async -> Bool {
        guard let window else { return true }
        window.makeKeyAndOrderFront(nil)
        // One sheet at a time: a sheet over a sheet would wait forever.
        guard window.attachedSheet == nil else {
            NSSound.beep()
            return false
        }
        await editor.saveBeforeQuitting()
        let edited = editor.editedPaths.map(Paths.name)
        if !edited.isEmpty {
            let alert = NSAlert()
            alert.messageText = edited.count == 1 ? "Save the changes to “\(edited[0])”?" : "Save the changes to \(edited.count) files?"
            alert.informativeText = edited.count == 1 ? "Your changes are lost if you don’t save them."
                : edited.prefix(10).joined(separator: "\n") + "\n\nYour changes are lost if you don’t save them."
            alert.addButton(withTitle: "Save")
            alert.addButton(withTitle: "Cancel")
            alert.addButton(withTitle: "Don’t Save")
            switch await alert.beginSheetModal(for: window) {
            case .alertFirstButtonReturn:
                do { try await editor.saveAll() } catch {
                    model.present(error: error)
                    return false
                }
                // Typed while it was being saved, or a file that saveAll had to skip.
                if !editor.editedPaths.isEmpty { return false }
            case .alertThirdButtonReturn: break
            default: return false
            }
        }
        let busy = busyTitles
        if !busy.isEmpty {
            let alert = NSAlert()
            alert.messageText = "Quit and stop what is running?"
            alert.informativeText = busy.prefix(10).joined(separator: "\n")
            alert.addButton(withTitle: "Quit")
            alert.addButton(withTitle: "Cancel")
            if await alert.beginSheetModal(for: window) != .alertFirstButtonReturn { return false }
        }
        return true
    }
}
