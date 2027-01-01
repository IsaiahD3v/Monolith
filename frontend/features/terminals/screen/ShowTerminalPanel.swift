import AppKit
import MonolithKit

/// Shows and hides the panel for a key or a click.
extension TerminalPanelViewController {
    func codeClicked() {
        panel.codeClicked()
        update()
    }

    /// Ctrl-` and the toolbar button.
    func handleTerminalKey() {
        if !panel.isVisible, !panel.goTo(place: model.rootPath) { return openShell() }
        let outcome = panel.terminalKey(hasFocus: hasFocus)
        update()
        if outcome != .hide { host.focus() }
    }

    /// The panel was opened or closed another way, such as by dragging its divider.
    func setVisible(_ visible: Bool) {
        guard visible != panel.isVisible else { return }
        if visible, !panel.goTo(place: model.rootPath) { return openShell() }
        if visible { panel.show() } else { panel.hide() }
        update()
    }
}
