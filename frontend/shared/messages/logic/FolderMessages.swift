// About the open folder: opening it, and what changed in it.

import Foundation

public struct WorkspaceOpen: CoreRequest {
    public static let method = "workspace.open"
    public var path: String
    public init(path: String) { self.path = path }
    public struct Response: Codable, Sendable, Equatable {
        public let root: String
        public let name: String
    }
}

public struct WorkspaceClose: CoreRequest {
    public static let method = "workspace.close"
    public typealias Response = Empty
    public init() {}
}

public struct FsChanged: CoreEvent, Encodable, Equatable {
    public static let name = "fs.changed"
    public enum Kind: String, Codable, Sendable { case create, update, delete }
    public struct Change: Codable, Sendable, Equatable {
        public let path: String
        public let kind: Kind
        public init(path: String, kind: Kind) { self.path = path; self.kind = kind }
    }
    public let changes: [Change]
    public let overflow: Bool
    public init(changes: [Change], overflow: Bool = false) { self.changes = changes; self.overflow = overflow }
}
