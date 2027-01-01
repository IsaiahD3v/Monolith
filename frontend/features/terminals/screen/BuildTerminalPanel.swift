import AppKit
import MonolithKit

/// Puts the parts of the panel together.
extension TerminalPanelViewController {
    func buildView() {
        tabRow.orientation = .horizontal
        tabRow.spacing = 4
        tabRow.translatesAutoresizingMaskIntoConstraints = false
        tabScroll.drawsBackground = false
        tabScroll.hasHorizontalScroller = false
        tabScroll.hasVerticalScroller = false
        tabScroll.verticalScrollElasticity = .none
        tabScroll.documentView = tabRow

        let addButton = barButton(NSButton(), "plus", "New terminal", #selector(addClicked))
        barButton(pinButton, "pin", "Keep the terminal open", #selector(pinClicked))
        let hideButton = barButton(NSButton(), "chevron.down", "Hide the terminal", #selector(hideClicked))

        let line = NSBox()
        line.boxType = .separator

        let content = NSView()
        for part in [tabScroll, addButton, pinButton, hideButton, line, host] {
            part.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(part)
        }
        // The + follows the last tab, until the row is full. Weaker than the panes' sizes (250), or the tabs
        // would keep the window wide.
        let hug = tabScroll.widthAnchor.constraint(equalTo: tabRow.widthAnchor)
        hug.priority = NSLayoutConstraint.Priority(240)
        NSLayoutConstraint.activate([
            tabScroll.topAnchor.constraint(equalTo: content.topAnchor, constant: 4),
            tabScroll.heightAnchor.constraint(equalToConstant: 22),
            tabScroll.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 12),
            hug,
            tabRow.topAnchor.constraint(equalTo: tabScroll.contentView.topAnchor),
            tabRow.leadingAnchor.constraint(equalTo: tabScroll.contentView.leadingAnchor),
            tabRow.heightAnchor.constraint(equalToConstant: 22),

            addButton.leadingAnchor.constraint(equalTo: tabScroll.trailingAnchor, constant: 4),
            addButton.centerYAnchor.constraint(equalTo: tabScroll.centerYAnchor),
            pinButton.leadingAnchor.constraint(greaterThanOrEqualTo: addButton.trailingAnchor, constant: 12),
            pinButton.centerYAnchor.constraint(equalTo: tabScroll.centerYAnchor),
            hideButton.leadingAnchor.constraint(equalTo: pinButton.trailingAnchor, constant: 4),
            hideButton.centerYAnchor.constraint(equalTo: tabScroll.centerYAnchor),
            hideButton.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),

            line.topAnchor.constraint(equalTo: tabScroll.bottomAnchor, constant: 4),
            line.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            line.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            line.heightAnchor.constraint(equalToConstant: 1),
            host.topAnchor.constraint(equalTo: line.bottomAnchor),
            host.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            host.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            host.bottomAnchor.constraint(equalTo: content.bottomAnchor),
        ])
        view = content
        showPin()
    }

    @discardableResult
    private func barButton(_ button: NSButton, _ symbol: String, _ label: String, _ action: Selector) -> NSButton {
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)
        button.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 12, weight: .regular)
        button.isBordered = false
        button.contentTintColor = .secondaryLabelColor
        button.toolTip = label
        button.target = self
        button.action = action
        button.widthAnchor.constraint(equalToConstant: 24).isActive = true
        button.heightAnchor.constraint(equalToConstant: 22).isActive = true
        return button
    }

    func showPin() {
        let label = isPinned ? "Hide the terminal when the code is clicked" : "Keep the terminal open"
        pinButton.image = NSImage(systemSymbolName: isPinned ? "pin.fill" : "pin", accessibilityDescription: label)
        pinButton.contentTintColor = isPinned ? Theme.accent : .secondaryLabelColor
        pinButton.toolTip = label
    }

    @objc private func addClicked() { openShell() }
    @objc private func pinClicked() { isPinned.toggle() }

    @objc private func hideClicked() {
        panel.hide()
        update()
    }
}
