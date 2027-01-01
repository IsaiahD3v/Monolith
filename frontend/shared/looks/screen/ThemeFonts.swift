import AppKit
import MonolithKit

/// Which font the code, the terminal and the names of files have.
extension Theme {
    @MainActor
    static func codeFont(_ settings: Settings) -> NSFont {
        let size = CGFloat(settings.textSize)
        if looks.dyslexicFont, let font = Fonts.dyslexic(size, fixedWidth: true) { return font }
        if let name = settings.fontName,
           let font = NSFontManager.shared.font(withFamily: name, traits: [], weight: 5, size: size) {
            return font
        }
        return NSFont.monospacedSystemFont(ofSize: size, weight: .regular)
    }

    /// A terminal needs letters of one width.
    @MainActor
    static func terminalFont(_ settings: Settings) -> NSFont {
        let font = codeFont(settings)
        return Fonts.isFixedWidth(font) ? font : NSFont.monospacedSystemFont(ofSize: font.pointSize, weight: .regular)
    }

    /// For the names of files and the path.
    @MainActor
    static func nameFont(_ size: CGFloat) -> NSFont {
        (looks.dyslexicFont ? Fonts.dyslexic(size, fixedWidth: false) : nil) ?? NSFont.systemFont(ofSize: size)
    }
}
