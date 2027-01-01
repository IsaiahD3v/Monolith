// What is asked of the core: replacing a text in every file of the folder.

import Foundation

/// Replaces a plain text in all files of the folder. `dryRun`: only counts.
public struct SearchReplace: CoreRequest {
    public static let method = "search.replace"
    public static let timeout: TimeInterval = 120
    public var query: String
    public var replacement: String
    public var caseSensitive: Bool
    public var dryRun: Bool
    public init(query: String, replacement: String, caseSensitive: Bool = false, dryRun: Bool = false) {
        self.query = query; self.replacement = replacement; self.caseSensitive = caseSensitive; self.dryRun = dryRun
    }
    enum CodingKeys: String, CodingKey { case query, replacement, caseSensitive = "case_sensitive", dryRun = "dry_run" }
    public struct Failure: Codable, Sendable, Equatable {
        public let path: String
        public let message: String
    }
    public struct Response: Codable, Sendable, Equatable {
        public let files: Int
        public let matches: Int
        public let failed: [Failure]
    }
}
