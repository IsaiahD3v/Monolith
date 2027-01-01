import AppKit
import MonolithKit

/// One tab: an activity dot, the name, how the program ended, and a close button. A double click renames it.
@MainActor
final class TerminalTabView: NSView, NSTextFieldDelegate {
    var onSelect: (() -> Void)?
    var onClose: (() -> Void)?
    /// The user is done with the name. Nil: they want none of it.
    var onRename: ((String?) -> Void)?

    private let dot = NSView()
    private let title = NSTextField(labelWithString: "")
    private let end = NSTextField(labelWithString: "")
    private let closeButton = NSButton()
    private var shown: TerminalTab?
    private var isSelected = false
    private(set) var isTyping = false
    private var typingWidth: NSLayoutConstraint?

    init() {
        super.init(frame: .zero)
        wantsLayer = true

        dot.wantsLayer = true
        dot.layer?.cornerRadius = 3
        title.font = .systemFont(ofSize: 11, weight: .medium)
        title.lineBreakMode = .byTruncatingMiddle
        // Stronger than the wish of the row to fit: many tabs scroll instead of shrinking to nothing.
        title.setContentCompressionResistancePriority(NSLayoutConstraint.Priority(760), for: .horizontal)
        title.delegate = self
        title.focusRingType = .none
        end.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)

        closeButton.image = NSImage(systemSymbolName: "xmark", accessibilityDescription: "Close terminal")
        closeButton.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 8, weight: .semibold)
        closeButton.isBordered = false
        closeButton.contentTintColor = .tertiaryLabelColor
        closeButton.toolTip = "Close"
        closeButton.target = self
        closeButton.action = #selector(closeClicked)

        let row = NSStackView(views: [dot, title, end, closeButton])
        row.orientation = .horizontal
        row.spacing = 4
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            row.centerYAnchor.constraint(equalTo: centerYAnchor),
            heightAnchor.constraint(equalToConstant: 22),
            dot.widthAnchor.constraint(equalToConstant: 6),
            dot.heightAnchor.constraint(equalToConstant: 6),
            closeButton.widthAnchor.constraint(equalToConstant: 14),
            title.widthAnchor.constraint(lessThanOrEqualToConstant: 160),
        ])
        setAccessibilityElement(true)
        setAccessibilityRole(.radioButton)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// Does nothing if the tab looks the same already.
    func show(_ tab: TerminalTab, selected: Bool) {
        guard tab != shown || selected != isSelected else { return }
        shown = tab
        isSelected = selected
        if !isTyping { title.stringValue = tab.title }
        title.textColor = selected ? .labelColor : .secondaryLabelColor
        dot.isHidden = !tab.hasActivity
        end.isHidden = tab.end == nil
        end.stringValue = tab.end?.label ?? ""
        end.textColor = tab.end?.failed == true ? .systemRed : .secondaryLabelColor
        toolTip = "Double-click to edit"
        setAccessibilityLabel([tab.title, tab.end?.label].compactMap { $0 }.joined(separator: ", "))
        setAccessibilityValue(selected)
        needsDisplay = true
    }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        layer?.cornerRadius = 6
        layer?.backgroundColor = isSelected ? NSColor.quaternaryLabelColor.cgColor : NSColor.clear.cgColor
        dot.layer?.backgroundColor = NSColor.secondaryLabelColor.cgColor
    }

    /// The labels let clicks through to the tab. The close button takes its own, and the name while it is typed.
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let hit = super.hitTest(point) else { return nil }
        if isTyping, hit === title || hit.isDescendant(of: title) { return hit }
        return hit === closeButton ? closeButton : self
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 { startTyping() } else if !isTyping { onSelect?() }
    }

    func startTyping() {
        guard !isTyping, let window else { return }
        isTyping = true
        toolTip = nil
        let width = title.widthAnchor.constraint(equalToConstant: max(100, min(title.frame.width + 24, 160)))
        width.isActive = true
        typingWidth = width
        title.isEditable = true
        title.isSelectable = true
        title.cell?.isScrollable = true
        title.drawsBackground = true
        title.backgroundColor = .textBackgroundColor
        window.makeFirstResponder(title)
        title.currentEditor()?.selectAll(nil)
    }

    /// Return keeps the name, and so does a click somewhere else. Escape leaves it as it was.
    private func stopTyping(_ name: String?) {
        guard isTyping else { return }
        isTyping = false
        typingWidth?.isActive = false
        title.isEditable = false
        title.isSelectable = false
        title.drawsBackground = false
        title.stringValue = shown?.title ?? ""
        toolTip = "Double-click to edit"
        onRename?(name)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        guard commandSelector == #selector(NSResponder.cancelOperation(_:)) else { return false }
        stopTyping(nil)
        return true
    }

    func controlTextDidEndEditing(_ obj: Notification) { stopTyping(title.stringValue) }

    override func accessibilityPerformPress() -> Bool {
        onSelect?()
        return true
    }

    @objc private func closeClicked() { onClose?() }
}
