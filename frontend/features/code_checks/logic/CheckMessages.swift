// What is asked of the core: the mistakes in a text.

import Foundation

/// A mistake in the code. Lines and columns start at 1; columns and lengths are UTF-16 units.
public struct CodeProblem: Codable, Sendable, Equatable {
    public enum Severity: String, Codable, Sendable { case error, warning }
    public let line: Int
    public let column: Int
    public let length: Int
    public let severity: Severity
    public let message: String
    public init(line: Int, column: Int, length: Int, severity: Severity, message: String) {
        self.line = line; self.column = column; self.length = length; self.severity = severity; self.message = message
    }
}

/// Brackets and strings only. Quick enough to ask after a pause in typing.
public struct CheckBrackets: CoreRequest {
    public static let method = "check.brackets"
    public var path: String
    public var language: String
    public var text: String
    public init(path: String, language: String, text: String) { self.path = path; self.language = language; self.text = text }
    public struct Response: Codable, Sendable, Equatable { public let problems: [CodeProblem] }
}

/// With the language's own tool, if it is installed. Never runs the code.
public struct CheckFile: CoreRequest {
    public static let method = "check.file"
    public var path: String
    public var language: String
    public var text: String
    public init(path: String, language: String, text: String) { self.path = path; self.language = language; self.text = text }
    public struct Response: Codable, Sendable, Equatable { public let problems: [CodeProblem]; public let tool: String? }
}
