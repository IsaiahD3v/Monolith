import AppKit
import MonolithKit

/// The one small panel for finding something by typing: a field and, below it, a list. Arrow keys move in the
/// list, Return chooses, Escape or a click elsewhere closes it.
@MainActor
final class PickerPanel: NSPanel {
    struct Row {
        let text: String
        /// The parts of `text` that match, in UTF-16 units.
        var matches: [NSRange] = []
        /// Grey, after the text.
        var detail = ""
        let choose: () -> Void
    }

    /// The text in the field changed.
    var onText: ((String) -> Void)?

    /// Return. True: it has been dealt with, and no row is chosen.
    var onReturn: ((String) -> Bool)?

    private static let rowHeight: CGFloat = 28
    private static let fieldHeight: CGFloat = 52
    let field = NSTextField()
    let table = NSTableView()
    private let scroll = NSScrollView()
    private let note = NSTextField(labelWithString: "")
    var rows: [Row] = []
    private var isOpen = false
    private var fade: Motion?

    init(placeholder: String, width: CGFloat) {
        super.init(contentRect: NSRect(x: 0, y: 0, width: width, height: Self.fieldHeight),
                   styleMask: [.titled, .fullSizeContentView], backing: .buffered, defer: true)
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isReleasedWhenClosed = false
        isMovable = false
        animationBehavior = .none

        let back = NSVisualEffectView()
        back.material = .popover
        back.state = .active
        contentView = back
        if Theme.looks.reducedTransparency { back.addSolidBackground { Theme.paneBackground } }

        field.placeholderString = placeholder
        field.font = .systemFont(ofSize: 17)
        field.isBezeled = false
        field.isBordered = false
        field.drawsBackground = false
        field.focusRingType = .none
        field.usesSingleLineMode = true
        field.lineBreakMode = .byTruncatingHead
        field.delegate = self
        field.setAccessibilityLabel(placeholder)

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("row"))
        table.addTableColumn(column)
        table.headerView = nil
        table.rowHeight = Self.rowHeight
        table.intercellSpacing = NSSize(width: 0, height: 0)
        table.style = .inset
        table.backgroundColor = .clear
        table.refusesFirstResponder = true
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.action = #selector(clicked)
        scroll.documentView = table
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true

        note.font = .systemFont(ofSize: 12)
        note.textColor = .secondaryLabelColor
        note.lineBreakMode = .byTruncatingTail
        note.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        for view in [field, scroll, note] {
            view.translatesAutoresizingMaskIntoConstraints = false
            back.addSubview(view)
        }
        NSLayoutConstraint.activate([
            field.leadingAnchor.constraint(equalTo: back.leadingAnchor, constant: 16),
            field.trailingAnchor.constraint(equalTo: back.trailingAnchor, constant: -16),
            field.centerYAnchor.constraint(equalTo: back.topAnchor, constant: Self.fieldHeight / 2),
            scroll.leadingAnchor.constraint(equalTo: back.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: back.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: back.topAnchor, constant: Self.fieldHeight),
            scroll.bottomAnchor.constraint(equalTo: back.bottomAnchor),
            note.leadingAnchor.constraint(equalTo: field.leadingAnchor),
            note.trailingAnchor.constraint(equalTo: field.trailingAnchor),
            note.topAnchor.constraint(equalTo: back.topAnchor, constant: Self.fieldHeight),
        ])
        note.isHidden = true
    }

    // A panel with a hidden title bar still has to take the keyboard.
    override var canBecomeKey: Bool { true }

    /// Opens over the upper part of `window`.
    func open(over window: NSWindow, text: String = "") {
        isOpen = true
        field.stringValue = text
        let area = window.frame
        setFrameTopLeftPoint(NSPoint(x: area.midX - frame.width / 2, y: area.maxY - min(140, area.height / 5)))
        window.addChildWindow(self, ordered: .above)
        makeKeyAndOrderFront(nil)
        makeFirstResponder(field)
        fade?.cancel()
        fade = Motion.run(on: contentView ?? NSView(), seconds: 0.2) { [weak self] part in self?.alphaValue = part }
        onText?(text)
    }

    /// `message` stands in for the list when there are no rows.
    func show(_ rows: [Row], message: String = "") {
        self.rows = rows
        table.reloadData()
        if !rows.isEmpty {
            table.selectRowIndexes(IndexSet(integer: 0), byExtendingSelection: false)
            table.scrollRowToVisible(0)
        }
        note.stringValue = message
        note.isHidden = !rows.isEmpty || message.isEmpty
        scroll.isHidden = rows.isEmpty
        table.sizeLastColumnToFit()

        var height = Self.fieldHeight
        if !rows.isEmpty { height += CGFloat(min(rows.count, 12)) * Self.rowHeight + 20 } else if !message.isEmpty { height += 32 }
        let top = frame.maxY
        setFrame(NSRect(x: frame.minX, y: top - height, width: frame.width, height: height), display: true)
    }

    override func resignKey() {
        super.resignKey()
        dismiss()
    }

    func dismiss() {
        guard isOpen else { return }
        isOpen = false // going away takes the keyboard, which comes back here
        let window = parent
        onText = nil
        onReturn = nil
        // The code has the keyboard at once, while the panel fades.
        if isKeyWindow { window?.makeKey() }
        fade?.cancel()
        fade = Motion.run(on: contentView ?? NSView(), seconds: 0.15, { [weak self] part in self?.alphaValue = 1 - part }, done: { [weak self] in
            guard let self, !isOpen else { return }
            window?.removeChildWindow(self)
            orderOut(nil)
            rows = []
            if NSApplication.shared.keyWindow == nil { window?.makeKey() }
        })
    }

    func choose(_ index: Int) {
        guard rows.indices.contains(index) else { return }
        let action = rows[index].choose
        dismiss()
        action()
    }

    @objc private func clicked() { choose(table.clickedRow) }
}
