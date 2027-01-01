import Foundation

/// Every command of the app, once. The menus and shortcuts are built from this list.
public enum Command: String, CaseIterable, Sendable {
    // Monolith
    case about, settings, formatting, hide, hideOthers, showAll, quit

    // File
    case open, quickOpen, newFile, newFolder, save, closeFile, closeWindow

    case copyPath, copyRelativePath, copyFileName, copyPathAndLine, openInTerminal, openInTerminalApp, revealInFinder

    // Edit
    case undo, redo, cut, copy, paste, selectAll

    case find, findNext, findPrevious, searchInFolder, replace, toggleComment
    case moveLineUp, moveLineDown, duplicateLine, addCursorAbove, addCursorBelow, selectNext, selectEvery

    // Go
    case back, forward, nextRecent, previousRecent, goToLine, goToDefinition

    // View
    case toggleTree, toggleAgent, hideClaude, toggleLooks, focusCode, toggleTerminal, sideBySide
    case hideTree, hideAgent, hideLooks, hideTerminal, oneFile

    case fold, unfold, foldAll, unfoldAll, biggerText, smallerText, normalText, fullScreen

    // Run
    case run, stop, newTerminal

    // Source Control
    case showSource, hideSource, pull, push, sourceInPane

    // Window
    case minimize, zoom

    // Help
    case shortcuts

    /// What shows something, and what hides it again. Command and a letter shows it, the same with Shift hides it, and the
    /// menus have only the one that does something now.
    public static let pairs: [(on: Command, off: Command)] = [
        (.toggleTree, .hideTree), (.toggleTerminal, .hideTerminal), (.toggleAgent, .hideAgent), (.toggleLooks, .hideLooks),
        (.showSource, .hideSource), (.sideBySide, .oneFile),
    ]

    /// Commands that macOS carries out itself, for whatever has the focus.
    public var systemAction: String? {
        switch self {
        case .about: "orderFrontStandardAboutPanel:"
        case .hide: "hide:"
        case .hideOthers: "hideOtherApplications:"
        case .showAll: "unhideAllApplications:"
        case .quit: "terminate:"
        case .closeWindow: "performClose:"
        case .undo: "undo:"
        case .redo: "redo:"
        case .cut: "cut:"
        case .copy: "copy:"
        case .paste: "paste:"
        case .selectAll: "selectAll:"
        case .fullScreen: "toggleFullScreen:"
        case .minimize: "performMiniaturize:"
        case .zoom: "performZoom:"
        default: nil
        }
    }

    /// What only makes sense while the code has the focus. Elsewhere the same keys may do something else.
    public var needsCode: Bool {
        switch self {
        case .moveLineUp, .moveLineDown, .duplicateLine, .addCursorAbove, .addCursorBelow, .selectNext, .selectEvery,
             .fold, .unfold: true
        default: false
        }
    }
}
