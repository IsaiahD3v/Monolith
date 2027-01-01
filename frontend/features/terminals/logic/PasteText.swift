import Foundation

/// Makes text from the clipboard safe to paste into a terminal.
///
/// A shell takes pasted text between two marks as text, and waits for Return. Text copied from a web page can contain
/// the second mark, unseen, and a command after it that would run at once. Both marks begin with a control character.
public enum PasteText {
    /// Without control characters, except for tabs and the ends of lines.
    public static func safe(_ text: String) -> String {
        guard text.unicodeScalars.contains(where: isControl) else { return text }
        var result = String.UnicodeScalarView()
        for scalar in text.unicodeScalars where !isControl(scalar) { result.append(scalar) }
        return String(result)
    }

    private static func isControl(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 9, 10, 13: false
        case 0..<32, 127..<160: true
        default: false
        }
    }
}
