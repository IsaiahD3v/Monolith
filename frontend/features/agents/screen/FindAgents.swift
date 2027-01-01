import AppKit
import MonolithKit

/// Asks which agents are there, and takes the user's choice.
extension AgentPaneViewController {
    /// For the Window menu: every agent that Monolith knows.
    var agents: [AgentList.Agent] { knownAgents }

    var currentName: String { entry.agent.name }

    /// Picked in the Window menu. Starts it if it can; otherwise the pane shows what to do first.
    func choose(_ choice: AgentChoice) {
        if isRunning, entry.agent.name == choice.name { return focusAgent() }
        askToStop { [weak self] in
            guard let self else { return }
            endSession()
            entry.agent.pick(choice)
            model.folderState.agent = choice
            state.problem = nil
            update()
            if case .start = entry.agent.card, root != nil { start() }
        }
    }

    /// Asks the core which agents there are, and Claude Code whether it is signed in. That is remembered once
    /// it is so: asking takes a start of Claude Code, and Claude Code itself says when it has to be done again.
    func look() {
        asking?.cancel()
        asking = Task {
            do {
                let found = try await model.client.send(AgentList()).agents
                var isIn: Bool? = model.settings.claudeSignedIn ? true : nil
                if isIn == nil, found.contains(where: { $0.id == AgentModel.main && $0.installed }) {
                    isIn = try await model.client.send(AgentStatus()).signedIn
                    if isIn == true { model.settings.claudeSignedIn = true }
                }
                guard !Task.isCancelled else { return }
                (knownAgents, signedIn) = (found, isIn)
                state.problem = nil
            } catch is CancellationError {
                return
            } catch {
                state.problem = error.localizedDescription
            }
            entry.agent.setAgents(knownAgents, signedIn: signedIn)
            update()
        }
    }

    var entry: Entry {
        get { entries[root ?? ""] ?? Entry() }
        set { entries[root ?? ""] = newValue }
    }

    func show(root: String?) {
        self.root = root
        state.hasFolder = root != nil
        if entry.session?.isRunning != true {
            entry.session = nil
            entry.agent.openFolder(remembered: model.folderState.agent)
        }
        entry.agent.setAgents(knownAgents, signedIn: signedIn)
        update()
    }
}
