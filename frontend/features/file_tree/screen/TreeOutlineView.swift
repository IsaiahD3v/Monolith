import AppKit
import MonolithKit

/// Finder's keys: Return renames, Command-Down opens, Command-Delete moves to the Trash.
/// The arrows, and typing the start of a name, work as in every outline view.
@MainActor
final class TreeOutlineView: NSOutlineView {
    var onRename: (() -> Void)?
    var onOpen: (() -> Void)?
    var onTrash: (() -> Void)?

    // The outline view moves every level in by the same, until deep names have no room. `TreeIndent` takes some back.

    override func frameOfOutlineCell(atRow row: Int) -> NSRect {
        var frame = super.frameOfOutlineCell(atRow: row)
        if !frame.isEmpty { frame.origin.x -= TreeIndent.saved(level: level(forRow: row)) }
        return frame
    }

    override func frameOfCell(atColumn column: Int, row: Int) -> NSRect {
        var frame = super.frameOfCell(atColumn: column, row: row)
        let saved = TreeIndent.saved(level: level(forRow: row))
        guard saved > 0 else { return frame }
        // So far in, the outline view's own frame may be past the edge. The first row, which is never moved in, ends at it.
        let end = super.frameOfCell(atColumn: column, row: 0).maxX
        frame.origin.x -= saved
        frame.size.width = max(0, end - frame.minX)
        return frame
    }

    override func keyDown(with event: NSEvent) {
        let command = event.modifierFlags.contains(.command)
        switch (event.keyCode, command) {
        case (36, false), (76, false): onRename?()
        case (125, true): onOpen?()
        case (51, true): onTrash?()
        default: super.keyDown(with: event)
        }
    }
}
