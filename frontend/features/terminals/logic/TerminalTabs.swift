import Foundation

/// Adds, selects and closes tabs.
extension TerminalPanelModel {
    /// Shows a new shell.
    @discardableResult
    public mutating func addShell(place: String? = nil) -> Int {
        var tab = TerminalTab(id: nextID, kind: .shell, run: "")
        tab.number = freeNumber()
        tab.place = place
        return append(tab)
    }

    /// Shows a run, in the tab of an earlier run of the same file if that one has ended.
    public mutating func addRun(title: String) -> (id: Int, reused: Bool) {
        if let index = tabs.firstIndex(where: { $0.kind == .run && $0.run == title && !$0.isRunning }) {
            tabs[index].end = nil
            selectedID = tabs[index].id
            show()
            return (tabs[index].id, true)
        }
        return (append(TerminalTab(id: nextID, kind: .run, run: title)), false)
    }

    private mutating func append(_ tab: TerminalTab) -> Int {
        nextID += 1
        tabs.append(tab)
        selectedID = tab.id
        nameTabs()
        show()
        return tab.id
    }

    public mutating func select(_ id: Int) {
        guard tabs.contains(where: { $0.id == id }) else { return }
        selectedID = id
        clearActivity()
    }

    /// Removes a tab and selects its neighbour. The panel hides with its last tab.
    public mutating func close(_ id: Int) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs.remove(at: index)
        nameTabs()
        if selectedID == id {
            selectedID = tabs.isEmpty ? nil : tabs[min(index, tabs.count - 1)].id
            clearActivity()
        }
        if tabs.isEmpty { hide() }
    }

    /// Output came in. Returns true if the tab row has to be drawn again.
    public mutating func output(in id: Int) -> Bool {
        guard let index = tabs.firstIndex(where: { $0.id == id }), !tabs[index].hasActivity,
              !(isVisible && selectedID == id) else { return false }
        tabs[index].hasActivity = true
        return true
    }

    public mutating func ended(_ id: Int, _ end: TerminalEnd) {
        guard let index = tabs.firstIndex(where: { $0.id == id }), tabs[index].isRunning else { return }
        tabs[index].end = end
        tabs[index].program = nil
        nameTabs()
    }

    mutating func clearActivity() {
        guard isVisible, let index = tabs.firstIndex(where: { $0.id == selectedID }) else { return }
        tabs[index].hasActivity = false
    }
}
