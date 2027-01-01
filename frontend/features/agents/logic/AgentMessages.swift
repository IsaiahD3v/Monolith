// What is asked of the core: which agents are there, and is Claude Code signed in?

import Foundation

public struct AgentList: CoreRequest {
    public static let method = "agent.list"
    public init() {}
    public struct Agent: Codable, Sendable, Equatable {
        public let id: String
        public let name: String
        public let command: [String]
        public let installed: Bool
        public let path: String?
        public let installHint: String
        public init(id: String, name: String, command: [String], installed: Bool, path: String? = nil, installHint: String = "") {
            self.id = id; self.name = name; self.command = command; self.installed = installed
            self.path = path; self.installHint = installHint
        }
        enum CodingKeys: String, CodingKey { case id, name, command, installed, path, installHint = "install_hint" }
    }
    public struct Response: Codable, Sendable, Equatable { public let agents: [Agent] }
}

/// Whether Claude Code is signed in, as it says itself. `nil`: it isn't there, or gave no clear answer.
public struct AgentStatus: CoreRequest {
    public static let method = "agent.status"
    public init() {}
    public struct Response: Codable, Sendable, Equatable {
        public let signedIn: Bool?
        enum CodingKeys: String, CodingKey { case signedIn = "signed_in" }
    }
}
