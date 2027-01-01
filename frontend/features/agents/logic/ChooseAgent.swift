import Foundation

/// A choice from the list of agents, or from a command the user typed.
extension AgentChoice {
    public init(_ agent: AgentList.Agent) { self.init(name: agent.name, command: agent.command) }

    /// A command the user typed. It is named after its program.
    public init(custom text: String) throws {
        let words = try CommandLineWords.split(text)
        self.init(name: words[0].split(separator: "/").last.map(String.init) ?? words[0], command: words)
    }
}
