// The font and colours of a terminal.

import AppKit
import MonolithKit

struct TerminalColors: Equatable {
    let text: NSColor
    let background: NSColor
    let selection: NSColor
    /// The 16 ANSI colours as 0xRRGGBB.
    let palette: [Int]

    private static let dark = [
        0x3b3b3d, 0xff6b60, 0x6bcf7f, 0xe5c04b, 0x6cb2ff, 0xd58cf0, 0x5fcfd6, 0xd0d0d2,
        0x7c7c80, 0xff8a80, 0x8ae09a, 0xf5d76e, 0x92c7ff, 0xe3aef7, 0x8be3e8, 0xf5f5f7,
    ]
    private static let light = [
        0x1d1d1f, 0xc4281c, 0x1c7f35, 0x8f6400, 0x0b5fc4, 0x9038ad, 0x0a7480, 0x6e6e73,
        0x55555a, 0xd93a2d, 0x24913f, 0xa67500, 0x1a74e0, 0xa64cc4, 0x12868f, 0x8e8e93,
    ]

    /// SwiftTerm wants fixed colours, so the system's are worked out for one appearance.
    @MainActor
    init(background: NSColor, appearance: NSAppearance) {
        func fixed(_ color: NSColor) -> NSColor {
            var result = color
            appearance.performAsCurrentDrawingAppearance {
                result = color.usingColorSpace(.sRGB) ?? color
            }
            return result
        }
        let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        self.background = fixed(background).withAlphaComponent(1)
        text = fixed(Theme.text)
        selection = fixed(.selectedTextBackgroundColor).withAlphaComponent(1)
        palette = isDark ? Self.dark : Self.light
    }
}

struct TerminalStyle: Equatable {
    let font: NSFont
    let colors: TerminalColors
}
