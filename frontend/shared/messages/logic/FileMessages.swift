// About single files: reading, writing, making, renaming.

import Foundation

public enum EntryKind: String, Codable, Sendable { case file, dir, symlink }
public enum TextEncoding: String, Codable, Sendable { 
    case utf8 = "utf-8", utf8BOM = "utf-8-bom", utf16LE = "utf-16le", utf16BE = "utf-16be", western = "windows-1252"
}

/// How to read a file that isn't valid UTF-8. All others are UTF-8 whatever is chosen here.
public struct Reading: Equatable, Sendable {
    public enum Encoding: String, CaseIterable, Sendable { case utf8 = "utf-8", utf16 = "utf-16", western = "windows-1252" }
    public var encoding: Encoding
    /// Put U+FFFD where something can't be read. Otherwise such a file isn't opened.
    public var boxes: Bool
    public init(_ encoding: Encoding = .utf8, boxes: Bool = false) { (self.encoding, self.boxes) = (encoding, boxes) }
}
public enum LineEnding: String, Codable, Sendable { case lf, crlf }

public struct FileRead: CoreRequest {
    public static let method = "file.read"
    public static let timeout: TimeInterval = 60
    public var path: String
    public var encoding: String
    public var boxes: Bool
    public init(path: String, _ reading: Reading = Reading()) {
        (self.path, encoding, boxes) = (path, reading.encoding.rawValue, reading.boxes)
    }
    public struct Response: Codable, Sendable, Equatable {
        public let path: String
        public let text: String
        public let version: String
        public let encoding: TextEncoding
        public let eol: LineEnding
        public let mixedEol: Bool
        public let size: Int
        public let language: String
        public let readonly: Bool
        /// How many places couldn't be read. Left out by the stand-ins for the core.
        public let unreadable: Int?
        public init(path: String, text: String, version: String, encoding: TextEncoding = .utf8, eol: LineEnding = .lf,
                    mixedEol: Bool = false, size: Int = 0, language: String = "plaintext", readonly: Bool = false, unreadable: Int = 0) {
            self.path = path; self.text = text; self.version = version; self.encoding = encoding; self.eol = eol
            self.mixedEol = mixedEol; self.size = size; self.language = language; self.readonly = readonly; self.unreadable = unreadable
        }
        enum CodingKeys: String, CodingKey {
            case path, text, version, encoding, eol, mixedEol = "mixed_eol", size, language, readonly, unreadable
        }
    }
}

public struct FileWrite: CoreRequest {
    public static let method = "file.write"
    public static let timeout: TimeInterval = 60
    public var path: String
    public var text: String
    public var version: String?
    public var encoding: TextEncoding?
    public var eol: LineEnding?
    public var overwrite: Bool
    public init(path: String, text: String, version: String? = nil, encoding: TextEncoding? = nil,
                eol: LineEnding? = nil, overwrite: Bool = false) {
        self.path = path; self.text = text; self.version = version; self.encoding = encoding
        self.eol = eol; self.overwrite = overwrite
    }
    public struct Response: Codable, Sendable, Equatable {
        public let version: String
        public let size: Int
        public init(version: String, size: Int) { self.version = version; self.size = size }
    }
}

public struct PathResult: Codable, Sendable, Equatable {
    public let path: String
    public init(path: String) { self.path = path }
}

public struct FileCreate: CoreRequest {
    public static let method = "file.create"
    public typealias Response = PathResult
    public var path: String
    public init(path: String) { self.path = path }
}

public struct FileMkdir: CoreRequest {
    public static let method = "file.mkdir"
    public typealias Response = PathResult
    public var path: String
    public init(path: String) { self.path = path }
}

public struct FileRename: CoreRequest {
    public static let method = "file.rename"
    public typealias Response = PathResult
    public var from: String
    public var to: String
    public init(from: String, to: String) { self.from = from; self.to = to }
}

public struct FileStat: CoreRequest {
    public static let method = "file.stat"
    public var path: String
    public init(path: String) { self.path = path }
    public struct Response: Codable, Sendable, Equatable {
        public let path: String
        public let kind: EntryKind
        public let size: Int
        public let mtime: Int
        public let version: String
        public let readonly: Bool
    }
}
