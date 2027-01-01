import AppKit
import MonolithKit

/// Folds and unfolds.
extension CodePane {
    var tabWidth: Int { max(1, settings.tabWidth) }

    /// Folds what is below the line with the cursor, or the block around it. False: nothing to fold.
    func fold() -> Bool {
        guard let region = Folds.region(at: currentLine, in: text, lines: lines, tabWidth: tabWidth) else { return false }
        if folding?.folds.ranges.contains(region) == true { return false }
        fold([region])
        return true
    }

    func fold(_ regions: [NSRange]) {
        guard let layout = textView.layoutManager, !regions.isEmpty else { return }
        let folding = self.folding ?? Folding()
        self.folding = folding
        updateShaper()
        numbers.hiddenEnd = { [unowned self] in self.folding?.folds.fold(around: $0)?.end }
        keepingPlace {
            regions.forEach { folding.folds.add($0) }
            regions.forEach { folding.refresh($0, layout) }
        }
        // A cursor that would be hidden goes to the end of the line that stays.
        if let hiding = folding.folds.fold(around: textView.selectedRange().location) {
            textView.setSelectedRange(NSRange(location: hiding.location, length: 0))
        }
        foldsChanged()
    }

    func foldAll() -> Bool {
        let regions = Folds.all(in: text, lines: lines, tabWidth: tabWidth)
        fold(regions)
        return !regions.isEmpty
    }

    /// Opens the fold at the line with the cursor. False: there is none.
    func unfold() -> Bool {
        let end = lines.offset(line: currentLine, column: .max / 2)
        return unfold(folding?.folds.fold(at: end))
    }

    @discardableResult
    func unfold(_ fold: NSRange?) -> Bool {
        guard let fold, let folding, let layout = textView.layoutManager else { return false }
        folding.folds.remove(fold)
        folding.refresh(fold, layout)
        foldsChanged()
        return true
    }

    func unfoldAll() -> Bool {
        guard let folding, let layout = textView.layoutManager, !folding.folds.isEmpty else { return false }
        let ranges = folding.folds.ranges
        keepingPlace {
            folding.folds.removeAll()
            ranges.forEach { folding.refresh($0, layout) }
        }
        foldsChanged()
        return true
    }

    func foldsChanged() {
        if folding?.folds.isEmpty == true {
            numbers.hiddenEnd = nil
            folding = nil
            updateShaper()
        }
        numbers.needsDisplay = true
        textView.needsDisplay = true
        cursorsMoved()
        if superview != nil { highlighter.scrolled() }
    }
}
