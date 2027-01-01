import AppKit
import MonolithKit

/// The cursor goes past a fold, or opens it.
extension CodePane {
    /// The arrow keys go past a fold. Anything else that ends up inside one opens it.
    func stepOver(_ old: NSRange, _ new: NSRange) -> NSRange {
        guard new.length == 0, let fold = folding?.folds.fold(around: new.location) else { return new }
        let isSideways = abs(new.location - old.location) <= 1, isDown = old.location <= fold.location
        if isDown, fold.end >= lines.length { return new }
        let line = isDown ? lines.line(at: fold.end) + 1 : lines.line(at: fold.location)
        let column = isSideways ? (isDown ? 1 : .max / 2) : lines.column(at: old.location)
        return NSRange(location: lines.offset(line: line, column: column), length: 0)
    }

    func openFoldAtSelection() {
        guard let folding, !folding.folds.isEmpty else { return }
        let selection = textView.selectedRange()
        let last = selection.length == 0 ? selection.location : selection.end - 1
        for place in [selection.location, last] {
            // All of it selected: that needn't open it.
            if let fold = folding.folds.fold(around: place), selection.location > fold.location || last < fold.end - 1 { unfold(fold) }
        }
    }
}
