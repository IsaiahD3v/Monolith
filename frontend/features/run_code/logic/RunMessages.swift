// What is asked of the core: running a file, and installing what it needs.

import Foundation

public struct RunStart: CoreRequest {
    public static let method = "run.start"
    public var path: String
    public var cols: Int
    public var rows: Int
    public var termID: String?
    public init(path: String, cols: Int, rows: Int, termID: String? = nil) {
        self.path = path; self.cols = cols; self.rows = rows; self.termID = termID
    }
    enum CodingKeys: String, CodingKey { case path, cols, rows, termID = "term_id" }
    public struct Response: Codable, Sendable, Equatable {
        public let termID: String
        public let command: String
        public let title: String
        enum CodingKeys: String, CodingKey { case termID = "term_id", command, title }
    }
}

/// Installs what `lang.detect` says is missing for this file. Send it only for a click of the user.
public struct LangInstall: CoreRequest {
    public static let method = "lang.install"
    public typealias Response = RunStart.Response
    public var path: String
    public var cols: Int
    public var rows: Int
    public init(path: String, cols: Int, rows: Int) { self.path = path; self.cols = cols; self.rows = rows }
}
