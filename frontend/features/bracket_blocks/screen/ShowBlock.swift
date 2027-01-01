import AppKit
import MonolithKit

/// A double click on a bracket with Command held: everything from it to its partner gets a faint turquoise
/// ground. A click, a key or the same again takes it away.
extension CodePane {
    func isBracket(at offset: Int) -> Bool { offset < text.length && CodeBlock.isBracket(text.character(at: offset)) }

    func findBlock(at offset: Int, _ client: CoreClient) {
        findingBlock?.cancel()
        if let block, block.location == offset || block.end == offset + 1 { return showBlock(nil) }
        let request = CodeBlock(language: document.language, text: String(text), offset: offset)
        findingBlock = Task { [weak self] in
            let answer = try? await client.send(request)
            guard let self, !Task.isCancelled else { return }
            guard let range = answer?.range, text.isEqual(to: request.text) else { return NSSound.beep() }
            showBlock(range)
        }
    }

    func showBlock(_ range: NSRange?) {
        if range == nil { findingBlock?.cancel() }
        guard range != block else { return }
        block = range
        textView.needsDisplay = true
    }

    /// From the top of the first line to the bottom of the last, as wide as the text may be.
    func blockRect() -> NSRect? {
        guard let block, block.end <= storage.length, let first = row(of: block.location), let last = row(of: block.end - 1), let container = textView.textContainer else { return nil }
        let isOneRow = abs(first.minY - last.minY) < 1
        // As far left as the first or the last line begins.
        let starts = [block.location, block.end - 1].map { lines.start(ofLine: lines.line(at: $0)) }
        let left = isOneRow ? letter(block.location)?.minX : starts.compactMap { letter(firstLetter(from: $0))?.minX }.min()
        let right = isOneRow ? letter(block.end - 1)?.maxX : textView.textContainerOrigin.x + min(container.size.width, textView.visibleRect.maxX) - container.lineFragmentPadding
        guard let left, let right, right > left else { return nil }
        return NSRect(x: left - 4, y: first.minY - 1, width: right - left + 8, height: last.maxY - first.minY + 2)
    }

    func drawBlock(in dirty: NSRect) {
        guard let block, let rect = blockRect(), rect.intersects(dirty) else { return }
        let shape = NSBezierPath(roundedRect: rect, xRadius: 6, yRadius: 6)
        Theme.turquoise.withAlphaComponent(0.13).setFill()
        shape.fill()
        Theme.turquoise.withAlphaComponent(0.45).setStroke()
        shape.lineWidth = 1
        shape.stroke()
        Theme.turquoise.withAlphaComponent(0.45).setFill()
        for bracket in [block.location, block.end - 1] {
            if let place = letter(bracket) { NSBezierPath(roundedRect: place.insetBy(dx: -1, dy: 0), xRadius: 3, yRadius: 3).fill() }
        }
    }

    private func row(of offset: Int) -> NSRect? {
        guard let layout = textView.layoutManager else { return nil }
        let glyph = layout.glyphIndexForCharacter(at: offset)
        guard glyph < layout.numberOfGlyphs else { return nil }
        let origin = textView.textContainerOrigin
        return layout.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: nil).offsetBy(dx: origin.x, dy: origin.y)
    }

    private func letter(_ offset: Int) -> NSRect? {
        guard let layout = textView.layoutManager, let container = textView.textContainer else { return nil }
        let glyph = layout.glyphIndexForCharacter(at: offset)
        guard glyph < layout.numberOfGlyphs else { return nil }
        let origin = textView.textContainerOrigin
        return layout.boundingRect(forGlyphRange: NSRange(location: glyph, length: 1), in: container).offsetBy(dx: origin.x, dy: origin.y)
    }

    private func firstLetter(from start: Int) -> Int {
        var at = start
        while at < text.length - 1, [32, 9].contains(text.character(at: at)) { at += 1 }
        return at
    }
}

extension EditorViewController {
    /// A click with Command on a bracket. The first of two does nothing yet.
    func clickedBracket(at offset: Int, count: Int) -> Bool {
        guard let pane, pane.isBracket(at: offset) else { return false }
        if count == 2 { pane.findBlock(at: offset, model.client) }
        return true
    }
}
