import Foundation

/// What a search asks the core: every place a text is in.
public struct SearchText: CoreRequest {
    public static let method = "search.text"
    public static let timeout: TimeInterval = 60
    public var query: String
    public var caseSensitive: Bool
    public var regex: Bool
    public var limit: Int
    public init(query: String, caseSensitive: Bool = false, regex: Bool = false, limit: Int = 500) {
        self.query = query; self.caseSensitive = caseSensitive; self.regex = regex; self.limit = limit
    }
    enum CodingKeys: String, CodingKey { case query, caseSensitive = "case_sensitive", regex, limit }
    public struct Match: Codable, Sendable, Equatable {
        public let path: String
        public let rel: String
        public let line: Int
        public let column: Int
        public let length: Int
        public let preview: String
    }
    public struct Response: Codable, Sendable, Equatable { public let matches: [Match]; public let truncated: Bool }
}
