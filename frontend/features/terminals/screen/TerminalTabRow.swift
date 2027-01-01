import AppKit
import MonolithKit

/// The row of tabs.
extension TerminalPanelViewController {
    private func select(_ id: Int) {
        panel.select(id)
        update()
        host.focus()
    }

    /// Makes the views follow the model.
    func update() {
        if panel.isVisible != wasVisible {
            wasVisible = panel.isVisible
            onWantsVisible?(wasVisible)
        }
        // Also while the panel is hidden: it is still in sight for as long as it slides out.
        host.show(panel.selectedID.flatMap { sessions[$0] })
        showTabs()
        onStateChanged?()
    }

    func showTabs() {
        guard isViewLoaded else { return }
        for (id, tabView) in tabViews where !panel.tabs.contains(where: { $0.id == id }) {
            tabView.removeFromSuperview()
            tabViews[id] = nil
        }
        for tab in panel.tabs {
            let tabView = tabViews[tab.id] ?? addTabView(tab.id)
            tabView.show(tab, selected: tab.id == panel.selectedID)
        }
    }

    private func addTabView(_ id: Int) -> TerminalTabView {
        let tabView = TerminalTabView()
        tabView.onSelect = { [weak self] in self?.select(id) }
        tabView.onClose = { [weak self] in self?.close(id) }
        tabView.onRename = { [weak self, weak tabView] name in
            guard let self else { return }
            if let name { panel.rename(id, to: name) }
            showTabs()
            // Not when the focus went on to something else by a click.
            let focused = view.window?.firstResponder as? NSView
            if focused == nil || focused === view.window?.contentView || tabView.map({ focused?.isDescendant(of: $0) == true }) == true {
                host.focus()
            }
        }
        tabViews[id] = tabView
        tabRow.addArrangedSubview(tabView)
        tabRow.layoutSubtreeIfNeeded()
        tabView.scrollToVisible(tabView.bounds)
        return tabView
    }
}
