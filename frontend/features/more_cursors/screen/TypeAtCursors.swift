import AppKit
import MonolithKit

/// Keys, pasting and copying with several cursors.
extension CodePane {
    /// Typed or pasted text. False: there is one cursor, and it is somebody else's business.
    func typeAtCursors(_ typed: String) -> Bool {
        edit { $0.edited { .insert(typed, $1) } }
    }

    func pasteAtCursors(_ pasted: String) -> Bool { edit { $0.pasted(pasted) } }

    /// Nil: copy as usual.
    func copyAtCursors(cut: Bool) -> String? {
        guard let copied = cursors?.copied(from: text), !copied.isEmpty else { return nil }
        if cut { edit { $0.edited { $1.length > 0 ? .insert("", $1) : nil } } }
        return copied
    }

    @discardableResult
    func edit(_ body: (Cursors) -> (edits: [TextEdit], cursors: Cursors)) -> Bool {
        guard let cursors else { return false }
        let done = body(cursors)
        clearExtraSelections()
        isSettingCursors = true
        let isApplied = done.edits.isEmpty || apply(done.edits)
        isSettingCursors = false
        if isApplied { use(done.cursors) } else { dropCursors() }
        return true
    }

    /// A key that isn't text. False: it only makes sense for one cursor, which is all there is now.
    func keyAtCursors(_ selector: Selector) -> Bool {
        guard var moved = cursors else { return false }
        func delete(_ step: Cursors.Step) -> Bool {
            edit { cursors in
                var wider = cursors
                let ranges = cursors.ranges
                wider.move(step, selecting: true, in: text, lines: lines)
                // Where something is selected, that alone goes.
                guard wider.count == cursors.count else { return wider.edited { .insert("", $1) } }
                return cursors.edited { i, _ in .insert("", ranges[i].length > 0 ? ranges[i] : wider[i]) }
            }
        }
        let steps: [Selector: (Cursors.Step, Bool)] = [
            #selector(NSResponder.moveLeft(_:)): (.left, false), #selector(NSResponder.moveLeftAndModifySelection(_:)): (.left, true),
            #selector(NSResponder.moveRight(_:)): (.right, false), #selector(NSResponder.moveRightAndModifySelection(_:)): (.right, true),
            #selector(NSResponder.moveUp(_:)): (.up, false), #selector(NSResponder.moveUpAndModifySelection(_:)): (.up, true),
            #selector(NSResponder.moveDown(_:)): (.down, false), #selector(NSResponder.moveDownAndModifySelection(_:)): (.down, true),
            #selector(NSResponder.moveWordLeft(_:)): (.wordLeft, false), #selector(NSResponder.moveWordLeftAndModifySelection(_:)): (.wordLeft, true),
            #selector(NSResponder.moveWordRight(_:)): (.wordRight, false), #selector(NSResponder.moveWordRightAndModifySelection(_:)): (.wordRight, true),
            #selector(NSResponder.moveToLeftEndOfLine(_:)): (.lineStart, false), #selector(NSResponder.moveToLeftEndOfLineAndModifySelection(_:)): (.lineStart, true),
            #selector(NSResponder.moveToRightEndOfLine(_:)): (.lineEnd, false), #selector(NSResponder.moveToRightEndOfLineAndModifySelection(_:)): (.lineEnd, true),
            #selector(NSResponder.moveToBeginningOfLine(_:)): (.lineStart, false), #selector(NSResponder.moveToEndOfLine(_:)): (.lineEnd, false),
        ]
        if let (step, selecting) = steps[selector] {
            moved.move(step, selecting: selecting, in: text, lines: lines)
            use(moved)
            return true
        }
        switch selector {
        case #selector(NSResponder.insertNewline(_:)):
            return edit { $0.edited { .newline(text, $1, lines: lines, unit: unit, language: document.language) } }
        case #selector(NSResponder.insertTab(_:)): return edit { $0.edited { .insert(unit, $1) } }
        case #selector(NSResponder.deleteBackward(_:)): return edit { $0.edited { EditPlan.delete(text, $1, forward: false) } }
        case #selector(NSResponder.deleteForward(_:)): return edit { $0.edited { EditPlan.delete(text, $1, forward: true) } }
        case #selector(NSResponder.deleteWordBackward(_:)): return delete(.wordLeft)
        case #selector(NSResponder.deleteWordForward(_:)): return delete(.wordRight)
        case #selector(NSResponder.deleteToBeginningOfLine(_:)): return delete(.lineStart)
        case #selector(NSResponder.cancelOperation(_:)), #selector(NSTextView.complete(_:)):
            dropCursors()
            return true
        default:
            dropCursors()
            return false
        }
    }
}
