import AppKit
import MonolithKit

/// What the system's text view reports: keys, changes and the selection.
extension CodePane: NSTextViewDelegate, NSTextStorageDelegate {
    func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if block != nil { showBlock(nil) }
        guard !textView.hasMarkedText(), textView.selectedRanges.count == 1 else { return false }
        if cursors != nil { return keyAtCursors(commandSelector) }
        let selection = textView.selectedRange()
        switch commandSelector {
        case #selector(NSResponder.insertNewline(_:)):
            perform(EditPlan.newline(text, selection, lines: lines, unit: unit, language: document.language))
        case #selector(NSResponder.insertTab(_:)):
            perform(EditPlan.indent(text, selection, lines: lines, unit: unit))
        case #selector(NSResponder.insertBacktab(_:)):
            perform(EditPlan.outdent(text, selection, lines: lines, unit: unit))
        case #selector(NSResponder.deleteBackward(_:)):
            guard let plan = pairs.backspace(selection) else { return false }
            perform(plan)
        default:
            return false
        }
        return true
    }

    /// What couldn't be read would be lost with the next save.
    func textView(_ textView: NSTextView, shouldChangeTextIn affected: NSRange, replacementString: String?) -> Bool {
        if !document.isLocked || isLoading { return true }
        NSSound.beep()
        return false
    }

    nonisolated func textStorage(_ textStorage: NSTextStorage, didProcessEditing editedMask: NSTextStorageEditActions,
                                 range editedRange: NSRange, changeInLength delta: Int) {
        guard editedMask.contains(.editedCharacters) else { return }
        MainActor.assumeIsolated {
            // The range may be larger than the change itself, never smaller.
            let old = NSRange(location: editedRange.location, length: editedRange.length - delta)
            let count = lines.lineCount
            lines.replaced(old, newLength: editedRange.length, in: text)
            pairs.replaced(old, newLength: editedRange.length)
            highlighter.replaced(old, newLength: editedRange.length)
            document.replaced(old, newLength: editedRange.length)
            folding?.replaced(old, newLength: editedRange.length)
            if editedRange.length > 0 { lookForBoxes(in: text.substring(with: editedRange)) }
            if lines.lineCount != count { onLinesChanged?(lines.line(at: old.location), lines.lineCount - count) }
            if lines.lineCount != count {
                typedLine.line = 0
                firstChangedLine = min(firstChangedLine ?? .max, lines.line(at: old.location))
            }
        }
    }

    func textDidChange(_ notification: Notification) {
        if !isApplying { changed() }
    }

    func changed() {
        showBlock(nil)
        document.textChanged()
        if let folding, let layout = textView.layoutManager, folding.layOutOpened(layout) { foldsChanged() }
        if cursors != nil, !isSettingCursors { dropCursors() } // undo, or a change on disk
        if document.isEdited { onEdited?() }
        if let line = firstChangedLine {
            firstChangedLine = nil
            if numbersWidth != numbers.width(lineCount: lines.lineCount) { applyShape() }
            numbers.redraw(fromLine: line)
        } else if !textView.isHorizontallyResizable {
            // The line may have a row more or less now, which moves the numbers below it. Mostly it doesn't.
            let line = currentLine
            if let top = top(of: lines.start(ofLine: line)), let next = line < lines.lineCount ? self.top(of: lines.start(ofLine: line + 1)) : .infinity,
               typedLine != (line, next - top) {
                typedLine = (line, next - top)
                numbers.redraw(fromLine: line)
            }
        }
        if superview != nil { highlighter.textChanged() }
    }

    func textViewDidChangeSelection(_ notification: Notification) {
        let selection = textView.selectedRange()
        guard selection.end <= lines.length else { return } // in the middle of an edit
        pairs.cursorMoved(to: selection)
        showBlock(nil)
        if cursors != nil, !isSettingCursors { dropCursors() }
        if folding != nil { openFoldAtSelection() }
        numbers.setCurrentLine(lines.line(at: selection.location))
    }

    func textView(_ textView: NSTextView, willChangeSelectionFromCharacterRanges old: [NSValue],
                  toCharacterRanges new: [NSValue]) -> [NSValue] {
        guard folding != nil, self.textView.isInCommand, old.count == 1, new.count == 1 else { return new }
        return [NSValue(range: stepOver(old[0].rangeValue, new[0].rangeValue))]
    }

    func undoManager(for view: NSTextView) -> UndoManager? { undo }
}
