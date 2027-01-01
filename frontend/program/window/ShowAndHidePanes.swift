import AppKit
import MonolithKit

/// Shows and hides the panes, and remembers it for each folder.
extension MainWindowController {
    /// For the menu of agents.
    func showAgentPane() { setVisible(.agent, true) }

    /// Source control, in its window or in the pane, wherever the user wants it.
    func showSource() {
        if model.settings.sourceInPane { setVisible(.source, true) } else { source.openWindow() }
    }

    /// Takes source control from its window to the pane on the right, or back.
    func moveSource(toPane inPane: Bool) {
        model.settings.sourceInPane = inPane
        if inPane { source.closeWindow() } else { split.isSourceOpen = false }
        updateButtonsInToolbar()
        showSource()
        rememberPanes()
    }

    /// Claude Code is out of sight, or back where it was.
    func hideOrShowAgent() {
        let hides = model.settings.looks.hidesAgent
        if split.hidesAgent != hides {
            let hadFocus = hides && hasFocus(.agent)
            split.hidesAgent = hides
            if hadFocus { editor.focusEditor() }
        }
        hideAgentMenus()
        updateButtonsInToolbar()
    }

    private func updateButtonsInToolbar() {
        toolbar.setPanes([.terminal, .looks, .source] + (split.hidesAgent ? [] : [.agent]))
        updateButtons()
        updatePathWidth()
    }

    func toggle(_ pane: SplitLayout.Pane) {
        if pane == .source, !model.settings.sourceInPane {
            source.openOrCloseWindow()
            return updateButtons()
        }
        let show = !split.isVisible(pane)
        if pane == .terminal, show {
            terminal.handleTerminalKey() // opens a shell if there is none, and takes the focus
        } else {
            if pane == .terminal { terminal.setVisible(false) }
            setVisible(pane, show)
        }
        updateButtons()
    }

    /// Hiding a pane that has the focus gives the focus to the code.
    func setVisible(_ pane: SplitLayout.Pane, _ visible: Bool) {
        let hadFocus = !visible && hasFocus(pane)
        split.setVisible(pane, visible)
        if hadFocus { editor.focusEditor() }
        rememberPanes()
    }

    func dragged(_ pane: SplitLayout.Pane, _ visible: Bool) {
        if pane == .terminal { terminal.setVisible(visible) }
        // A terminal has left the window by now, and the focus with it.
        if !visible, hasFocus(pane) || window?.firstResponder === window { editor.focusEditor() }
        rememberPanes()
    }

    private func rememberPanes() {
        updateButtons()
        var state = model.folderState
        guard state.agentVisible != split.isAgentOpen || state.treeVisible != split.isVisible(.tree)
                || (state.sourceVisible ?? false) != split.isSourceOpen else { return }
        state.agentVisible = split.isAgentOpen
        state.treeVisible = split.isVisible(.tree)
        state.sourceVisible = split.isSourceOpen
        model.folderState = state
    }

    func hasFocus(_ pane: SplitLayout.Pane) -> Bool {
        let view: NSView
        switch pane {
        case .agent: view = agent.view
        case .tree: view = tree.view
        case .looks: view = looks.view
        case .source: view = sourcePane.view
        case .terminal: return terminal.hasFocus
        }
        guard let focused = window?.firstResponder as? NSView else { return false }
        return focused.isDescendant(of: view)
    }
}
