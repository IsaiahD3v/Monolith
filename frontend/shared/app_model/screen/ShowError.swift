import AppKit
import MonolithKit

/// Tells the user that something didn't work.
extension AppModel {
    func present(error: Error) {
        if error is CancellationError { return }
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "That didn’t work"
        alert.informativeText = error.localizedDescription
        if let window, window.isVisible, window.attachedSheet == nil {
            alert.beginSheetModal(for: window, completionHandler: nil)
        } else {
            alert.runModal()
        }
    }
}
