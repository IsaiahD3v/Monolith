import AppKit
import MonolithKit

/// Typing, the arrow keys, Return and Escape.
extension PickerPanel: NSTextFieldDelegate {
    func controlTextDidChange(_ obj: Notification) { onText?(field.stringValue) }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        switch commandSelector {
        case #selector(NSResponder.moveUp(_:)): move(-1)
        case #selector(NSResponder.moveDown(_:)): move(1)
        case #selector(NSResponder.insertNewline(_:)):
            if onReturn?(field.stringValue) != true { choose(table.selectedRow) }
        case #selector(NSResponder.cancelOperation(_:)): dismiss()
        default: return false
        }
        return true
    }

    private func move(_ step: Int) {
        guard !rows.isEmpty else { return }
        let row = min(max(table.selectedRow + step, 0), rows.count - 1)
        table.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        table.scrollRowToVisible(row)
    }
}
