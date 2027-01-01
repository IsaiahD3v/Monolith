import Foundation

/// What the editor asks the core: which word has which colour.
public struct SyntaxTokens: CoreRequest {
    public static let method = "syntax.tokens"
    public var language: String
    public var text: String
    public var tag: Int?
    public init(language: String, text: String, tag: Int? = nil) { self.language = language; self.text = text; self.tag = tag }
    public struct Response: Codable, Sendable, Equatable {
        public let tag: Int?
        /// start, length, kind, start, length, kind, ... in UTF-16 units
        public let tokens: [Int]
        public init(tag: Int?, tokens: [Int]) { self.tag = tag; self.tokens = tokens }
    }
}
