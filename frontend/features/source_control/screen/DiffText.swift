import AppKit
import MonolithKit
import SwiftUI

/// The lines of a difference as one text. Only what can be seen is laid out and drawn: with a view for each line, a
/// long difference took as much memory as all the rest of the app.
struct DiffText: NSViewRepresentable {
    let rows: [DiffRow]
    let isCut: Bool
    /// Another file starts at its top.
    let file: String

    func makeNSView(context: Context) -> NSScrollView {
        let text = DiffTextView.make(), scroll = NSScrollView()
        scroll.documentView = text
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        scroll.drawsBackground = true
        scroll.backgroundColor = Theme.codeBackground
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        scroll.backgroundColor = Theme.codeBackground
        (scroll.documentView as? DiffTextView)?.show(rows, isCut: isCut, file: file)
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSScrollView, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions(by: CGSize(width: 300, height: 200))
    }
}

/// Draws the colour, the number and the sign of each line behind the text, so that copying gives the code alone.
final class DiffTextView: NSTextView {
    private var rows: [DiffRow] = []
    /// Where each row starts in the text, and the end of the last one.
    private var starts: [Int] = [0]
    private var file = ""
    private var isCut = false
    private var ink: NSColor?

    /// Room for the number and the sign.
    private static let margin: CGFloat = 52
    private static let codeFont = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
    private static let smallFont = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
    private static let numberFont = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .regular)

    static func make() -> DiffTextView {
        let storage = NSTextStorage(), layout = NSLayoutManager()
        layout.allowsNonContiguousLayout = true
        let container = NSTextContainer(size: NSSize(width: 300, height: CGFloat.greatestFiniteMagnitude))
        container.widthTracksTextView = true
        container.lineFragmentPadding = 0
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        let view = DiffTextView(frame: NSRect(x: 0, y: 0, width: 300, height: 200), textContainer: container)
        view.isEditable = false
        view.isRichText = false
        view.drawsBackground = false
        view.isVerticallyResizable = true
        view.isHorizontallyResizable = false
        view.autoresizingMask = .width
        view.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
        view.textContainerInset = NSSize(width: 0, height: 4)
        view.setAccessibilityLabel("What changed")
        return view
    }

    func show(_ rows: [DiffRow], isCut: Bool, file: String) {
        let isOther = file != self.file
        guard isOther || rows != self.rows || isCut != self.isCut || ink != Theme.text else { return }
        (self.rows, self.isCut, self.file, ink) = (rows, isCut, file, Theme.text)
        let all = NSMutableAttributedString()
        starts = [0]
        for row in rows {
            all.append(line(row))
            starts.append(all.length)
        }
        if isCut { all.append(NSAttributedString(string: "The rest is too long to show here", attributes: Self.note)) }
        textStorage?.setAttributedString(all)
        needsDisplay = true
        if isOther { scroll(.zero) }
    }

    // MARK: The text

    private static func paragraph(height: CGFloat, left: CGFloat, alignment: NSTextAlignment = .natural) -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        (style.minimumLineHeight, style.headIndent, style.firstLineHeadIndent, style.tailIndent, style.alignment) = (height, left, left, -8, alignment)
        style.lineBreakMode = .byWordWrapping
        return style
    }

    private static let code = paragraph(height: 19, left: margin), gap = paragraph(height: 28, left: margin)
    private static var note: [NSAttributedString.Key: Any] {
        [.font: NSFont.systemFont(ofSize: 12), .foregroundColor: Theme.quiet, .paragraphStyle: paragraph(height: 32, left: 8, alignment: .center)]
    }

    private func line(_ row: DiffRow) -> NSAttributedString {
        switch row.kind {
        case .note: return NSAttributedString(string: row.text + "\n", attributes: Self.note)
        case .gap:
            return NSAttributedString(string: (row.text.isEmpty ? "⋯" : "⋯  " + plain(row.text)) + "\n",
                                      attributes: [.font: Self.smallFont, .foregroundColor: Theme.quiet, .paragraphStyle: Self.gap, .baselineOffset: 7])
        case .same, .added, .removed:
            let look: [NSAttributedString.Key: Any] = [.font: Self.codeFont, .foregroundColor: Theme.text, .paragraphStyle: Self.code, .baselineOffset: 2]
            // Nobody reads the end of a line with thousands of letters.
            let text = row.text.prefix(2000), out = NSMutableAttributedString()
            if let strong = row.strong, !strong.isEmpty, strong.upperBound <= text.count, let tint = Self.tint(row.kind) {
                let start = text.index(text.startIndex, offsetBy: strong.lowerBound), end = text.index(text.startIndex, offsetBy: strong.upperBound)
                out.append(NSAttributedString(string: plain(text[..<start]), attributes: look))
                out.append(NSAttributedString(string: plain(text[start..<end]), attributes: look.merging([.backgroundColor: tint.withAlphaComponent(0.35)]) { $1 }))
                out.append(NSAttributedString(string: plain(text[end...]) + "\n", attributes: look))
            } else {
                out.append(NSAttributedString(string: plain(text) + "\n", attributes: look))
            }
            return out
        }
    }

    private func plain(_ part: some StringProtocol) -> String { HiddenCharacters.shown(String(part).replacingOccurrences(of: "\t", with: "    ")) }

    private static func tint(_ kind: DiffRow.Kind) -> NSColor? { kind == .added ? .systemGreen : kind == .removed ? .systemRed : nil }

    // MARK: Behind the text

    override func drawBackground(in rect: NSRect) {
        super.drawBackground(in: rect)
        guard let layoutManager, let textContainer, !rows.isEmpty else { return }
        let origin = textContainerOrigin
        let glyphs = layoutManager.glyphRange(forBoundingRect: rect.offsetBy(dx: -origin.x, dy: -origin.y), in: textContainer)
        let letters = layoutManager.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
        var index = row(at: letters.location)
        while index < rows.count, starts[index] < max(NSMaxRange(letters), 1) {
            let first = layoutManager.lineFragmentRect(forGlyphAt: layoutManager.glyphIndexForCharacter(at: starts[index]), effectiveRange: nil)
            let last = layoutManager.lineFragmentRect(forGlyphAt: layoutManager.glyphIndexForCharacter(at: starts[index + 1] - 1), effectiveRange: nil)
            draw(rows[index], in: NSRect(x: 0, y: first.minY + origin.y, width: bounds.width, height: last.maxY - first.minY), line: first.height)
            index += 1
        }
    }

    /// The row that has this letter.
    private func row(at letter: Int) -> Int {
        var low = 0, high = rows.count
        while high - low > 1 {
            let middle = (low + high) / 2
            if starts[middle] <= letter { low = middle } else { high = middle }
        }
        return low
    }

    private func draw(_ row: DiffRow, in box: NSRect, line: CGFloat) {
        if row.kind == .gap {
            NSColor.systemBlue.withAlphaComponent(0.08).setFill()
            box.insetBy(dx: 0, dy: 3).fill(using: .sourceOver)
        }
        guard row.kind == .same || row.kind == .added || row.kind == .removed else { return }
        let tint = Self.tint(row.kind)
        if let tint {
            tint.withAlphaComponent(0.14).setFill()
            box.fill(using: .sourceOver)
            write(row.kind == .added ? "+" : "−", Self.codeFont, tint, right: 48, box.minY, line)
        }
        if let number = row.new ?? row.old { write(String(number), Self.numberFont, Theme.quiet, right: 36, box.minY, line) }
    }

    private func write(_ text: String, _ font: NSFont, _ color: NSColor, right: CGFloat, _ top: CGFloat, _ line: CGFloat) {
        let text = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color]), size = text.size()
        text.draw(at: NSPoint(x: right - size.width, y: top + (line - size.height) / 2))
    }

    // MARK: For VoiceOver, which can't see the colour

    override func accessibilityAttributedString(for range: NSRange) -> NSAttributedString? {
        guard let said = super.accessibilityAttributedString(for: range), range.length > 0, !rows.isEmpty else { return nil }
        let index = row(at: range.location)
        guard starts[index] == range.location, Self.tint(rows[index].kind) != nil else { return said }
        let out = NSMutableAttributedString(string: rows[index].kind == .added ? "Added: " : "Removed: ")
        out.append(said)
        return out
    }
}
