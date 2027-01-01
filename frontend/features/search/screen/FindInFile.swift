import AppKit
import MonolithKit

/// Finds a text in the file on show, with the system's own bar.
extension EditorViewController {
    func showFind() { find(.showFindInterface) }
    func findNext() { find(.nextMatch) }
    func findPrevious() { find(.previousMatch) }

    /// The system's find bar takes its orders from the tag of a menu item.
    func find(_ action: NSTextFinder.Action) {
        guard let pane else { return }
        let item = NSMenuItem()
        item.tag = action.rawValue
        pane.textView.performTextFinderAction(item)
    }
}
