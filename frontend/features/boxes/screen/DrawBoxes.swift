import AppKit
import MonolithKit

/// White boxes for hidden and unreadable characters, and what the pointer is told over one.
extension CodePane {
    /// Gives the layout what it needs now: folds, boxes, both or nothing.
    func updateShaper() {
        guard let layout = textView.layoutManager else { return }
        shaper.folding = folding
        let isNeeded = folding != nil || shaper.boxWidth > 0
        layout.delegate = isNeeded ? shaper : nil
        textView.onDraw = isNeeded ? { [unowned self] in
            self.drawFoldMarks(in: $0)
            self.drawBoxes(in: $0)
        } : nil
    }

    /// New text arrived: from the file, a key or the clipboard. Must not ask the layout for anything.
    func lookForBoxes(in new: String) {
        guard settings.showsBoxes, HiddenCharacters.needsBoxes(new) else { return }
        if shaper.boxWidth == 0 { turnBoxes(on: true) }
        // Otherwise the letters after such a character would be shown in an order that isn't the one they have. The
        // typesetter is shared by all texts of the app, so this one gets its own.
        if !keepsOrder, HiddenCharacters.turnsAround(new) {
            keepsOrder = true
            let typesetter = NSATSTypesetter()
            typesetter.bidiProcessingEnabled = false
            textView.layoutManager?.typesetter = typesetter
        }
    }

    private func turnBoxes(on: Bool) {
        let font = style?.font ?? Theme.codeFont(settings)
        shaper.boxWidth = on ? max(6, ("0" as NSString).size(withAttributes: [.font: font]).width) : 0
        updateShaper()
    }

    /// The switch in Settings or the font may have changed.
    func boxesChanged() {
        let old = shaper.boxWidth
        hadBoxes = settings.showsBoxes
        if settings.showsBoxes {
            if old > 0 { turnBoxes(on: true) } else { lookForBoxes(in: text as String) }
        } else if old > 0 {
            turnBoxes(on: false)
            if keepsOrder { textView.layoutManager?.typesetter.bidiProcessingEnabled = true } // its own one by now
            keepsOrder = false
        }
        guard shaper.boxWidth != old, let layout = textView.layoutManager else { return }
        let all = NSRange(location: 0, length: storage.length)
        keepingPlace {
            layout.invalidateGlyphs(forCharacterRange: all, changeInLength: 0, actualCharacterRange: nil)
            layout.invalidateLayout(forCharacterRange: all, actualCharacterRange: nil)
        }
        textView.needsDisplay = true
        boxNotes.update(self)
    }

    /// The boxes in a part of the text view, at most so many.
    func boxes(in area: NSRect, most: Int = .max) -> [(rect: NSRect, value: UInt32)] {
        guard shaper.boxWidth > 0, let layout = textView.layoutManager, let container = textView.textContainer else { return [] }
        let origin = textView.textContainerOrigin
        let glyphs = layout.glyphRange(forBoundingRect: area.offsetBy(dx: -origin.x, dy: -origin.y), in: container)
        let places = layout.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
        var found: [(rect: NSRect, value: UInt32)] = []
        var place = places.location
        while place < min(places.end, text.length), found.count < most {
            defer { place += 1 }
            guard let box = HiddenCharacters.box(at: place, in: text), box.range.location == place else { continue }
            if folding?.folds.fold(at: place) != nil { continue }
            let glyph = layout.glyphIndexForCharacter(at: place)
            let row = layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil), at = layout.location(forGlyphAt: glyph)
            let font = style?.font ?? .systemFont(ofSize: 13)
            let height = ceil(font.capHeight) + 2
            let rect = NSRect(x: origin.x + row.minX + at.x + 1, y: origin.y + row.minY + at.y - height + 1,
                              width: shaper.boxWidth - 2, height: height)
            if rect.intersects(area) { found.append((rect, box.value)) }
        }
        return found
    }

    private func drawBoxes(in dirty: NSRect) {
        let boxes = boxes(in: dirty)
        if boxes.isEmpty { return }
        for box in boxes {
            let path = NSBezierPath(roundedRect: box.rect.insetBy(dx: 0.5, dy: 0.5), xRadius: 1.5, yRadius: 1.5)
            NSColor.white.setFill()
            path.fill()
            NSColor(white: 0, alpha: 0.55).setStroke() // to be seen on a white page too
            path.stroke()
        }
        boxNotes.updateSoon(self)
    }

    /// Why there is a box of this kind in this file.
    func why(_ value: UInt32) -> String {
        HiddenCharacters.why(value, encoding: document.unreadable > 0 ? document.encodingTitle : nil)
    }
}

/// The notes that appear when the pointer rests on a box. Only the boxes in sight have one.
@MainActor
final class BoxNotes: NSObject, NSViewToolTipOwner {
    private var tags: [NSView.ToolTipTag] = []
    private var notes: [(rect: NSRect, text: String)] = []
    private var waiting: Task<Void, Never>?
    private static let most = 200

    /// Once the scrolling or typing pauses.
    func updateSoon(_ pane: CodePane) {
        waiting?.cancel()
        waiting = Task { [weak self, weak pane] in
            try? await Task.sleep(for: .milliseconds(150))
            if let pane, !Task.isCancelled { self?.update(pane) }
        }
    }

    func update(_ pane: CodePane) {
        let new = pane.boxes(in: pane.textView.visibleRect, most: Self.most).map { (rect: $0.rect.insetBy(dx: -1, dy: -2), text: pane.why($0.value)) }
        guard new.map(\.rect) != notes.map(\.rect) || new.map(\.text) != notes.map(\.text) else { return }
        tags.forEach { pane.textView.removeToolTip($0) }
        notes = new
        tags = new.map { pane.textView.addToolTip($0.rect, owner: self, userData: nil) }
    }

    func note(at point: NSPoint) -> String? { notes.first { $0.rect.contains(point) }?.text }

    nonisolated func view(_ view: NSView, stringForToolTip tag: NSView.ToolTipTag, point: NSPoint, userData data: UnsafeMutableRawPointer?) -> String {
        MainActor.assumeIsolated { note(at: point) ?? "" }
    }
}
