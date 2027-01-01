import AppKit
import MonolithKit

/// Quiet line numbers beside the code. An ordinary view next to the scroll view, not an `NSRulerView`:
/// since macOS 14 a ruler can draw over the text it belongs to.
@MainActor
final class LineNumberView: NSView {
    /// Where every line starts. Read while drawing.
    var lines: () -> LineIndex = { LineIndex() }
    /// Where the fold ends that hides the line starting at an offset. Nil while nothing is folded.
    var hiddenEnd: ((Int) -> Int?)?
    var font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular) { didSet { digits = Digits(font); needsDisplay = true } }
    private lazy var digits = Digits(font)

    /// How much larger or smaller than its real size the code is shown.
    var scale: CGFloat = 1 { didSet { if scale != oldValue { needsDisplay = true } } }
    /// The numbers stand on the page, over the text view, and not in a column of their own.
    var isOnSheet = false { didSet { if isOnSheet != oldValue { needsDisplay = true } } }

    private let textView: NSTextView
    private let scrollView: NSScrollView
    private var currentLine = 1

    init(textView: NSTextView, scrollView: NSScrollView) {
        self.textView = textView
        self.scrollView = scrollView
        super.init(frame: .zero)
        clipsToBounds = true
        setAccessibilityElement(false) // VoiceOver reads the text itself
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { isOnSheet ? nil : super.hitTest(point) }

    /// The width for the numbers of a text with this many lines.
    func width(lineCount: Int) -> CGFloat {
        ceil(CGFloat(max(3, String(lineCount).count)) * digits.width) + 24
    }

    /// Marks the line with the cursor. Only the two numbers that change are drawn again.
    func setCurrentLine(_ line: Int) {
        guard line != currentLine else { return }
        let old = currentLine
        currentLine = line
        for line in [old, line] {
            if let place = place(ofLine: line), place.intersects(bounds) { setNeedsDisplay(place) }
        }
    }

    /// Lines were added or removed: the numbers from here on are others.
    func redraw(fromLine line: Int) {
        guard let place = place(ofLine: line) else {
            needsDisplay = true
            return
        }
        let top = max(place.minY, 0)
        if top < bounds.maxY { setNeedsDisplay(NSRect(x: 0, y: top, width: bounds.width, height: bounds.maxY - top)) }
    }

    /// The strip beside the first row of a line. Nil if there is no such line.
    private func place(ofLine line: Int) -> NSRect? {
        let lines = self.lines()
        guard line <= lines.lineCount, let row = row(at: lines.start(ofLine: line), length: lines.length) else { return nil }
        let strip = convert(row.rect.offsetBy(dx: 0, dy: textView.textContainerOrigin.y), from: textView)
        return NSRect(x: 0, y: strip.minY, width: bounds.width, height: strip.height)
    }

    /// The row of text that holds `offset`, and how far below its top the letters stand.
    private func row(at offset: Int, length: Int) -> (rect: NSRect, baseline: CGFloat)? {
        guard let layout = textView.layoutManager else { return nil }
        if offset >= length {
            // The empty last line has no letters, so its number stands where the font would put them.
            let rect = layout.extraLineFragmentRect
            guard rect.height > 0 else { return nil }
            return (rect, usualBaseline(layout))
        }
        let glyph = layout.glyphIndexForCharacter(at: offset)
        guard glyph < layout.numberOfGlyphs else { return nil }
        let rect = layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
        // In an empty line the only glyph is its end, which says nothing about where letters would stand.
        let isEmpty = textView.textStorage?.mutableString.character(at: offset) == 10
        return (rect, isEmpty ? usualBaseline(layout) : layout.location(forGlyphAt: glyph).y)
    }

    /// How far below the top of a row the letters of the code's own font stand.
    private func usualBaseline(_ layout: NSLayoutManager) -> CGFloat {
        layout.defaultBaselineOffset(for: textView.typingAttributes[.font] as? NSFont ?? font)
    }

    override func draw(_ dirtyRect: NSRect) {
        if !Theme.isSeeThrough, !isOnSheet {
            Theme.codeBackground.setFill()
            dirtyRect.fill()
        }
        // Beside the text only, not beside the find bar.
        let clip = scrollView.contentView
        let text = convert(clip.bounds, from: clip)
        let area = dirtyRect.intersection(NSRect(x: bounds.minX, y: text.minY, width: bounds.width, height: text.height))
        guard !area.isEmpty else { return }
        NSBezierPath(rect: area).addClip()

        let font = scale == 1 ? self.font : NSFont(descriptor: self.font.fontDescriptor, size: self.font.pointSize * scale) ?? self.font
        drawNumbers(beside: convert(area, to: textView), font, rightEdge: bounds.width - 10 * scale) { [self] in convert(NSPoint(x: 0, y: $0), from: textView).y }
    }

    /// The numbers beside a part of the text, at their real size and in the coordinates of the text, for a picture of it.
    func drawForPicture(_ part: NSRect, width: CGFloat) {
        drawNumbers(beside: part, font, rightEdge: width - 10) { $0 }
    }

    /// `height` says where a height in the text view is where this draws.
    private func drawNumbers(beside part: NSRect, _ font: NSFont, rightEdge: CGFloat, _ height: (CGFloat) -> CGFloat) {
        guard let layout = textView.layoutManager, let container = textView.textContainer else { return }
        let origin = textView.textContainerOrigin
        let glyphs = layout.glyphRange(forBoundingRect: NSRect(x: 0, y: part.minY - origin.y, width: textView.bounds.width, height: part.height), in: container)
        let shown = layout.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
        let lines = self.lines()
        // All numbers are drawn in one go: while scrolling this happens for every picture on the screen.
        let digits = font == self.font ? self.digits : Digits(font)
        var usual = Digits.Row(), current = Digits.Row()

        var line = lines.line(at: shown.location)
        while line <= lines.lineCount {
            let start = lines.start(ofLine: line)
            if start > shown.end { break }
            if let end = hiddenEnd?(start) {
                line = lines.line(at: end) + 1
                continue
            }
            if let row = row(at: start, length: lines.length) {
                let baseline = height(row.rect.minY + origin.y + row.baseline)
                if line == currentLine { digits.add(line, to: &current, rightEdge, baseline) } else { digits.add(line, to: &usual, rightEdge, baseline) }
            }
            line += 1
        }
        digits.draw(usual, .tertiaryLabelColor)
        digits.draw(current, .secondaryLabelColor)
    }
}

/// The ten digits of a font, all equally wide, ready to be drawn without laying out any text.
@MainActor
private struct Digits {
    struct Row {
        var glyphs: [CGGlyph] = []
        var places: [CGPoint] = []
    }

    let width: CGFloat
    private let font: CTFont
    private let glyphs: [CGGlyph]

    init(_ font: NSFont) {
        // Laid out once, because the font has digits of equal width only after that.
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: "0123456789", attributes: [.font: font]))
        var found: [CGGlyph] = []
        var used = font as CTFont
        for run in CTLineGetGlyphRuns(line) as? [CTRun] ?? [] {
            var part = [CGGlyph](repeating: 0, count: CTRunGetGlyphCount(run))
            CTRunGetGlyphs(run, CFRange(location: 0, length: 0), &part)
            found += part
            if let its = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName as String] { used = its as! CTFont }
        }
        self.font = used
        glyphs = found
        width = CTLineGetTypographicBounds(line, nil, nil, nil) / 10
    }

    /// Adds the digits of a number that ends at `right`.
    func add(_ number: Int, to row: inout Row, _ right: CGFloat, _ baseline: CGFloat) {
        guard glyphs.count == 10 else { return }
        var rest = number, x = right
        repeat {
            x -= width
            row.glyphs.append(glyphs[rest % 10])
            row.places.append(CGPoint(x: x, y: -baseline)) // the letters stand upright in a view that counts from the top
            rest /= 10
        } while rest > 0
    }

    func draw(_ row: Row, _ color: NSColor) {
        guard !row.glyphs.isEmpty, let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        color.setFill()
        context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
        CTFontDrawGlyphs(font, row.glyphs, row.places, row.glyphs.count, context)
        context.restoreGState()
    }
}
