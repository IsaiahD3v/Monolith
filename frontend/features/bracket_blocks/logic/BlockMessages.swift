import Foundation

/// What is asked of the core: how far the block of a bracket goes. Strings and comments don't count.
public struct CodeBlock: CoreRequest {
    public static let method = "code.block"
    public var language: String
    public var text: String
    public var offset: Int
    public init(language: String, text: String, offset: Int) { self.language = language; self.text = text; self.offset = offset }
    /// From the opening bracket to after the closing one. Neither, if the bracket has no partner.
    public struct Response: Codable, Sendable, Equatable {
        public let start: Int?
        public let end: Int?
        public var range: NSRange? { start.flatMap { start in end.map { NSRange(location: start, length: $0 - start) } } }
    }

    public static func isBracket(_ unit: unichar) -> Bool { [40, 41, 91, 93, 123, 125].contains(unit) }
}
