import AppKit
import MonolithKit

/// Which commands can be used right now, and which have a tick.
extension MainWindowController: NSMenuItemValidation {
    /// Whether what a command of `Command.pairs` shows is there. Nil for all others.
    func isOn(_ command: Command) -> Bool? {
        switch command {
        case .toggleAgent: split.isVisible(.agent)
        case .toggleLooks: split.isVisible(.looks)
        case .toggleTree: split.isVisible(.tree)
        case .toggleTerminal: split.isVisible(.terminal)
        case .showSource: split.isVisible(.source) || source.isWindowOpen
        case .sideBySide: editor.isSideBySide
        default: nil
        }
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        guard let command = menuItem.representedObject as? Command else { return true }
        if command.needsCode { return editor.hasFocusInCode }
        if let pair = Command.pairs.first(where: { $0.on == command || $0.off == command }) {
            let isAway = pair.on == .toggleAgent && model.settings.looks.hidesAgent
            menuItem.isHidden = isAway || (isOn(pair.on) == true) != (command == pair.off)
            if isAway { return false }
        }
        switch command {
        case .hideClaude: menuItem.state = model.settings.looks.hidesAgent ? .on : .off
        case .sourceInPane: menuItem.state = model.settings.sourceInPane ? .on : .off
        case .closeFile: menuItem.title = window?.isKeyWindow == true && hasFocus(.terminal) ? "Close Terminal" : command.title
        default: break
        }
        switch command {
        case .run: return run.isUseful && !run.isRunning
        case .stop: return run.isRunning
        case .quickOpen: return model.rootPath != nil || !editor.otherPaths.isEmpty
        case .pull, .push: return model.rootPath != nil && !source.store.isBusy
        case .searchInFolder, .newFolder: return model.rootPath != nil
        case .save, .copyPath, .copyRelativePath, .copyFileName, .copyPathAndLine: return editor.currentPath != nil
        case .openInTerminal, .openInTerminalApp, .revealInFinder: return placePath != nil
        case .replace: return editor.hasTextOpen || model.rootPath != nil
        case .sideBySide: return editor.isSideBySide || editor.hasTextOpen && !editor.otherPaths.isEmpty
        case .back: return editor.jumps.canGoBack
        case .forward: return editor.jumps.canGoForward
        case .nextRecent, .previousRecent: return !editor.otherPaths.isEmpty
        case .foldAll, .unfoldAll: return editor.hasTextOpen
        case .find, .findNext, .findPrevious, .goToLine, .goToDefinition, .toggleComment: return editor.hasTextOpen
        default: return true
        }
    }
}
