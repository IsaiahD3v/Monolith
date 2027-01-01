// The menu of coding agents.

import AppKit
import MonolithKit

/// Window > Coding Agent: Claude Code and all the others, and the user's own command.
extension MainWindowController {
    static let agentMenuTitle = "Coding Agent"

    func fillAgentMenu(_ menu: NSMenu) {
        if agent.agents.isEmpty { agent.look() }
        for known in agent.agents {
            let item = add(AgentChoice(known), known.installed ? known.name : "\(known.name) (not installed)", to: menu)
            item.state = known.name == agent.currentName ? .on : .off
        }
        if !agent.agents.isEmpty { menu.addItem(.separator()) }
        if let own = try? AgentChoice(custom: model.settings.customAgentCommand) {
            let item = add(own, "Your Own: \(own.name)", to: menu)
            item.state = own.name == agent.currentName ? .on : .off
        }
        let item = NSMenuItem(title: "Set Your Own Command…", action: #selector(menuCommand(_:)), keyEquivalent: "")
        item.representedObject = Command.settings
        item.target = self
        menu.addItem(item)
    }

    /// Hidden menus have no shortcuts either.
    func hideAgentMenus() {
        let hides = model.settings.looks.hidesAgent
        for menu in NSApplication.shared.mainMenu?.items.compactMap(\.submenu) ?? [] {
            for item in menu.items where item.representedObject as? Command == .toggleAgent || item.representedObject as? Command == .hideAgent || item.title == Self.agentMenuTitle && item.hasSubmenu {
                // Of the two that show and hide the pane only one is there, see EnableCommands.swift.
                if item.representedObject is Command { _ = validateMenuItem(item) } else { item.isHidden = hides }
            }
        }
    }

    private func add(_ choice: AgentChoice, _ title: String, to menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: #selector(chooseAgent(_:)), keyEquivalent: "")
        item.representedObject = choice
        item.target = self
        menu.addItem(item)
        return item
    }

    @objc private func chooseAgent(_ sender: NSMenuItem) {
        guard let choice = sender.representedObject as? AgentChoice else { return }
        if welcomeWindow != nil { goOn() }
        showAgentPane()
        agent.choose(choice)
    }
}
