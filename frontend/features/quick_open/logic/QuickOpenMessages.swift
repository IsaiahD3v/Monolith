import Foundation

/// What Open Quickly asks the core: files by a part of their name.
public struct SearchFiles: CoreRequest {
    public static let method = "search.files"
    public var query: String
    public var limit: Int
    public init(query: String, limit: Int = 50) { self.query = query; self.limit = limit }
    public struct Item: Codable, Sendable, Equatable {
        public let path: String
        public let rel: String
        public let score: Double
        public let positions: [Int]
    }
    public struct Response: Codable, Sendable, Equatable { public let items: [Item]; public let truncated: Bool }
}
