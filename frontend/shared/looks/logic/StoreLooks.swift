import Foundation

/// Keeping the looks between two starts. What an older or newer Monolith didn't write keeps its normal value.
extension Looks {
    enum CodingKeys: String, CodingKey {
        case lightMode, hasPage, wrapsLines, dyslexicFont, reducedMotion, reducedTransparency, coloredIcons, hidesAgent, advanced, lineSpacing, light, dark
    }

    public init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, _ normal: T) -> T { (try? box.decodeIfPresent(T.self, forKey: key)) ?? normal }
        lightMode = read(.lightMode, nil as Bool?)
        hasPage = read(.hasPage, true)
        wrapsLines = read(.wrapsLines, true)
        dyslexicFont = read(.dyslexicFont, false)
        reducedMotion = read(.reducedMotion, false)
        reducedTransparency = read(.reducedTransparency, false)
        coloredIcons = read(.coloredIcons, true)
        hidesAgent = read(.hidesAgent, false)
        advanced = read(.advanced, false)
        lineSpacing = Self.fitting(read(.lineSpacing, Self.normalLineSpacing))
        light = read(.light, [:]).filter { Self.numbers ~= $0.value }
        dark = read(.dark, [:]).filter { Self.numbers ~= $0.value }
    }
}
