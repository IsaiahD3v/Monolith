// Cuts a command the user typed into words, as a shell would.

import Foundation

public enum CommandLineError: Error, Equatable, LocalizedError {
    case empty
    case openQuote

    public var errorDescription: String? {
        switch self {
        case .empty: return "Type a command first."
        case .openQuote: return "A quote is missing its end."
        }
    }
}

/// Splits a typed command into words like a shell does: quotes and backslashes, and nothing else.
/// Variables, `~`, pipes and wildcards stay ordinary text, because no shell runs the command.
public enum CommandLineWords {
    public static func split(_ text: String) throws -> [String] {
        var words: [String] = []
        var word = ""
        var inWord = false
        var quote: Character?
        var characters = text.makeIterator()

        while let character = characters.next() {
            if let open = quote {
                if character == open {
                    quote = nil
                } else if character == "\\", open == "\"" {
                    guard let next = characters.next() else { throw CommandLineError.openQuote }
                    if next != "\"" && next != "\\" { word.append("\\") }
                    word.append(next)
                } else {
                    word.append(character)
                }
            } else if character == "\"" || character == "'" {
                quote = character
                inWord = true
            } else if character == "\\" {
                word.append(characters.next() ?? "\\")
                inWord = true
            } else if character.isWhitespace {
                if inWord { words.append(word) }
                word = ""
                inWord = false
            } else {
                word.append(character)
                inWord = true
            }
        }
        if quote != nil { throw CommandLineError.openQuote }
        if inWord { words.append(word) }
        guard let program = words.first, !program.isEmpty else { throw CommandLineError.empty }
        return words
    }
}
