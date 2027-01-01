import Foundation

/// What is asked of the core: names that may be meant.
public struct CompleteNames: CoreRequest {
    public static let method = "complete.names"
    public var path: String
    public var language: String
    public var prefix: String
    public var before: String
    public var after: String
    public init(path: String, language: String, prefix: String, before: String, after: String) {
        self.path = path; self.language = language; self.prefix = prefix; self.before = before; self.after = after
    }
    public struct Name: Codable, Sendable, Equatable {
        public let name: String
        public let kind: String
        public init(name: String, kind: String) { self.name = name; self.kind = kind }
    }
    /// `complete`: these are all of them, so a longer prefix needs no new question.
    public struct Response: Codable, Sendable, Equatable { public let names: [Name]; public let complete: Bool }
}
