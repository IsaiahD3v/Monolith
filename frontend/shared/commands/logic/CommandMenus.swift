import Foundation

/// Which menu a command is in, and what the path offers.
extension Command {
    public enum Menu: String, CaseIterable, Sendable {
        case monolith = "Monolith", file = "File", edit = "Edit", view = "View", go = "Go", run = "Run", source = "Source Control", window = "Window", help = "Help"
    }

    /// The menu bar. `nil` is a separator.
    public static let menus: [(menu: Menu, items: [Command?])] = [
        (.monolith, [.about, nil, .settings, .formatting, nil, .hide, .hideOthers, .showAll, nil, .quit]),
        (.file, [.newFile, .newFolder, nil, .open, .quickOpen, nil, .save, nil, .closeFile, .closeWindow, nil,
                 .copyPath, .copyRelativePath, .copyFileName, .copyPathAndLine, .openInTerminal, .openInTerminalApp, .revealInFinder]),
        (.edit, [.undo, .redo, nil, .cut, .copy, .paste, .selectAll, nil, .toggleComment, nil,
                 .find, .findNext, .findPrevious, .replace, .searchInFolder,
                 .moveLineUp, .moveLineDown, .duplicateLine,
                 .selectNext, .selectEvery, .addCursorAbove, .addCursorBelow]),
        (.view, [.toggleTree, .hideTree, .toggleTerminal, .hideTerminal, .toggleAgent, .hideAgent, .toggleLooks, .hideLooks, nil,
                 .sideBySide, .oneFile, nil,
                 .biggerText, .smallerText, .normalText, .fold, .unfold, .foldAll, .unfoldAll, nil,
                 .hideClaude, nil, .fullScreen]),
        (.go, [.focusCode, nil, .back, .forward, nil, .nextRecent, .previousRecent, nil, .goToLine, .goToDefinition]),
        (.run, [.run, .stop, nil, .newTerminal]),
        (.source, [.showSource, .hideSource, nil, .pull, .push, nil, .sourceInPane]),
        (.window, [.minimize, .zoom]),
        (.help, [.shortcuts]),
    ]

    /// Commands that belong together have a menu of their own inside their menu, where the first of them would be.
    public static let submenus: [(title: String, commands: [Command])] = [
        ("Path", [.copyPath, .copyRelativePath, .copyFileName, .copyPathAndLine, .openInTerminal, .openInTerminalApp, .revealInFinder]),
        ("Find", [.find, .findNext, .findPrevious, .replace, .searchInFolder]),
        ("Lines", [.moveLineUp, .moveLineDown, .duplicateLine]),
        ("Cursors", [.selectNext, .selectEvery, .addCursorAbove, .addCursorBelow]),
        ("Text Size", [.biggerText, .smallerText, .normalText]),
        ("Folding", [.fold, .unfold, .foldAll, .unfoldAll]),
    ]

    /// What hovering over the path offers.
    public static let pathActions: [Command?] = [
        .copyPath, .copyRelativePath, .copyFileName, .copyPathAndLine, nil,
        .openInTerminal, .openInTerminalApp, .revealInFinder,
    ]
}
