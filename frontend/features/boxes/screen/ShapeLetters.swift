import AppKit
import MonolithKit

/// Decides what the letters of a text become on screen: nothing where code is folded, a box where a character is
/// hidden or unreadable. The layout manager has it only while there is one of the two; the text itself never changes.
final class LetterShaper: NSObject, NSLayoutManagerDelegate {
    var folding: Folding?
    /// How wide a box is. 0: no boxes.
    var boxWidth: CGFloat = 0

    func layoutManager(_ layoutManager: NSLayoutManager, shouldGenerateGlyphs glyphs: UnsafePointer<CGGlyph>,
                       properties props: UnsafePointer<NSLayoutManager.GlyphProperty>, characterIndexes charIndexes: UnsafePointer<Int>,
                       font aFont: NSFont, forGlyphRange glyphRange: NSRange) -> Int {
        let count = glyphRange.length
        guard count > 0, let text = layoutManager.textStorage?.mutableString else { return 0 }
        var properties: [NSLayoutManager.GlyphProperty]?
        if boxWidth > 0 {
            for i in 0..<count where charIndexes[i] < text.length {
                guard let box = HiddenCharacters.box(at: charIndexes[i], in: text) else { continue }
                if properties == nil { properties = Array(UnsafeBufferPointer(start: props, count: count)) }
                let isFirst = charIndexes[i] == box.range.location && (i == 0 || charIndexes[i - 1] != charIndexes[i])
                properties?[i] = isFirst ? .controlCharacter : .null
            }
        }
        if let folding, folding.touches(charIndexes[0], charIndexes[count - 1]) {
            if properties == nil { properties = Array(UnsafeBufferPointer(start: props, count: count)) }
            folding.hide(&properties!, charIndexes, text)
        }
        guard let properties else { return 0 }
        layoutManager.setGlyphs(glyphs, properties: properties, characterIndexes: charIndexes, font: aFont, forGlyphRange: glyphRange)
        return count
    }

    func layoutManager(_ layoutManager: NSLayoutManager, shouldUse action: NSLayoutManager.ControlCharacterAction,
                       forControlCharacterAt charIndex: Int) -> NSLayoutManager.ControlCharacterAction {
        isBox(charIndex, layoutManager) ? .whitespace : action
    }

    func layoutManager(_ layoutManager: NSLayoutManager, boundingBoxForControlGlyphAt glyphIndex: Int, for textContainer: NSTextContainer,
                       proposedLineFragment proposedRect: NSRect, glyphPosition: NSPoint, characterIndex charIndex: Int) -> NSRect {
        NSRect(x: glyphPosition.x, y: glyphPosition.y, width: isBox(charIndex, layoutManager) ? boxWidth : 0, height: proposedRect.height)
    }

    func layoutManager(_ layoutManager: NSLayoutManager, shouldSetLineFragmentRect lineFragmentRect: UnsafeMutablePointer<NSRect>,
                       lineFragmentUsedRect: UnsafeMutablePointer<NSRect>, baselineOffset: UnsafeMutablePointer<CGFloat>,
                       in textContainer: NSTextContainer, forGlyphRange glyphRange: NSRange) -> Bool {
        guard let folding, folding.folds.fold(around: layoutManager.characterIndexForGlyph(at: glyphRange.location)) != nil else { return false }
        lineFragmentRect.pointee.size.height = 0.001
        lineFragmentUsedRect.pointee.size.height = 0.001
        baselineOffset.pointee = 0
        return true
    }

    private func isBox(_ place: Int, _ layout: NSLayoutManager) -> Bool {
        guard boxWidth > 0, let text = layout.textStorage?.mutableString, place < text.length else { return false }
        return HiddenCharacters.box(at: place, in: text) != nil
    }
}
