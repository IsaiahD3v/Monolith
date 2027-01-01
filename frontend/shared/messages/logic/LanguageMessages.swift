// About languages: which one a file is in, and what it needs to run.

import Foundation

public struct LangDetect: CoreRequest {
    public static let method = "lang.detect"
    public var path: String
    public var firstLine: String?
    public init(path: String, firstLine: String? = nil) { self.path = path; self.firstLine = firstLine }
    enum CodingKeys: String, CodingKey { case path, firstLine = "first_line" }
    public struct Response: Codable, Sendable, Equatable {
        public let language: String
        public let name: String
        public let runnable: Bool
        public let runner: String?
        public let missing: String?
        /// How to get what is missing, such as `brew install go`.
        public let install: String?
        public init(language: String, name: String, runnable: Bool, runner: String? = nil, missing: String? = nil, install: String? = nil) {
            self.language = language; self.name = name; self.runnable = runnable
            self.runner = runner; self.missing = missing; self.install = install
        }
    }
}

public struct LangList: CoreRequest {
    public static let method = "lang.list"
    public init() {}
    public struct Language: Codable, Sendable, Equatable {
        public let id: String
        public let name: String
        public let extensions: [String]
        public let runnable: Bool
    }
    public struct Response: Codable, Sendable, Equatable { public let languages: [Language] }
}
