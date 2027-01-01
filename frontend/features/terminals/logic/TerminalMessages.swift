// What the app and the core say to each other about terminals.

import Foundation

public enum TermKind: String, Codable, Sendable { case shell, agent, run }

public struct TermOpen: CoreRequest {
    public static let method = "term.open"
    public var cwd: String?
    public var cols: Int
    public var rows: Int
    public var command: [String]?
    public var title: String?
    public var kind: TermKind?
    public init(cwd: String? = nil, cols: Int, rows: Int, command: [String]? = nil, title: String? = nil, kind: TermKind? = nil) {
        self.cwd = cwd; self.cols = cols; self.rows = rows; self.command = command; self.title = title; self.kind = kind
    }
    public struct Response: Codable, Sendable, Equatable {
        public let termID: String
        public let title: String
        public let pid: Int
        enum CodingKeys: String, CodingKey { case termID = "term_id", title, pid }
    }
}

public struct TermInput: CoreRequest {
    public static let method = "term.input"
    public typealias Response = Empty
    public var termID: String
    public var data: Data // JSON carries it as base64
    public init(termID: String, data: Data) { self.termID = termID; self.data = data }
    enum CodingKeys: String, CodingKey { case termID = "term_id", data }
}

public struct TermResize: CoreRequest {
    public static let method = "term.resize"
    public typealias Response = Empty
    public var termID: String
    public var cols: Int
    public var rows: Int
    public init(termID: String, cols: Int, rows: Int) { self.termID = termID; self.cols = cols; self.rows = rows }
    enum CodingKeys: String, CodingKey { case termID = "term_id", cols, rows }
}

public struct TermAck: CoreRequest {
    public static let method = "term.ack"
    public typealias Response = Empty
    public var termID: String
    public var bytes: Int
    public init(termID: String, bytes: Int) { self.termID = termID; self.bytes = bytes }
    enum CodingKeys: String, CodingKey { case termID = "term_id", bytes }
}

public struct TermSignal: CoreRequest {
    public static let method = "term.signal"
    public typealias Response = Empty
    public enum Signal: String, Codable, Sendable { case int, term, kill }
    public var termID: String
    public var signal: Signal
    public init(termID: String, signal: Signal) { self.termID = termID; self.signal = signal }
    enum CodingKeys: String, CodingKey { case termID = "term_id", signal }
}

public struct TermClose: CoreRequest {
    public static let method = "term.close"
    public typealias Response = Empty
    public var termID: String
    public init(termID: String) { self.termID = termID }
    enum CodingKeys: String, CodingKey { case termID = "term_id" }
}

public struct TermList: CoreRequest {
    public static let method = "term.list"
    public init() {}
    public struct Term: Codable, Sendable, Equatable {
        public let termID: String
        public let title: String
        public let kind: TermKind
        public let pid: Int
        public let running: Bool
        public let exitCode: Int?
        enum CodingKeys: String, CodingKey { case termID = "term_id", title, kind, pid, running, exitCode = "exit_code" }
    }
    public struct Response: Codable, Sendable, Equatable { public let terms: [Term] }
}

public struct TermData: CoreEvent, Encodable, Equatable {
    public static let name = "term.data"
    public let termID: String
    public let seq: Int
    public let data: Data
    public init(termID: String, seq: Int, data: Data) { self.termID = termID; self.seq = seq; self.data = data }
    enum CodingKeys: String, CodingKey { case termID = "term_id", seq, data }
}

public struct TermExit: CoreEvent, Encodable, Equatable {
    public static let name = "term.exit"
    public let termID: String
    public let code: Int?
    /// The contract doesn't say whether this is a name or a number, so both are read, as text.
    public let signal: String?
    public init(termID: String, code: Int? = nil, signal: String? = nil) {
        self.termID = termID; self.code = code; self.signal = signal
    }
    enum CodingKeys: String, CodingKey { case termID = "term_id", code, signal }
    public init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        termID = try box.decode(String.self, forKey: .termID)
        code = try box.decodeIfPresent(Int.self, forKey: .code)
        if let number = try? box.decodeIfPresent(Int.self, forKey: .signal) {
            signal = String(number)
        } else {
            signal = try box.decodeIfPresent(String.self, forKey: .signal)
        }
    }
}
