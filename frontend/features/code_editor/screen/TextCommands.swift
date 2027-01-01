import AppKit
import MonolithKit

/// Commands for the text on show. Each goes to the pane that carries it out.
extension EditorViewController {
    func toggleComment() {
        if pane?.toggleComment() != true { NSSound.beep() }
    }

    /// Commands that change or fold the text on show. A beep if there is nothing to do.
    func perform(_ command: Command) {
        guard let pane else { return NSSound.beep() }
        let isDone = switch command {
        case .moveLineUp: pane.moveLines(up: true)
        case .moveLineDown: pane.moveLines(up: false)
        case .duplicateLine: pane.duplicateLines()
        case .addCursorAbove: pane.addCursor(above: true)
        case .addCursorBelow: pane.addCursor(above: false)
        case .selectNext: pane.selectNext()
        case .selectEvery: pane.selectEvery()
        case .fold: pane.fold()
        case .unfold: pane.unfold()
        case .foldAll: pane.foldAll()
        case .unfoldAll: pane.unfoldAll()
        default: false
        }
        if !isDone { NSSound.beep() }
    }
}
