import Foundation

/// How Monolith looks: the simple switches, and what the user changed under Advanced.
public struct Looks: Codable, Equatable, Sendable {
    /// What can have a colour of the user's own.
    public enum Part: String, Codable, CaseIterable, Sendable {
        case text, page, panes, accent
        case keyword, string, number, comment, type, function

        public var title: String {
            switch self {
            case .text: "Text"
            case .page: "Page"
            case .panes: "Side panes"
            case .accent: "Accent"
            case .keyword: "Keywords"
            case .string: "Strings"
            case .number: "Numbers"
            case .comment: "Comments"
            case .type: "Types"
            case .function: "Functions"
            }
        }

        /// The colours of the code, below those of the window.
        public static let code: [Part] = [.keyword, .string, .number, .comment, .type, .function]
        public static let window: [Part] = [.text, .page, .panes, .accent]
    }

    /// `nil` until the user has decided: then as macOS is.
    public var lightMode: Bool?

    /// The code stands on a page in the middle, as in Pages. Otherwise it fills the window.
    public var hasPage = true

    /// Long lines go on in the next row. Otherwise they run on to the right.
    public var wrapsLines = true

    public var dyslexicFont = false
    public var reducedMotion = false
    public var reducedTransparency = false

    /// Blue folders and light blue code in the file tree. Otherwise every icon is grey.
    public var coloredIcons = true

    /// Claude Code, with its button and its menus, is out of sight. What runs in it goes on.
    public var hidesAgent = false

    /// Shows the free controls. Turning it off hides them, and keeps what was chosen.
    public var advanced = false

    /// Between lines, as a part of the text size.
    public var lineSpacing = Looks.normalLineSpacing { didSet { lineSpacing = Looks.fitting(lineSpacing) } }

    /// 0xRRGGBB, or with `wide` the same in Display P3. Light and dark each have their own, because a colour that suits one rarely suits the other.
    var light: [String: Int] = [:]

    var dark: [String: Int] = [:]
    /// Marks a colour as Display P3, which has stronger ones than sRGB. Every MacBook since 2016 shows them.
    public static let wide = 0x1000000
    static let numbers = 0...(wide | 0xFFFFFF)
    public static let normalLineSpacing = 0.25
    public static let lineSpacings = 0.0...1.0
    public init() {}
    public func color(_ part: Part, dark isDark: Bool) -> Int? { (isDark ? dark : light)[part.rawValue] }

    /// `nil` brings back Monolith's own colour.
    public mutating func setColor(_ rgb: Int?, _ part: Part, dark isDark: Bool) {
        let rgb = rgb.map { min(max($0, 0), Self.numbers.upperBound) }
        if isDark { dark[part.rawValue] = rgb } else { light[part.rawValue] = rgb }
    }

    /// The room the page may take, in a pane of this width. Larger letters need a larger page, or it would hold
    /// fewer of them and look small. So it grows with the text, also past the edge of the pane, as in a pinch.
    public static func pageRoom(in pane: Double, textSize: Double) -> Double {
        pane * max(1, textSize / Settings.normalTextSize)
    }

    public var hasOwnChoices: Bool { !light.isEmpty || !dark.isEmpty || lineSpacing != Self.normalLineSpacing }

    /// Undoes what is under Advanced. The switches stay as they are.
    public mutating func resetChoices() {
        light = [:]
        dark = [:]
        lineSpacing = Self.normalLineSpacing
    }

    static func fitting(_ spacing: Double) -> Double {
        spacing.isFinite ? min(max(spacing, lineSpacings.lowerBound), lineSpacings.upperBound) : normalLineSpacing
    }
}
