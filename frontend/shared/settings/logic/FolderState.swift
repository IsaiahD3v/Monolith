import Foundation

/// What Monolith remembers for each folder.
public struct FolderState: Codable, Equatable, Sendable {
    public var agentVisible = true
    public var treeVisible = true
    public var openFile: String?
    /// Optional, or what an older Monolith remembered could not be read.
    public var sourceVisible: Bool?
    public var expandedFolders: [String] = []
    public var agent: AgentChoice?
    var lastUsed = Date(timeIntervalSince1970: 0)

    public init() {}
}
