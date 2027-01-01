import Foundation

/// The kinds of words that have a colour of their own.
public enum TokenKind: Int, Sendable, CaseIterable {
    case keyword = 1, string, number, comment, type, function, `operator`, constant, attribute, variable
    case punctuation, added, removed
}
