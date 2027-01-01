// What the tree asks the core: the files in one folder.

import Foundation

public enum LinkTarget: String, Codable, Sendable { case file, dir, missing }

public struct TreeEntry: Codable, Sendable, Equatable {
    public let name: String
    public let path: String
    public let kind: EntryKind
    public let size: Int
    public let mtime: Int
    public let ignored: Bool
    public let targetKind: LinkTarget?
    /// A folder, or a link to one.
    public var isFolder: Bool { kind == .dir || targetKind == .dir }

    public init(name: String, path: String, kind: EntryKind, size: Int = 0, mtime: Int = 0,
                ignored: Bool = false, targetKind: LinkTarget? = nil) {
        self.name = name; self.path = path; self.kind = kind; self.size = size; self.mtime = mtime
        self.ignored = ignored; self.targetKind = targetKind
    }
    enum CodingKeys: String, CodingKey {
        case name, path, kind, size, mtime, ignored, targetKind = "target_kind"
    }
}

public struct TreeList: CoreRequest {
    public static let method = "tree.list"
    public var path: String
    public var showHidden: Bool
    public init(path: String, showHidden: Bool = false) { self.path = path; self.showHidden = showHidden }
    enum CodingKeys: String, CodingKey { case path, showHidden = "show_hidden" }
    public struct Response: Codable, Sendable, Equatable {
        public let path: String
        public let entries: [TreeEntry]
        public init(path: String, entries: [TreeEntry]) { self.path = path; self.entries = entries }
    }
}
