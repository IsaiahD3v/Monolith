import Foundation

/// Finding places in a text from what the user points at or types.
public enum TextPlaces {
    /// `12`, `12:5` or `12,5` as a line and a column. Nil if it isn't that.
    public static func lineAndColumn(_ typed: String) -> (line: Int, column: Int?)? {
        let parts = typed.split(whereSeparator: { $0 == ":" || $0 == "," }).map { $0.trimmingCharacters(in: .whitespaces) }
        guard (1...2).contains(parts.count), let line = Int(parts[0]), line > 0 else { return nil }
        if parts.count == 1 { return (line, nil) }
        guard let column = Int(parts[1]), column > 0 else { return nil }
        return (line, column)
    }

    /// The name that `offset` is in or right after, such as a function or variable. Numbers aren't names.
    public static func name(at offset: Int, in text: NSString) -> NSRange? {
        var start = offset, end = offset
        while isPartOfName(text, start - 1), offset - start < 200 { start -= 1 }
        while isPartOfName(text, end), end - offset < 200 { end += 1 }
        guard end > start, !(48...57).contains(text.character(at: start)) else { return nil }
        return NSRange(location: start, length: end - start)
    }

    static func isPartOfName(_ text: NSString, _ i: Int) -> Bool {
        guard i >= 0, i < text.length else { return false }
        let unit = text.character(at: i)
        if unit < 128 { return unit == 95 || (48...57).contains(unit) || (65...90).contains(unit) || (97...122).contains(unit) }
        guard let scalar = Unicode.Scalar(unit) else { return false }
        return CharacterSet.alphanumerics.contains(scalar)
    }

    /// `\r\n` and `\r` from the clipboard become `\n`, the only line ending inside the editor.
    public static func plainLineEndings(_ text: String) -> String {
        guard text.utf8.contains(13) else { return text }
        return text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
    }
}
