import AppKit
import MonolithKit

/// Lines, names and places in the text, and going there.
extension CodePane {
    var currentLine: Int { lines.line(at: textView.selectedRange().location) }

    /// Where the cursor is, or an offset.
    func place(at offset: Int? = nil) -> Place {
        let offset = min(offset ?? textView.selectedRange().location, lines.length)
        return Place(path: document.path, line: lines.line(at: offset), column: lines.column(at: offset))
    }

    /// The name at an offset, or at the cursor.
    func name(at offset: Int? = nil) -> (text: String, range: NSRange)? {
        TextPlaces.name(at: offset ?? textView.selectedRange().location, in: text).map { (text.substring(with: $0), $0) }
    }

    /// Puts the cursor there and the line on screen, a third from the top if it wasn't visible yet.
    func go(toLine line: Int, column: Int) {
        superview?.layoutSubtreeIfNeeded()
        let place = NSRange(location: lines.offset(line: line, column: column), length: 0)
        textView.setSelectedRange(place)
        guard let top = top(of: place.location) else { return }
        let seen = textView.visibleRect
        if top < seen.minY || top > seen.maxY - 40 { scroll(to: top - seen.height / 3) }
        textView.scrollRangeToVisible(place)
    }

    /// Goes to the next character that nobody can see, after the cursor or else from the top.
    func showHidden() {
        let cursor = NSMaxRange(textView.selectedRange()), rest = text.substring(from: cursor)
        var range = HiddenCharacters.find(in: rest)?.first
        range?.location += cursor
        guard let range = range ?? HiddenCharacters.find(in: text as String)?.first else { return NSSound.beep() }
        go(toLine: lines.line(at: range.location), column: lines.column(at: range.location))
        textView.setSelectedRange(range)
        // It has no width itself, so its neighbours are lit up too.
        textView.showFindIndicator(for: NSIntersectionRange(NSRange(location: max(range.location - 1, 0), length: range.length + 2), NSRange(location: 0, length: text.length)))
    }

    /// Underlines a name whose definition is known, while Command is held.
    func underline(_ range: NSRange?) {
        guard let layout = textView.layoutManager, range != underlined else { return }
        if let old = underlined {
            let old = NSIntersectionRange(old, NSRange(location: 0, length: storage.length))
            if old.length > 0 { layout.removeTemporaryAttribute(.underlineStyle, forCharacterRange: old) }
        }
        underlined = range
        if let range, range.end <= storage.length {
            layout.addTemporaryAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, forCharacterRange: range)
        }
    }

    /// The top of the row that holds `offset`, in the text view.
    func top(of offset: Int) -> CGFloat? {
        guard let layout = textView.layoutManager else { return nil }
        let origin = textView.textContainerOrigin.y
        if storage.length == 0 { return origin }
        let offset = min(offset, storage.length - 1)
        layout.ensureLayout(forCharacterRange: NSRange(location: offset, length: 1))
        return layout.lineFragmentRect(forGlyphAt: layout.glyphIndexForCharacter(at: offset), effectiveRange: nil).minY + origin
    }

    func scroll(to y: CGFloat) {
        let clip = scrollView.contentView
        let highest = max(0, textView.frame.height - clip.bounds.height)
        clip.scroll(to: NSPoint(x: clip.bounds.minX, y: min(max(0, y), highest)))
        scrollView.reflectScrolledClipView(clip)
    }

    /// Runs `body`, then puts the line that was at the top back where it was. `edits`: what `body` does to the text.
    func keepingPlace(_ edits: [TextEdit] = [], _ body: () -> Void) {
        let seen = textView.visibleRect.minY
        guard storage.length > 0, seen > 0 else { return body() } // at the top: stay there
        let first = visibleRange.location
        let before = top(of: first)
        body()
        guard let before, let after = top(of: TextEdit.move(first, by: edits)) else { return }
        scroll(to: seen + after - before)
    }
}
