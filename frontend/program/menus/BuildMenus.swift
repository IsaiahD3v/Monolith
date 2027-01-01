import AppKit
import MonolithKit

/// Builds the menu bar from `Command.menus`.
@MainActor
enum Menus {
    /// `target` gets `action` for each command that macOS doesn't carry out itself. The command is the
    /// item's `representedObject`. `filled` fills Open Recent, Autosave and Coding Agent when they open.
    static func build(target: AnyObject, action: Selector, filled: NSMenuDelegate) -> NSMenu {
        let bar = NSMenu()
        for (menu, commands) in Command.menus {
            let whole = NSMenu(title: menu.rawValue)
            for command in commands {
                guard let command else {
                    whole.addItem(.separator())
                    continue
                }
                let submenu = place(of: command, in: whole)
                let item = NSMenuItem(title: command.title, action: action, keyEquivalent: command.shortcut?.key ?? "")
                item.keyEquivalentModifierMask = modifiers(command.shortcut)
                item.representedObject = command
                if let system = command.systemAction {
                    item.action = Selector(system)
                } else {
                    item.target = target
                }
                if Command.pairs.contains(where: { $0 == command || $1 == command }) { item.allowsKeyEquivalentWhenHidden = true }
                submenu.addItem(item)
                if command == .biggerText { submenu.addItem(plainPlus(like: item)) }
                if command == .save { submenu.addItem(holder(MainWindowController.autosaveMenuTitle, filled)) }
                if command == .open { submenu.addItem(holder("Open Recent", filled)) }
            }
            if menu == .window {
                whole.addItem(.separator())
                whole.addItem(holder(MainWindowController.agentMenuTitle, filled))
            }
            let holder = NSMenuItem(title: menu.rawValue, action: nil, keyEquivalent: "")
            holder.submenu = whole
            bar.addItem(holder)
            if menu == .window { NSApplication.shared.windowsMenu = whole }
            if menu == .help { NSApplication.shared.helpMenu = whole } // with macOS's field that finds any command
        }
        return bar
    }

    /// The menu itself, or the one inside it that the command belongs to. The first command in there makes it.
    private static func place(of command: Command, in menu: NSMenu) -> NSMenu {
        guard let group = Command.submenus.first(where: { $0.commands.contains(command) }) else { return menu }
        if let there = menu.item(withTitle: group.title)?.submenu { return there }
        let inner = NSMenu(title: group.title), item = NSMenuItem(title: group.title, action: nil, keyEquivalent: "")
        item.submenu = inner
        menu.addItem(item)
        return inner
    }

    /// An item whose menu is made when it opens.
    private static func holder(_ title: String, _ delegate: NSMenuDelegate) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu = NSMenu(title: title)
        menu.autoenablesItems = false
        menu.delegate = delegate
        item.submenu = menu
        return item
    }

    private static func modifiers(_ shortcut: Command.Shortcut?) -> NSEvent.ModifierFlags {
        guard let shortcut else { return [] }
        var flags: NSEvent.ModifierFlags = []
        if shortcut.command { flags.insert(.command) }
        if shortcut.shift { flags.insert(.shift) }
        if shortcut.option { flags.insert(.option) }
        if shortcut.control { flags.insert(.control) }
        return flags
    }

    /// Cmd-= does the same as Cmd-+, so nobody has to hold Shift.
    private static func plainPlus(like item: NSMenuItem) -> NSMenuItem {
        let twin = NSMenuItem(title: item.title, action: item.action, keyEquivalent: "=")
        twin.keyEquivalentModifierMask = [.command]
        twin.representedObject = item.representedObject
        twin.target = item.target
        twin.isHidden = true
        twin.allowsKeyEquivalentWhenHidden = true
        return twin
    }
}
