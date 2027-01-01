import AppKit
import MonolithKit

/// What each command does. Every menu, shortcut and button ends up here.
extension MainWindowController {
    @objc func menuCommand(_ sender: NSMenuItem) {
        guard let command = sender.representedObject as? Command else { return }
        // What shows something doesn't hide it: that is what the same keys with Shift are for. ⌘J still goes to the terminal.
        if isOn(command) == true, command != .toggleTerminal || hasFocus(.terminal) { return }
        perform(command)
    }

    func perform(_ command: Command) {
        leaveWelcome(for: command)
        switch command {
        case .settings: settingsWindow.show()
        case .formatting: formattingWindow.show()
        case .shortcuts: shortcutsWindow.show()
        case .open: showOpenPanel()
        case .quickOpen: editor.quickOpen()
        case .newFile, .newFolder:
            guard model.rootPath != nil else {
                if command == .newFile { newFileAnywhere() }
                return
            }
            setVisible(.tree, true)
            if command == .newFile { tree.newFile() } else { tree.newFolder() }
        case .save: editor.saveCurrent()
        case .closeFile:
            let key = NSApplication.shared.keyWindow
            if key !== window {
                key?.performClose(nil) // Settings, or none: the window may be in the Dock
            } else if hasFocus(.terminal) {
                terminal.closeSelected()
            } else if hasFocus(.agent) {
                NSSound.beep()
            } else if editor.currentPath != nil {
                editor.closeCurrent()
            } else {
                window?.performClose(nil)
            }

        case .copyPath: copy(editor.currentPath)
        case .copyRelativePath: copy(editor.currentPath.map { Paths.relative($0, to: model.rootPath) })
        case .copyFileName: copy(editor.currentPath.map(Paths.name))
        case .copyPathAndLine: copy(editor.currentPath.map { "\($0):\(editor.currentLine)" })
        case .openInTerminal: terminal.openShell(cwd: placeFolder)
        case .openInTerminalApp: openTerminalApp()
        case .revealInFinder:
            if let placePath { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: placePath)]) }

        case .find: editor.showFind()
        case .findNext: editor.findNext()
        case .findPrevious: editor.findPrevious()
        case .searchInFolder: editor.searchInFolder()
        case .goToLine: editor.goToLine()
        case .goToDefinition: editor.goToDefinition()
        case .toggleComment: editor.toggleComment()
        case .replace: editor.showReplace()
        case .moveLineUp, .moveLineDown, .duplicateLine, .addCursorAbove, .addCursorBelow, .selectNext, .selectEvery,
             .fold, .unfold, .foldAll, .unfoldAll: editor.perform(command)
        case .back: editor.goBack()
        case .forward: editor.goForward()
        case .nextRecent: editor.nextRecent(backwards: false)
        case .previousRecent: editor.nextRecent(backwards: true)
        case .sideBySide: editor.toggleSideBySide()
        case .oneFile: if editor.isSideBySide { editor.toggleSideBySide() }

        case .toggleAgent: toggle(.agent)
        case .hideClaude: model.settings.looks.hidesAgent.toggle()
        case .toggleTree: toggle(.tree)
        case .toggleLooks: toggle(.looks)
        case .hideAgent: if isOn(.toggleAgent) == true { toggle(.agent) }
        case .hideTree: if isOn(.toggleTree) == true { toggle(.tree) }
        case .hideLooks: if isOn(.toggleLooks) == true { toggle(.looks) }
        case .hideTerminal: if isOn(.toggleTerminal) == true { toggle(.terminal) }
        case .focusCode: editor.focusEditor()
        case .toggleTerminal: terminal.handleTerminalKey()
        case .biggerText: model.settings.textSize += 1
        case .smallerText: model.settings.textSize -= 1
        case .normalText:
            model.settings.textSize = MonolithSettings.normalTextSize
            if !editor.isSideBySide { model.settings.zoom = 1 } // the page that comes back keeps its own

        case .run: startRun()
        case .stop: terminal.stopCurrentRun()
        case .newTerminal: terminal.openShell()

        case .showSource: toggle(.source)
        case .hideSource: if isOn(.showSource) == true { toggle(.source) }
        case .pull, .push:
            showSource()
            source.store.sync(command == .pull ? .pull : .push)
        case .sourceInPane: moveSource(toPane: !model.settings.sourceInPane)

        case .about, .hide, .hideOthers, .showAll, .quit, .closeWindow, .undo, .redo, .cut, .copy, .paste, .selectAll,
             .fullScreen, .minimize, .zoom:
            break // macOS does these, see Command.systemAction
        }
    }
}
