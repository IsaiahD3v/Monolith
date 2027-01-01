import AppKit
import MonolithKit

/// The font, colours and spacing of the whole text.
extension CodePane {
    /// The pane was put on screen.
    func shown() {
        wake()
        languageChanged()
    }

    /// Nobody has looked at it for a while. Its text, undo and cursor stay; where each letter stands takes many times
    /// more memory than the text, and is worked out again for what is on screen as soon as it is shown.
    func rest() {
        guard !isResting, superview == nil, let layout = textView.layoutManager, storage.length > 0 else { return }
        isResting = true
        let all = NSRange(location: 0, length: storage.length)
        layout.backgroundLayoutEnabled = false
        layout.setTemporaryAttributes([:], forCharacterRange: all)
        layout.invalidateGlyphs(forCharacterRange: all, changeInLength: 0, actualCharacterRange: nil)
        layout.invalidateLayout(forCharacterRange: all, actualCharacterRange: nil)
        FreeMemory.dropPictures(of: self)
        FreeMemory.soon()
    }

    private func wake() {
        guard isResting, let layout = textView.layoutManager else { return }
        isResting = false
        layout.backgroundLayoutEnabled = true
        superview?.layoutSubtreeIfNeeded()
        if let left, let top = top(of: left.first) { scroll(to: top + left.below) }
    }

    /// Another document is on show now.
    func hidden() {
        let first = visibleRange.location
        left = (first, textView.visibleRect.minY - (top(of: first) ?? 0))
        highlighter.stop()
        underline(nil)
        showBlock(nil)
        endPinch()
        dropCursors()
    }

    func coreRestarted() { highlighter.restart() }

    /// The document may be in another language now, after it was renamed.
    func languageChanged() {
        if style?.isProse != Language.isProse(document.language) { keepingPlace { applyStyle() } }
        if superview != nil { highlighter.start(language: document.language) }
    }

    /// A setting changed. Only what the text looks like matters here.
    func settingsChanged() {
        if CGFloat(settings.shownZoom) != zoom, pinch == nil { applyZoom() }
        defer { if settings.showsBoxes != hadBoxes || shaper.boxWidth > 0 { boxesChanged() } }
        guard style?.font != Theme.codeFont(settings) || style?.tabWidth != settings.tabWidth || style?.looks != Theme.looks else { return }
        let isNewLook = style?.looks != Theme.looks
        applyBackground()
        textView.insertionPointColor = Theme.text
        unit = Language.indentUnit(text, language: document.language, width: settings.tabWidth)
        keepingPlace {
            applyStyle()
            applyShape()
        }
        numbers.needsDisplay = true
        if isNewLook, superview != nil { highlighter.restart() } // the colours of the code are set token by token
    }

    /// See-through, or with a page in the middle, `PageView` is behind all of this. The page itself is a `Sheet`.
    func applyBackground() {
        let fills = !Theme.isSeeThrough && !Theme.looks.hasPage
        scrollView.drawsBackground = fills
        textView.drawsBackground = fills
        textView.needsDisplay = true
        scrollView.backgroundColor = Theme.codeBackground
        textView.backgroundColor = Theme.codeBackground
        numbers.needsDisplay = true
        sheetView.applyLooks()
    }

    func applyStyle() {
        let font = Theme.codeFont(settings)
        let isProse = Language.isProse(document.language)
        style = (font, settings.tabWidth, isProse, Theme.looks)
        let paragraph = NSMutableParagraphStyle()
        paragraph.tabStops = []
        let space = (" " as NSString).size(withAttributes: [.font: font]).width
        paragraph.defaultTabInterval = space * CGFloat(settings.tabWidth)
        paragraph.headIndent = isProse ? 0 : space * 8 // the second row of a long line of code doesn't look like a line of its own
        paragraph.lineSpacing = (font.pointSize * CGFloat(Theme.looks.lineSpacing)).rounded()
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: Theme.text, .paragraphStyle: paragraph]
        textView.defaultParagraphStyle = paragraph
        textView.typingAttributes = attributes
        storage.setAttributes(attributes, range: NSRange(location: 0, length: storage.length))
        numbers.font = NSFont.monospacedDigitSystemFont(ofSize: max(9, font.pointSize - 2), weight: .regular)
    }
}
