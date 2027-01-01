import AppKit
import MonolithKit

/// Starts an agent, signs in, and ends it. Only after a click.
extension AgentPaneViewController {
    func start() {
        guard let choice = entry.agent.startChoice, root != nil else { return }
        entry.agent.start()
        run(choice.command, title: choice.name)
    }

    func setUp(_ step: AgentModel.Step) {
        guard let agent = entry.agent.agent, let program = agent.command.first else { return }
        entry.agent.setUp(step)
        switch step {
        case .install: run(["/bin/bash", "-c", agent.installHint], title: "Install \(agent.name)")
        case .signIn: run([program, "auth", "login"], title: "Sign in")
        }
    }

    /// Runs a command in the pane, in place of what was there.
    private func run(_ command: [String], title: String) {
        let place = root ?? ""
        endSession()
        let session = hub.makeSession(.agent)
        session.onEnd = { [weak self, weak session] end in self?.ended(session, in: place, end) }
        entry.session = session
        state.problem = nil
        update()
        view.layoutSubtreeIfNeeded()
        host.focus()
        Task {
            do {
                _ = try await hub.open(session, cwd: root, command: command, title: title)
            } catch {
                guard entries[place]?.session === session else { return }
                hub.close(session)
                entries[place]?.session = nil
                entries[place]?.agent.close()
                state.problem = error.localizedDescription
                update()
            }
        }
    }

    private func ended(_ session: TerminalSession?, in place: String, _ end: TerminalEnd) {
        guard let session, var entry = entries[place], entry.session === session else { return }
        let before = entry.agent.phase
        entry.agent.ended(end)
        if entry.agent.phase == .idle { // installed, or signed in
            hub.close(session)
            entry.session = nil
        }
        entries[place] = entry
        update()
        guard entry.agent.phase == .idle else { return }
        look()
        guard before == .settingUp(.signIn), place == root ?? "", root != nil else { return }
        // The user clicked to work with Claude Code, and now it can.
        Task {
            await asking?.value
            if place == root, self.entry.agent.phase == .idle, signedIn != false { start() }
        }
    }

    func restart() { askToStop { [weak self] in self?.start() } }

    func close() {
        askToStop { [weak self] in
            guard let self else { return }
            endSession()
            entry.agent.close()
            update()
        }
    }

    func endSession() {
        if let session = entry.session { hub.close(session) }
        entry.session = nil
    }

    /// Runs `then` at once if no agent is running here.
    func askToStop(then: @escaping @MainActor () -> Void) {
        guard isRunning, entry.agent.phase == .running, let window = view.window else { return then() }
        let alert = NSAlert()
        alert.messageText = "Stop \(entry.agent.name)?"
        alert.informativeText = "It is still running. Its current session ends."
        alert.addButton(withTitle: "Stop")
        alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: window) { answer in
            MainActor.assumeIsolated {
                if answer == .alertFirstButtonReturn { then() }
            }
        }
    }
}
