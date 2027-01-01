import AppKit
import MonolithKit

/// The dots in place of what is folded. A click on them opens it.
extension CodePane {
    /// Where the dots of a fold stand: behind the line that stays.
    private func markRect(_ fold: NSRange) -> NSRect? {
        guard let layout = textView.layoutManager, fold.location < storage.length else { return nil }
        let glyph = layout.glyphIndexForCharacter(at: fold.location)
        guard glyph < layout.numberOfGlyphs else { return nil }
        let row = layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
        let place = layout.location(forGlyphAt: glyph), origin = textView.textContainerOrigin
        let font = textView.typingAttributes[.font] as? NSFont ?? .systemFont(ofSize: 13)
        let size = (Folding.mark as NSString).size(withAttributes: [.font: font])
        return NSRect(x: origin.x + row.minX + place.x + 6, y: origin.y + row.minY + place.y - font.ascender,
                      width: size.width + 8, height: ceil(font.ascender - font.descender))
    }

    func drawFoldMarks(in dirty: NSRect) {
        guard let folding else { return }
        let seen = visibleRange
        for fold in folding.folds.ranges where fold.location <= seen.end && fold.end >= seen.location {
            guard let rect = markRect(fold), rect.intersects(dirty) else { continue }
            NSColor.quaternaryLabelColor.setFill()
            NSBezierPath(roundedRect: rect, xRadius: 4, yRadius: 4).fill()
            let font = textView.typingAttributes[.font] as? NSFont ?? .systemFont(ofSize: 13)
            (Folding.mark as NSString).draw(at: NSPoint(x: rect.minX + 4, y: rect.minY),
                                            withAttributes: [.font: font, .foregroundColor: NSColor.secondaryLabelColor])
        }
    }

    /// A click on the dots opens the fold.
    func openFold(at point: NSPoint) -> Bool {
        unfold(folding?.folds.ranges.first { markRect($0)?.contains(point) == true })
    }
}
