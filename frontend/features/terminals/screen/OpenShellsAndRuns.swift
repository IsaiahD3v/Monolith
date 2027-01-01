import AppKit
import MonolithKit

/// Opens a shell, shows a run, and stops or closes them.
extension TerminalPanelViewController {
    /// Shows a run that `run.start` has started.
    func showRun(termID: String, title: String) {
        let (id, reused) = panel.addRun(title: title)
        asked.remove(id)
        if reused, let old = sessions[id] { hub.close(old) }
        let session = addSession(.run, id: id)
        update()
        view.layoutSubtreeIfNeeded()
        hub.attach(session, to: termID)
        host.focus()
    }

    /// In the open folder, or in the user's home if none is open.
    func openShell(cwd: String? = nil) {
        let id = panel.addShell(place: model.rootPath)
        let session = addSession(.shell, id: id)
        update()
        view.layoutSubtreeIfNeeded()
        host.focus()
        Task {
            do {
                _ = try await hub.open(session, cwd: cwd ?? model.rootPath)
            } catch {
                guard sessions[id] === session else { return }
                remove(id)
                model.present(error: error)
            }
        }
    }

    /// Cmd-W in a terminal. Asks first if it is busy.
    func closeSelected() {
        if let id = panel.selectedID { close(id) }
    }

    func stopCurrentRun() {
        guard let id = panel.currentRun?.id, let termID = sessions[id]?.termID else { return }
        let again = !asked.insert(id).inserted
        model.client.post(TermSignal(termID: termID, signal: again ? .kill : .int))
    }

    private func addSession(_ kind: TermKind, id: Int) -> TerminalSession {
        let session = hub.makeSession(kind)
        session.onOutput = { [weak self] in
            guard let self else { return }
            lookWhatRuns(in: id)
            if panel.output(in: id) { showTabs() }
        }
        session.onEnd = { [weak self] end in
            guard let self else { return }
            panel.ended(id, end)
            asked.remove(id)
            showTabs()
            onStateChanged?()
        }
        sessions[id] = session
        return session
    }

    func close(_ id: Int) {
        guard let session = sessions[id], let tab = panel.tabs.first(where: { $0.id == id }) else { return }
        guard session.isBusy, let window = view.window else { return remove(id) }
        let alert = NSAlert()
        alert.messageText = "Close “\(tab.title)”?"
        alert.informativeText = "A program is still running in it. Closing the terminal stops it."
        alert.addButton(withTitle: "Close")
        alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: window) { [weak self] answer in
            MainActor.assumeIsolated {
                if answer == .alertFirstButtonReturn { self?.remove(id) }
            }
        }
    }

    private func remove(_ id: Int) {
        guard let session = sessions[id] else { return }
        let hadFocus = hasFocus
        panel.close(id)
        // While the last terminal is still in place, so that the window can move the focus.
        update()
        sessions[id] = nil
        asked.remove(id)
        hub.close(session)
        if panel.isVisible, hadFocus { host.focus() }
    }
}
