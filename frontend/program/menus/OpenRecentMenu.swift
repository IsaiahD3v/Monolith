// The menu of folders and files opened lately.

import AppKit
import MonolithKit

/// File > Open Recent: the last folders. macOS keeps the list, and shows it in the Dock's menu too.
extension MainWindowController: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if menu.title == Self.agentMenuTitle { return fillAgentMenu(menu) }
        if menu.title == Self.autosaveMenuTitle { return fillAutosaveMenu(menu) }
        let folders = NSDocumentController.shared.recentDocumentURLs
        for folder in folders {
            let item = NSMenuItem(title: Paths.short(folder.path), action: #selector(openRecent(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = folder
            menu.addItem(item)
        }
        if !folders.isEmpty { menu.addItem(.separator()) }
        let clear = NSMenuItem(title: "Clear Menu", action: #selector(NSDocumentController.clearRecentDocuments(_:)), keyEquivalent: "")
        clear.target = NSDocumentController.shared
        clear.isEnabled = !folders.isEmpty
        menu.addItem(clear)
    }

    /// There are no shortcuts in it, so macOS needn't fill it for every key pressed with Command.
    func menuHasKeyEquivalent(_ menu: NSMenu, for event: NSEvent, target: AutoreleasingUnsafeMutablePointer<AnyObject?>,
                              action: UnsafeMutablePointer<Selector?>) -> Bool { false }

    @objc private func openRecent(_ sender: NSMenuItem) {
        if let folder = sender.representedObject as? URL { open([folder]) }
    }
}

/// File > Autosave: how often unsaved text is written.
extension MainWindowController {
    static let autosaveMenuTitle = "Autosave"

    func fillAutosaveMenu(_ menu: NSMenu) {
        for seconds in MonolithSettings.autosaveTimes {
            if seconds == 0 { menu.addItem(.separator()) }
            let title = seconds == 0 ? "Never" : seconds == 1 ? "Every Second" : "Every \(seconds) Seconds"
            let item = NSMenuItem(title: title, action: #selector(chooseAutosave(_:)), keyEquivalent: "")
            item.target = self
            item.tag = seconds
            item.state = seconds == model.settings.autosave ? .on : .off
            menu.addItem(item)
        }
    }

    @objc private func chooseAutosave(_ sender: NSMenuItem) { model.settings.autosave = sender.tag }
}
