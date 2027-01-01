import AppKit
import MonolithKit

/// Adds cursors, and goes back to the main one.
///
/// The text view has the main cursor; the files here draw the others and do for all of them what a key does for one.
/// All of it is gone again when there is one cursor.
extension CodePane {
    func toggleCursor(at offset: Int) {
        change { $0.toggle(at: offset); return true }
    }

    func addCursor(above: Bool) -> Bool { change { $0.addLine(above: above, lines: lines) } }
    func selectNext() -> Bool { change { $0.addNext(in: text) } }
    func selectEvery() -> Bool { change { $0.addAll(in: text) } }

    @discardableResult
    private func change(_ body: (inout Cursors) -> Bool) -> Bool {
        guard !textView.hasMarkedText() else { return false }
        var new = cursors ?? Cursors(textView.selectedRange())
        guard body(&new) else { return false }
        use(new)
        return true
    }

    /// Back to the main one.
    func dropCursors() {
        guard cursors != nil else { return }
        cursors = nil
        cursorsMoved()
    }

    func use(_ new: Cursors) {
        isSettingCursors = true
        textView.setSelectedRange(new.mainRange)
        isSettingCursors = false
        cursors = new.count > 1 ? new : nil
        cursorsMoved()
        textView.scrollRangeToVisible(new.mainRange)
    }
}
