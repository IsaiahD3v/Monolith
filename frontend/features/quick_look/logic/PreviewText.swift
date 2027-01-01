import Foundation

/// Whether a file is text, by what is in it and not by its name.
public enum PreviewText {
    /// The start of a file is enough for a look at it.
    public static let mostBytes = 256 * 1024

    /// Nil: it isn't text. `isCut`: the file goes on after these bytes, maybe in the middle of a letter.
    public static func read(_ data: Data, isCut: Bool) -> String? {
        if data.contains(0) { return nil }
        for dropped in 0...(isCut ? 3 : 0) {
            let part = data.dropLast(dropped)
            guard !part.isEmpty || data.isEmpty, let text = String(data: part, encoding: .utf8) else { continue }
            return text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
        }
        return nil
    }
}
