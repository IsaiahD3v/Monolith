import Foundation

/// What is asked of the core: the same text, tidied.
public struct FormatText: CoreRequest {
    public static let method = "format.text"
    public var path: String
    public var language: String
    public var text: String
    public init(path: String, language: String, text: String) { self.path = path; self.language = language; self.text = text }
    /// No `text`: there is nothing to change. No `tool`: there is none for this language.
    public struct Response: Codable, Sendable, Equatable { public let text: String?; public let tool: String?; public let error: String? }
}
