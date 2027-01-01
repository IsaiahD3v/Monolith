import Foundation

/// The agent the user picked for a folder.
public struct AgentChoice: Codable, Equatable, Sendable {
    public var name: String
    public var command: [String]

    public init(name: String, command: [String]) {
        self.name = name
        self.command = command
    }
}
