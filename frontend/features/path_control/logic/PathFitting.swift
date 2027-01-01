// How large the path is written in the toolbar, and what is cut from it when there is no room.

import Foundation

public struct PathFit: Equatable, Sendable {
    public let text: String
    public let fontSize: Double
    public init(text: String, fontSize: Double) { self.text = text; self.fontSize = fontSize }
}

/// The path in the top bar: the longer it is, the smaller its font. At the smallest size it is cut
/// with "…" at the end.
public enum PathFitting {
    public static let largest = 13.0
    public static let smallest = 9.0
    static let step = 0.5

    /// `measure` gives the width of a text at a font size. A longer text must never measure narrower.
    public static func fit(_ text: String, width: Double, measure: (String, Double) -> Double) -> PathFit {
        var size = largest
        while size >= smallest {
            if measure(text, size) <= width { return PathFit(text: text, fontSize: size) }
            size -= step
        }
        // Find the longest beginning that fits together with the "…".
        let characters = Array(text)
        var fits = 0
        var tooLong = characters.count
        while tooLong - fits > 1 {
            let middle = (fits + tooLong) / 2
            if measure(String(characters[..<middle]) + "…", smallest) <= width { fits = middle } else { tooLong = middle }
        }
        return PathFit(text: String(characters[..<fits]) + "…", fontSize: smallest)
    }

    /// How wide the path may be when the rest of the toolbar needs `leading` and `trailing`.
    public static func room(window: Double, leading: Double, trailing: Double) -> Double {
        min(720, max(60, window - leading - trailing))
    }
}
