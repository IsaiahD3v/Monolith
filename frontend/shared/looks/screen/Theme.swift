import AppKit
import MonolithKit

/// Every colour and font of the app that isn't the system's own. All follow light and dark mode, and the
/// user's choices in `looks`. After those changed, ask for a colour again: one in use doesn't change by itself.
enum Theme {
    /// Set by `AppModel`, before anybody else hears of a change.
    nonisolated(unsafe) static var looks = Looks() {
        didSet { if looks != oldValue { syntaxColors = makeSyntaxColors() } }
    }

    /// The system's blue, only for the selected or main action.
    static var accent: NSColor {
        looks.color(.accent, dark: false) == nil && looks.color(.accent, dark: true) == nil
            ? .systemBlue : color(.accent, light: 0x007AFF, dark: 0x0A84FF)
    }

    /// Text on the accent: white on the system's blue, as everywhere in macOS. On a colour of the user's, what is easier to read.
    static var onAccent: NSColor {
        if looks.color(.accent, dark: false) == nil, looks.color(.accent, dark: true) == nil { return .white }
        let accent = accent, ink = color(light: Looks.darkInk, dark: Looks.darkInk).usingColorSpace(.sRGB) ?? .black
        return NSColor(name: nil) { appearance in
            var isBright = true
            appearance.performAsCurrentDrawingAppearance {
                guard let ground = accent.usingColorSpace(.sRGB) else { return }
                isBright = Looks.needsDarkInk(red: ground.redComponent, green: ground.greenComponent, blue: ground.blueComponent)
            }
            return isBright ? ink : .white
        }
    }

    /// Titles and notes in the panes. Grey, yet easy to read on them, which the system's greys aren't.
    static let quiet = color(light: 0x5F5A53, dark: 0xB3AEA6)

    /// Side panes, terminal and toolbar: a warm grey.
    static var paneBackground: NSColor { color(.panes, light: 0xEAE6DD, dark: 0x272421) }

    /// The page: the code. Cream in light mode, never white.
    static var codeBackground: NSColor { color(.page, light: 0xFAF6ED, dark: 0x131211) }

    /// What is behind the window shines through the page, blurred by macOS. Not when the user or macOS says no.
    @MainActor
    static var isSeeThrough: Bool {
        !looks.reducedTransparency && (ignoresSystem || !NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency)
    }

    /// Only for the app's test of itself: GitHub's Macs reduce motion and transparency.
    @MainActor static var ignoresSystem = false

    static var text: NSColor { color(.text, light: 0x3B3733, dark: 0xE6E3DD) }
    /// The ground of a block between two brackets.
    static let turquoise = vivid(light: 0x14B8A6, dark: 0x40E0D0)
    static let separator = NSColor.separatorColor

    /// The colour a part has now, for the colour wells.
    static func color(_ part: Looks.Part) -> NSColor {
        switch part {
        case .text: text
        case .page: codeBackground
        case .panes: paneBackground
        case .accent: accent
        case .keyword: syntax(.keyword)
        case .string: syntax(.string)
        case .number: syntax(.number)
        case .comment: syntax(.comment)
        case .type: syntax(.type)
        case .function: syntax(.function)
        }
    }

    nonisolated(unsafe) static var syntaxColors = makeSyntaxColors()

    static func color(_ part: Looks.Part, light: Int, dark: Int) -> NSColor {
        color(light: looks.color(part, dark: false) ?? light, dark: looks.color(part, dark: true) ?? dark)
    }

    static func color(light: Int, dark: Int) -> NSColor {
        NSColor(name: nil) { appearance in
            let rgb = isDark(appearance) ? dark : light
            let red = CGFloat((rgb >> 16) & 0xFF) / 255, green = CGFloat((rgb >> 8) & 0xFF) / 255, blue = CGFloat(rgb & 0xFF) / 255
            return rgb & Looks.wide == 0 ? NSColor(srgbRed: red, green: green, blue: blue, alpha: 1)
                : NSColor(displayP3Red: red, green: green, blue: blue, alpha: 1)
        }
    }

    /// A strong colour, a little stronger on a screen with P3. Any other screen shows the nearest it has.
    static func vivid(_ part: Looks.Part? = nil, light: Int, dark: Int) -> NSColor {
        let light = light | Looks.wide, dark = dark | Looks.wide
        return part.map { color($0, light: light, dark: dark) } ?? color(light: light, dark: dark)
    }

    static func isDark(_ appearance: NSAppearance) -> Bool {
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    }
}
