import Foundation

/// What a key does to the text beyond typing itself: the edits, from the last one to the first,
/// and the selection afterwards. Pure functions, so all of it is tested without a window.
public struct EditPlan: Equatable, Sendable {
    public var edits: [TextEdit]
    public var selection: NSRange

    /// Where an opening bracket or quote stands whose partner was added for the user.
    public var opened: Int?

    init(_ edits: [TextEdit], _ selection: NSRange, opened: Int? = nil) {
        self.edits = edits
        self.selection = selection
        self.opened = opened
    }

    /// The lines a selection touches. A selection that ends at the start of a line leaves that line alone.
    static func touchedLines(_ selection: NSRange, _ lines: LineIndex) -> ClosedRange<Int> {
        let first = lines.line(at: selection.location)
        return first...max(first, lines.line(at: max(selection.location, selection.end - 1)))
    }

    /// Edits to whole lines. A cursor keeps its place in the text; a selection grows with its lines.
    static func spanning(_ edits: [TextEdit], _ selection: NSRange, _ lines: LineIndex,
                                 _ touched: ClosedRange<Int>) -> EditPlan {
        if selection.length == 0 {
            // A closing mark put at the end of the line stays behind the cursor.
            let ahead = edits.filter { $0.range.location <= selection.location && !$0.text.hasPrefix(" ") || $0.text.allSatisfy { $0 == " " } }
            return EditPlan(edits, NSRange(location: TextEdit.move(selection.location, by: ahead, pushed: true), length: 0))
        }
        let atLineStart = lines.start(ofLine: touched.lowerBound) == selection.location
        let start = TextEdit.move(selection.location, by: edits, pushed: !atLineStart)
        let end = TextEdit.move(selection.end, by: edits, pushed: true)
        return EditPlan(edits, NSRange(location: start, length: max(0, end - start)))
    }
}
