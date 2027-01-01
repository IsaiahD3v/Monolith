import Foundation

/// The keys of each command.
extension Command {
    public struct Shortcut: Hashable, Sendable {
        public let key: String
        public let command, shift, option, control: Bool
        init(_ key: String, command: Bool = true, shift: Bool = false, option: Bool = false, control: Bool = false) {
            self.key = key; self.command = command; self.shift = shift; self.option = option; self.control = control
        }
    }

    public var shortcut: Shortcut? {
        // The arrow keys as AppKit writes them.
        let up = "\u{F700}", down = "\u{F701}", left = "\u{F702}", right = "\u{F703}"
        return switch self {
        case .settings: Shortcut(",")
        case .hide: Shortcut("h")
        case .hideOthers: Shortcut("h", option: true)
        case .quit: Shortcut("q")
        case .open: Shortcut("o")
        case .quickOpen: Shortcut("p")
        case .newFile: Shortcut("n")
        case .newFolder: Shortcut("n", shift: true)
        case .save: Shortcut("s")
        case .closeFile: Shortcut("w")
        case .closeWindow: Shortcut("w", shift: true)
        case .copyPath: Shortcut("c", option: true)
        case .revealInFinder: Shortcut("r", option: true)
        case .undo: Shortcut("z")
        case .redo: Shortcut("z", shift: true)
        case .cut: Shortcut("x")
        case .copy: Shortcut("c")
        case .paste: Shortcut("v")
        case .selectAll: Shortcut("a")
        case .find: Shortcut("f")
        case .findNext: Shortcut("g")
        case .findPrevious: Shortcut("g", shift: true)
        case .searchInFolder: Shortcut("f", shift: true)
        case .replace: Shortcut("f", option: true)
        case .moveLineUp: Shortcut(up, command: false, option: true)
        case .moveLineDown: Shortcut(down, command: false, option: true)
        case .duplicateLine: Shortcut("d", shift: true)
        case .addCursorAbove: Shortcut(up, option: true)
        case .addCursorBelow: Shortcut(down, option: true)
        case .selectNext: Shortcut("d")
        case .selectEvery: Shortcut("l", shift: true)
        case .back: Shortcut(left, control: true)
        case .forward: Shortcut(right, control: true)
        case .nextRecent: Shortcut("\t", command: false, control: true)
        case .previousRecent: Shortcut("\t", command: false, shift: true, control: true)
        case .sideBySide: Shortcut("b") // both
        case .oneFile: Shortcut("b", shift: true)
        case .fold: Shortcut(left, option: true)
        case .unfold: Shortcut(right, option: true)
        case .foldAll: Shortcut(left, shift: true, option: true)
        case .unfoldAll: Shortcut(right, shift: true, option: true)
        case .goToLine: Shortcut("l")
        case .goToDefinition: Shortcut("j", control: true)
        case .toggleComment: Shortcut("/")
        case .toggleTree: Shortcut("t")
        case .hideTree: Shortcut("t", shift: true)
        case .toggleAgent: Shortcut("i") // as in AI
        case .hideAgent: Shortcut("i", shift: true)
        case .toggleLooks: Shortcut("k")
        case .hideLooks: Shortcut("k", shift: true)
        case .showSource: Shortcut("u")
        case .hideSource: Shortcut("u", shift: true)
        case .focusCode: Shortcut("1")
        case .toggleTerminal: Shortcut("j") // Ctrl-` works too, see below
        case .hideTerminal: Shortcut("j", shift: true)
        case .newTerminal: Shortcut("`", command: false, shift: true, control: true)
        case .biggerText: Shortcut("+")
        case .smallerText: Shortcut("-")
        case .normalText: Shortcut("0")
        case .fullScreen: Shortcut("f", control: true)
        case .run: Shortcut("r")
        case .stop: Shortcut(".")
        case .minimize: Shortcut("m")
        case .shortcuts: Shortcut("?")
        case .about, .hideClaude, .formatting, .showAll, .pull, .push, .sourceInPane, .copyRelativePath, .copyFileName, .copyPathAndLine, .openInTerminal, .openInTerminalApp, .zoom: nil
        }
    }

    /// Ctrl-` and Ctrl-Shift-` by key press. As menu shortcuts they depend on the keyboard layout
    /// (on many, ` is a dead key), so the window also looks at the key itself: 50 is the key left of 1.
    public static func terminalKey(keyCode: UInt16, characters: String, command: Bool, shift: Bool, option: Bool, control: Bool) -> Command? {
        guard control, !command, !option else { return nil }
        guard keyCode == 50 || characters == "`" || characters == "~" else { return nil }
        return shift ? .newTerminal : .toggleTerminal
    }
}
