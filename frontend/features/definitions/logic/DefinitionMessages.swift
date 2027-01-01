import Foundation

/// What is asked of the core: where a name is defined.
public struct SymbolFind: CoreRequest {
    public static let method = "symbol.find"
    public var name: String
    public var path: String?
    public var limit: Int
    public init(name: String, path: String? = nil, limit: Int = 50) { self.name = name; self.path = path; self.limit = limit }
    public struct Symbol: Codable, Sendable, Equatable {
        public let name: String
        public let kind: String
        public let path: String
        public let rel: String
        public let line: Int
        public let column: Int
    }
    public struct Response: Codable, Sendable, Equatable { public let symbols: [Symbol]; public let indexed: Bool }
}
