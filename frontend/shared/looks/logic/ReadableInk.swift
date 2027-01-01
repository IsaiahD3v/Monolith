import Foundation

/// Which ink can be read on a colour, by the measure of the web's accessibility guidelines (WCAG).
extension Looks {
    /// The warm black on a bright button.
    public static let darkInk = 0x241C12

    /// True for bright colours like the orange, on which white is hard to read. The parts go from 0 to 1, in sRGB.
    public static func needsDarkInk(red: Double, green: Double, blue: Double) -> Bool {
        let ground = luminance(red, green, blue)
        let ink = luminance(part(darkInk, 16), part(darkInk, 8), part(darkInk, 0))
        return contrast(ground, ink) >= contrast(1, ground)
    }

    /// From 1, the same, to 21, black on white. Small text needs 4.5.
    static func contrast(_ one: Double, _ other: Double) -> Double { (max(one, other) + 0.05) / (min(one, other) + 0.05) }

    /// How bright a colour looks, from 0 to 1.
    static func luminance(_ red: Double, _ green: Double, _ blue: Double) -> Double {
        func linear(_ part: Double) -> Double { part <= 0.04045 ? max(part, 0) / 12.92 : pow((part + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    static func part(_ rgb: Int, _ shift: Int) -> Double { Double((rgb >> shift) & 0xFF) / 255 }
}
