// Draws the other cursors and their selections.

import AppKit
import MonolithKit

extension CodePane {
    func clearExtraSelections() {
        guard let layout = textView.layoutManager else { return }
        for old in extraSelections {
            let old = NSIntersectionRange(old, NSRange(location: 0, length: storage.length))
            if old.length > 0 { layout.removeTemporaryAttribute(.backgroundColor, forCharacterRange: old) }
        }
        extraSelections = []
    }

    /// The cursors, the text or the part on screen changed.
    func cursorsMoved() {
        guard cursors != nil || cursorView != nil else { return }
        clearExtraSelections()
        guard let cursors, let layout = textView.layoutManager else {
            cursorView?.removeFromSuperview()
            cursorView = nil
            return
        }
        let view = cursorView ?? CursorView()
        if cursorView == nil {
            cursorView = view
            textView.addSubview(view)
        }
        for range in cursors.others where range.length > 0 {
            layout.addTemporaryAttribute(.backgroundColor, value: NSColor.selectedTextBackgroundColor, forCharacterRange: range)
            extraSelections.append(range)
        }
        // Only those on screen: the place of the others would have to be laid out first.
        let seen = visibleRange, area = textView.visibleRect
        view.frame = area
        view.show(cursors.otherHeads.filter { $0 >= seen.location && $0 <= seen.end }.compactMap(caret).map { $0.offsetBy(dx: -area.minX, dy: -area.minY) })
    }

    /// Where a cursor before the character at `offset` stands, in the text view.
    func caret(_ offset: Int) -> NSRect? {
        guard let layout = textView.layoutManager, let container = textView.textContainer else { return nil }
        let font = textView.typingAttributes[.font] as? NSFont ?? .systemFont(ofSize: 13)
        let origin = textView.textContainerOrigin, height = ceil(font.ascender - font.descender)
        if offset < storage.length {
            let glyph = layout.glyphIndexForCharacter(at: offset)
            guard glyph < layout.numberOfGlyphs else { return nil }
            let row = layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil), place = layout.location(forGlyphAt: glyph)
            return NSRect(x: origin.x + row.minX + place.x, y: origin.y + row.minY + place.y - font.ascender, width: 1.5, height: height)
        }
        let extra = layout.extraLineFragmentRect
        if extra.height > 0 { return NSRect(x: origin.x + extra.minX + container.lineFragmentPadding, y: origin.y + extra.minY, width: 1.5, height: height) }
        guard layout.numberOfGlyphs > 0 else { return nil }
        let last = layout.boundingRect(forGlyphRange: NSRange(location: layout.numberOfGlyphs - 1, length: 1), in: container)
        return NSRect(x: origin.x + last.maxX, y: origin.y + last.minY, width: 1.5, height: height)
    }
}

/// The extra cursors: one shape for all. They don't blink, so they cost nothing while nobody types.
final class CursorView: NSView {
    private let shape = CAShapeLayer()

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(shape)
        setAccessibilityElement(false)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func show(_ carets: [NSRect]) {
        let path = CGMutablePath()
        carets.forEach { path.addRect($0) }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shape.path = path
        shape.fillColor = Theme.accent.cgColor
        CATransaction.commit()
    }
}
