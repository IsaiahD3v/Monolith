import Foundation

/// When the panel opens, closes and gets the focus.
extension TerminalPanelModel {
    /// What the terminal key does.
    public enum KeyOutcome: Equatable { case showAndFocus, focus, hide }

    public mutating func show() {
        isVisible = true
        clearActivity()
    }

    public mutating func hide() { isVisible = false }

    /// A click in the code hides the panel, unless it is pinned.
    public mutating func codeClicked() {
        if !isPinned { hide() }
    }

    public mutating func terminalKey(hasFocus: Bool) -> KeyOutcome {
        guard isVisible else { show(); return .showAndFocus }
        guard hasFocus else { return .focus }
        hide()
        return .hide
    }

    /// Before the panel is shown for `place`, the folder that is open now. A shell of another folder isn't what
    /// the user means then: the newest one of this folder is selected. False: there is none, so a new one is needed.
    public mutating func goTo(place: String?) -> Bool {
        guard let selected else { return false }
        if selected.kind == .run || selected.place == place { return true }
        guard let shell = tabs.last(where: { $0.kind == .shell && $0.isRunning && $0.place == place }) else { return false }
        selectedID = shell.id
        return true
    }
}
