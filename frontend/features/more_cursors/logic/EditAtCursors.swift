import Foundation

/// One edit, done at every cursor.
extension Cursors {
    /// Does the same at each of them. Gives the edits, from the last one to the first, and where the cursors are then.
    /// Nil from `plan`: nothing happens there. Where two would change the same text, the first one does it.
    public func edited(_ plan: (Int, NSRange) -> EditPlan?) -> (edits: [TextEdit], cursors: Cursors) {
        var edits: [TextEdit] = [], starts: [Int] = [], ends: [Int] = []
        var delta = 0, limit = 0
        for i in heads.indices {
            let own = self[i]
            if let plan = plan(i, own), let first = plan.edits.last, first.range.location >= limit || edits.isEmpty {
                starts.append(plan.selection.location + delta)
                ends.append(plan.selection.end + delta)
                edits += plan.edits.reversed()
                limit = max(plan.edits[0].range.end, limit)
                delta += plan.edits.reduce(0) { $0 + $1.text.utf16.count - $1.range.length }
            } else {
                let last = Array(edits.reversed())
                starts.append(TextEdit.move(own.location, by: last))
                ends.append(TextEdit.move(own.end, by: last, pushed: true))
            }
        }
        return (edits.reversed(), Cursors(anchors: starts, heads: ends, main: main))
    }

    /// What copying takes: each selection on a line of its own.
    public func copied(from text: NSString) -> String {
        ranges.filter { $0.length > 0 }.map { text.substring(with: $0) }.joined(separator: "\n")
    }

    /// Pasted text with as many lines as there are cursors gives each its own line. Else each gets all of it.
    public func pasted(_ text: String) -> (edits: [TextEdit], cursors: Cursors) {
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        let isShared = lines.count == count
        return edited { i, range in .insert(isShared ? lines[i] : text, range) }
    }
}
