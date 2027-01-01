import Foundation

/// What the agent pane shows. Showing a folder never starts anything: only `start` and `setUp` do,
/// and the pane calls them for a click.
public struct AgentModel: Equatable {
    /// What has to be done once before an agent can work.
    public enum Step: Equatable, Sendable { case install, signIn }

    public enum Phase: Equatable {
        /// Nothing runs: the pane shows its card.
        case idle
        case settingUp(Step)
        case setUpFailed(Step, TerminalEnd)
        case running
        case ended(TerminalEnd)
    }

    /// What the pane offers while nothing runs.
    public enum Card: Equatable {
        /// The core hasn't said yet what is installed.
        case looking
        case install(name: String, command: String)
        /// Only a web page says how to install it.
        case website(name: String, URL)
        case signIn(name: String)
        case start(name: String)
    }

    /// The agent the pane is made for. The others are in the Window menu.
    public static let main = "claude"

    public private(set) var agents: [AgentList.Agent] = []
    /// What the user picked in this folder. `nil`: Claude Code.
    public private(set) var choice: AgentChoice?
    public private(set) var phase: Phase = .idle
    /// Whether Claude Code is signed in, if it said so.
    public private(set) var signedIn: Bool?

    public init() {}

    public mutating func setAgents(_ list: [AgentList.Agent], signedIn: Bool?) {
        agents = list
        self.signedIn = signedIn
    }

    /// The agent the pane is about, if it is one that Monolith knows. A custom command isn't.
    public var agent: AgentList.Agent? {
        guard let choice else { return agents.first { $0.id == Self.main } }
        return agents.first { $0.name == choice.name }
    }

    public var name: String { choice?.name ?? agent?.name ?? "Claude Code" }

    public var card: Card {
        guard let agent else {
            // A custom command, or one from the last time that the core hasn't told of yet.
            return choice.map { .start(name: $0.name) } ?? .looking
        }
        if !agent.installed {
            if let url = WebLink.webURL(agent.installHint) { return .website(name: agent.name, url) }
            return .install(name: agent.name, command: agent.installHint)
        }
        if agent.id == Self.main, signedIn == false { return .signIn(name: agent.name) }
        return .start(name: agent.name)
    }

    /// What Start runs: the place of a program may have changed since it was remembered.
    public var startChoice: AgentChoice? { agent.map { AgentChoice($0) } ?? choice }

    /// Another folder was opened, with the choice remembered for it.
    public mutating func openFolder(remembered: AgentChoice?) {
        choice = remembered
        phase = .idle
    }

    /// The user picked an agent in the menu. `nil`: Claude Code.
    public mutating func pick(_ newChoice: AgentChoice?) {
        choice = newChoice
        phase = .idle
    }

    public mutating func start() { phase = .running }

    public mutating func setUp(_ step: Step) { phase = .settingUp(step) }

    /// The user closed what ran, or went back.
    public mutating func close() { phase = .idle }

    public mutating func ended(_ end: TerminalEnd) {
        switch phase {
        case .running: phase = .ended(end)
        case .settingUp(let step): phase = end == .code(0) ? .idle : .setUpFailed(step, end)
        default: break
        }
    }
}
