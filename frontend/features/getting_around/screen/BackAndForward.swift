import AppKit
import MonolithKit

/// Back to where the cursor was, and forward again.
extension EditorViewController {
    /// Remembers a place if the cursor is somewhere else by now.
    func leave(_ before: Place) {
        guard let now = pane?.place(), !JumpStack.isNear(before, now) else { return }
        jumps.leave(before)
    }

    func goBack() { go(to: jumps.goBack(from: pane?.place())) }
    func goForward() { go(to: jumps.goForward(from: pane?.place())) }

    func go(to place: Place?) {
        guard let place else { return NSSound.beep() }
        open(path: place.path, line: place.line, column: place.column, isJump: false)
    }
}
