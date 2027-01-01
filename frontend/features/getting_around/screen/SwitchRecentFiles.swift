import AppKit
import MonolithKit

/// Control-Tab goes through the files used last.
extension EditorViewController {
    /// Control-Tab. The order of the files stays as it was until Control is let go.
    func nextRecent(backwards: Bool) {
        if cycle == nil {
            guard let currentPath, let new = RecentCycle([currentPath] + otherPaths) else { return NSSound.beep() }
            cycle = new
            if let place = pane?.place() { jumps.leave(place) }
        }
        if let path = cycle?.next(backwards: backwards) { open(path: path, isJump: false) }
    }

    /// Control was let go: the file on show is the one used last.
    func endCycle() {
        guard cycle != nil else { return }
        cycle = nil
        if let pane { used(pane) }
    }
}
