import AppKit
import MonolithKit

/// Tidies the file on show when the user asks for it.
extension EditorViewController {
    /// Says how it went.
    func formatNow() async -> String {
        guard let pane else { return "Open a file first" }
        if pane.document.isReadOnly { return "This file can’t be changed" }
        let before = pane.document.text().copy() as? NSString
        guard let tool = await formatter.format(pane.document) else {
            return "There is no formatter for \(pane.document.name), or it can’t read the code yet"
        }
        return before?.isEqual(to: String(pane.document.text())) == true ? "Already tidy, says \(tool)" : "Tidied by \(tool), and ⌘Z undoes it"
    }
}
