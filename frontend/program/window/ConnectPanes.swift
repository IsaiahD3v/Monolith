import AppKit
import MonolithKit

/// Who tells whom: the one place where the panes, the toolbar and the core are connected.
extension MainWindowController {
    func connect() {
        model.openFileAction = { [weak self] path, line, column in self?.editor.open(path: path, line: line, column: column) }
        model.openSettingsAction = { [weak self] in self?.settingsWindow.show() }
        model.openShellAction = { [weak self] folder in self?.terminal.openShell(cwd: folder) }
        model.trashedAction = { [weak self] path in self?.editor.pathTrashed(path) }
        model.onMove { [weak self] from, to in self?.editor.pathMoved(from: from, to: to) }
        model.onRootChange { [weak self] root in self?.showFolder(root) }
        model.settings.onChange { [weak self] in
            self?.applyLooks()
            self?.editor.applySettings()
        }
        agent.onOpenFolder = { [weak self] in self?.showOpenPanel() }
        source.onOpenFolder = { [weak self] in self?.showOpenPanel() }
        source.onOpenFile = { [weak self] path in
            self?.window?.makeKeyAndOrderFront(nil)
            self?.editor.open(path: path)
        }
        source.onSave = { [weak self] in try await self?.editor.saveAll(evenDeleted: false) }
        source.onDownloaded = { [weak self] in self?.showSource() }
        source.onWindow = { [weak self] in self?.updateButtons() }
        source.onMove = { [weak self] inPane in self?.moveSource(toPane: inPane) }

        editor.onStateChanged = { [weak self] in self?.refresh() }
        editor.onCodeClicked = { [weak self] in self?.terminal.codeClicked() }
        tree.onOpenFile = { [weak self] path in self?.editor.open(path: path) }
        terminal.onWantsVisible = { [weak self] visible in self?.setVisible(.terminal, visible) }
        terminal.onStateChanged = { [weak self] in self?.updateRun() }
        split.onSlide = { [weak self] in self?.editor.widthWillChange(by: $0) }
        split.onTerminalSlide = { [weak self] in self?.editor.heightWillChange(by: $0) }
        split.onDragged = { [weak self] pane, visible in self?.dragged(pane, visible) }

        toolbar.onPane = { [weak self] pane in self?.toggle(pane) }
        toolbar.onRunOrStop = { [weak self] in
            guard let self else { return }
            self.perform(self.run.isRunning ? .stop : .run)
        }
        toolbar.onCommand = { [weak self] command in self?.perform(command) }
        toolbar.pathControl.onCommand = { [weak self] command in self?.perform(command) }

        model.onEvent(CoreRestarted.self) { [weak self] _ in self?.detectLanguage() }
        // Something may have been installed in the terminal that ended.
        model.onEvent(TermExit.self) { [weak self] _ in Attention.shared.whenUsed("tools") { self?.lookForMissing() } }
        model.onCoreState { [weak self] state in self?.coreChanged(state) }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] event in
            guard let self else { return event }
            if event.type == .flagsChanged {
                if !event.modifierFlags.contains(.control) { self.editor.endCycle() }
                return event
            }
            guard event.window === self.window else { return event }
            let flags = event.modifierFlags
            guard let command = Command.terminalKey(keyCode: event.keyCode, characters: event.charactersIgnoringModifiers ?? "",
                                                    command: flags.contains(.command), shift: flags.contains(.shift),
                                                    option: flags.contains(.option), control: flags.contains(.control))
            else { return event }
            self.perform(command)
            return nil
        }
    }
}
