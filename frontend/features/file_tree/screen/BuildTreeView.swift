import AppKit
import MonolithKit

/// Puts the parts of the pane together.
extension FileTreeViewController {
    private func buildEmptyState() {
        let icon = NSImageView()
        icon.image = NSImage(systemSymbolName: "folder", accessibilityDescription: nil)
        icon.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 32, weight: .light)
        icon.contentTintColor = .tertiaryLabelColor
        let text = NSTextField(labelWithString: "No folder open")
        text.font = .systemFont(ofSize: 12)
        text.textColor = .secondaryLabelColor
        let button = NSButton(title: "Open Folder…", target: self, action: #selector(openFolderClicked))
        button.bezelStyle = .rounded
        emptyState.orientation = .vertical
        emptyState.spacing = 8
        for part in [icon, text, button] as [NSView] { emptyState.addArrangedSubview(part) }
    }

    @objc private func openFolderClicked() {
        let dialog = NSOpenPanel()
        dialog.canChooseDirectories = true
        dialog.canChooseFiles = false
        dialog.prompt = "Open"
        guard dialog.runModal() == .OK, let url = dialog.url else { return }
        Task {
            do { try await model.openFolder(url.path) } catch { model.present(error: error) }
        }
    }

    func buildView() {
        titleLabel.font = .systemFont(ofSize: 11, weight: .medium)
        titleLabel.textColor = Theme.quiet
        titleLabel.alignment = .center
        titleLabel.lineBreakMode = .byTruncatingMiddle
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let line = NSBox()
        line.boxType = .separator

        let column = NSTableColumn(identifier: TreeCellView.id)
        column.resizingMask = .autoresizingMask
        outline.addTableColumn(column)
        outline.outlineTableColumn = column
        outline.columnAutoresizingStyle = .firstColumnOnlyAutoresizingStyle
        outline.headerView = nil
        outline.style = .sourceList
        outline.backgroundColor = .clear
        outline.rowSizeStyle = .custom
        outline.rowHeight = 24
        outline.indentationPerLevel = TreeIndent.step
        outline.autoresizesOutlineColumn = false
        outline.allowsMultipleSelection = true
        outline.focusRingType = .none
        outline.setAccessibilityLabel("Files")
        outline.dataSource = self
        outline.delegate = self
        outline.target = self
        outline.action = #selector(clicked)
        outline.onRename = { [weak self] in self?.renameSelected() }
        outline.onOpen = { [weak self] in self?.openSelected() }
        outline.onTrash = { [weak self] in self?.trashSelected() }
        outline.registerForDraggedTypes([.fileURL])
        outline.setDraggingSourceOperationMask([.move, .copy], forLocal: true) // copy: onto the code, where it opens
        outline.setDraggingSourceOperationMask(.copy, forLocal: false)
        let menu = NSMenu()
        menu.delegate = self
        outline.menu = menu

        scroll.documentView = outline
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true

        message.font = .systemFont(ofSize: 11)
        message.textColor = .secondaryLabelColor
        message.isHidden = true

        buildEmptyState()

        let content = NSView()
        for part in [titleLabel, line, scroll, message, emptyState] {
            part.translatesAutoresizingMaskIntoConstraints = false
            content.addSubview(part)
        }
        scrollToBottom = scroll.bottomAnchor.constraint(equalTo: content.bottomAnchor)
        scrollToMessage = scroll.bottomAnchor.constraint(equalTo: message.topAnchor, constant: -8)
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: content.safeAreaLayoutGuide.topAnchor, constant: 8),
            titleLabel.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),
            titleLabel.heightAnchor.constraint(equalToConstant: 14), // whole points, or the line would be drawn twice as thick
            line.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            line.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 12),
            line.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),
            line.heightAnchor.constraint(equalToConstant: 1),
            scroll.topAnchor.constraint(equalTo: line.bottomAnchor, constant: 4),
            scroll.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            message.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 12),
            message.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),
            message.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -8),
            emptyState.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            emptyState.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            emptyState.leadingAnchor.constraint(greaterThanOrEqualTo: content.leadingAnchor, constant: 12),
        ])
        view = content
        showRoot()
    }
}
