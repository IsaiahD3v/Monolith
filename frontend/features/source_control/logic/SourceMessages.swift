import Foundation

/// What is asked of the core about source control. It uses the user's own Git.
public struct GitStatus: CoreRequest {
    public static let method = "git.status"
    public init() {}

    public struct Response: Codable, Sendable, Equatable {
        /// Whether Git is installed.
        public let git: Bool
        /// The top of the repository. Nil: the folder isn't in one.
        public let root: String?
        /// Nil: a single commit is checked out, and no branch.
        public let branch: String?
        /// The last commit, if there is one.
        public let head: String?
        public let upstream: String?
        /// There is a server to push to.
        public let remote: Bool
        /// What it is called on GitHub: "owner/name".
        public let github: String?
        /// Commits that only this Mac has, and that only the server has.
        public let ahead: Int
        public let behind: Int
        /// A merge waits for its commit.
        public let merging: Bool
        public let files: [ChangedFile]
        public let truncated: Bool
    }
}

public struct ChangedFile: Codable, Sendable, Equatable, Hashable, Identifiable {
    public enum State: String, Codable, Sendable { case new, changed, deleted, renamed, conflict }

    /// From the top of the repository.
    public let path: String
    /// What it was called before.
    public let from: String?
    public let state: State

    public init(path: String, from: String? = nil, state: State) { (self.path, self.from, self.state) = (path, from, state) }
    public var id: String { path }
    public var name: String { (path as NSString).lastPathComponent }
    public var folder: String { (path as NSString).deletingLastPathComponent }

    /// A renamed file is two for Git.
    public var paths: [String] { [path] + (from.map { [$0] } ?? []) }
}

public struct GitDiff: CoreRequest {
    public static let method = "git.diff"
    public var path: String
    public var from: String?
    public var state: ChangedFile.State
    public var commit: String?
    public init(_ file: ChangedFile, commit: String? = nil) { (path, from, state, self.commit) = (file.path, file.from, file.state, commit) }
    public struct Response: Codable, Sendable, Equatable { public let text: String; public let truncated: Bool }
}

public struct GitLog: CoreRequest {
    public static let method = "git.log"
    public var skip: Int
    public var limit: Int
    public init(skip: Int = 0, limit: Int = 60) { self.skip = skip; self.limit = limit }
    public struct Response: Codable, Sendable, Equatable { public let commits: [Commit]; public let more: Bool }
}

public struct Commit: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let text: String
    public let author: String
    /// Milliseconds since 1970.
    public let time: Int
    /// Branches and tags that point to it.
    public let refs: [String]
    public let parents: Int
    public let pushed: Bool
}

public struct GitShow: CoreRequest {
    public static let method = "git.show"
    public var id: String
    public init(id: String) { self.id = id }
    public struct Response: Codable, Sendable, Equatable { public let files: [ChangedFile] }
}

public struct GitBranches: CoreRequest {
    public static let method = "git.branches"
    public init() {}
    public struct Branch: Codable, Sendable, Equatable { public let name: String; public let current: Bool; public let remote: Bool }
    public struct Response: Codable, Sendable, Equatable { public let branches: [Branch] }
}

public struct GitCommit: CoreRequest {
    public static let method = "git.commit"
    public static let timeout: TimeInterval = 320
    public var title: String
    public var text: String
    /// Empty: everything.
    public var paths: [String]
    public init(title: String, text: String, paths: [String]) { (self.title, self.text, self.paths) = (title, text, paths) }
    public struct Response: Codable, Sendable, Equatable { public let id: String }
}

public struct GitUndo: CoreRequest {
    public static let method = "git.undo"
    public typealias Response = Empty
    public var id: String
    public init(id: String) { self.id = id }
}

public struct GitSwitch: CoreRequest {
    public static let method = "git.switch"
    public static let timeout: TimeInterval = 320
    public typealias Response = Empty
    public var name: String
    public var create: Bool
    public init(name: String, create: Bool) { self.name = name; self.create = create }
}

public struct GitSync: CoreRequest {
    public static let method = "git.sync"
    public static let timeout: TimeInterval = 320
    public typealias Response = Empty
    public enum Action: String, Codable, Sendable { case fetch, pull, push }
    public var action: Action
    public init(_ action: Action) { self.action = action }
}

public struct GitDiscard: CoreRequest {
    public static let method = "git.discard"
    public typealias Response = Empty
    /// Back to how they were in the last commit.
    public var paths: [String]
    /// Forgotten by Git. The app moves them to the Trash.
    public var new: [String]
    public init(paths: [String], new: [String]) { self.paths = paths; self.new = new }
}

public struct GitIdentity: CoreRequest {
    public static let method = "git.identity"
    public typealias Response = Empty
    public var name: String
    public var email: String
    public init(name: String, email: String) { self.name = name; self.email = email }
}

public struct GitInit: CoreRequest {
    public static let method = "git.init"
    public typealias Response = Empty
    public init() {}
}

/// Opens Apple's own window that installs Git.
public struct GitInstall: CoreRequest {
    public static let method = "git.install"
    public typealias Response = Empty
    public init() {}
}
