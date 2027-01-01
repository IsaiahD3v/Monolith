import AppKit
import MonolithKit

/// Goes to a line by its number.
extension EditorViewController {
    func goToLine() {
        guard let pane else { return }
        openPicker("Go to Line", width: 320) { panel in
            panel.onReturn = { [weak panel] typed in
                guard let place = TextPlaces.lineAndColumn(typed) else {
                    NSSound.beep()
                    return true
                }
                panel?.dismiss()
                let before = pane.place()
                pane.go(toLine: place.line, column: place.column ?? 1)
                self.leave(before)
                self.focusEditor()
                return true
            }
        }
    }
}
