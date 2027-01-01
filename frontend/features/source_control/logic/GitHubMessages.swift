import Foundation

/// What is asked of the core about GitHub. It uses `gh`, GitHub's own tool, which keeps the sign-in. No password and
/// no token ever comes here.
public struct GitHubAccountRequest: CoreRequest {
    public static let method = "github.account"
    public static let timeout: TimeInterval = 90
    public init() {}

    public struct Response: Codable, Sendable, Equatable {
        /// Whether `gh` is there.
        public let tool: Bool
        /// Whether Homebrew is there, which could install it.
        public let brew: Bool
        /// Nil: nobody is signed in.
        public let login: String?
        public init(tool: Bool, brew: Bool, login: String?) { (self.tool, self.brew, self.login) = (tool, brew, login) }
    }
}

/// Answers once the user has typed the code on github.com. Before that, `GitHubCode` brings the code.
public struct GitHubSignIn: CoreRequest {
    public static let method = "github.sign_in"
    public static let timeout: TimeInterval = 1000
    public typealias Response = GitHubAccountRequest.Response
    public var number: Int
    public init(number: Int) { self.number = number }
}

public struct GitHubCode: CoreEvent, Encodable, Equatable {
    public static let name = "github.code"
    public let number: Int
    public let code: String
    public let url: String
}

public struct GitHubCancel: CoreRequest {
    public static let method = "github.cancel"
    public typealias Response = Empty
    public var number: Int
    public init(number: Int) { self.number = number }
}

public struct GitHubSignOut: CoreRequest {
    public static let method = "github.sign_out"
    public static let timeout: TimeInterval = 90
    public typealias Response = Empty
    public var login: String
    public init(login: String) { self.login = login }
}

/// Installs `gh` with Homebrew.
public struct GitHubInstall: CoreRequest {
    public static let method = "github.install"
    public static let timeout: TimeInterval = 920
    public typealias Response = Empty
    public init() {}
}

public struct GitHubRepos: CoreRequest {
    public static let method = "github.repos"
    public static let timeout: TimeInterval = 320
    public init() {}
    public struct Response: Codable, Sendable, Equatable { public let repos: [Repository]; public let more: Bool }
}

public struct Repository: Codable, Sendable, Equatable, Identifiable {
    /// "owner/name"
    public let name: String
    public let `private`: Bool
    /// "2027-01-01T10:00:00Z", or nothing.
    public let pushed: String
    /// The main one.
    public let branch: String
    public let about: String
    public var id: String { name }
    public var shortName: String { (name as NSString).lastPathComponent }

    public init(name: String, private: Bool = false, pushed: String = "", branch: String = "", about: String = "") {
        (self.name, self.private, self.pushed, self.branch, self.about) = (name, `private`, pushed, branch, about)
    }
}

public struct GitHubBranches: CoreRequest {
    public static let method = "github.branches"
    public static let timeout: TimeInterval = 90
    public var name: String
    public init(name: String) { self.name = name }
    public struct Response: Codable, Sendable, Equatable { public let branches: [String] }
}

/// Downloads a repository into a new folder in `folder`.
public struct GitHubClone: CoreRequest {
    public static let method = "github.clone"
    public static let timeout: TimeInterval = 3700
    public var name: String
    public var branch: String?
    public var folder: String
    public init(name: String, branch: String?, folder: String) { (self.name, self.branch, self.folder) = (name, branch, folder) }
    public struct Response: Codable, Sendable, Equatable { public let path: String }
}

/// Makes a repository on GitHub, still empty.
public struct GitHubCreate: CoreRequest {
    public static let method = "github.create"
    public static let timeout: TimeInterval = 90
    public var name: String
    public var `private`: Bool
    public init(name: String, private: Bool) { self.name = name; self.private = `private` }
    public struct Response: Codable, Sendable, Equatable { public let name: String }
}

/// Puts the open folder together with a repository on GitHub. Nothing is sent, and no file changes.
public struct GitConnect: CoreRequest {
    public static let method = "git.connect"
    public static let timeout: TimeInterval = 620
    public typealias Response = Empty
    public var name: String
    public init(name: String) { self.name = name }
}
