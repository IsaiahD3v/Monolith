import AppKit
import MonolithKit

/// The path of the current file in the toolbar: a small pill that grows to the whole path under the pointer. Hovering
/// or clicking also shows what can be done with it.
@MainActor
final class PathControl: NSView {
    var onCommand: ((Command) -> Void)?
    /// The whole path, and the word on the pill.
    let label = NSTextField(labelWithString: "")
    let pill = NSTextField(labelWithString: "path")
    let popover = NSPopover()
    var path: String?
    private(set) var room: CGFloat = 0
    var wait: Task<Void, Never>?
    var isPointerHere = false
    var isPointerInMenu = false
    var isClosing = false
    private(set) var isGrown = false
    private var growing: Motion?
    /// From the pill, 0, to the whole path, 1.
    private var grown: CGFloat = 0
    private var fullWidth: CGFloat = 0
    private var width: NSLayoutConstraint!
    private var labelWidth: NSLayoutConstraint!
    private static let margin: CGFloat = 10

    init() {
        super.init(frame: NSRect(x: 0, y: 0, width: 60, height: 28))
        clipsToBounds = true
        for text in [label, pill] {
            text.alignment = .center
            text.lineBreakMode = .byClipping
            text.maximumNumberOfLines = 1
            text.translatesAutoresizingMaskIntoConstraints = false
            text.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            addSubview(text)
            text.centerXAnchor.constraint(equalTo: centerXAnchor).isActive = true
            text.centerYAnchor.constraint(equalTo: centerYAnchor).isActive = true
        }
        label.textColor = .textColor // all white on dark, where `labelColor` is a little see-through
        label.alphaValue = 0
        pill.textColor = .secondaryLabelColor
        pill.font = Theme.nameFont(13)
        width = widthAnchor.constraint(equalToConstant: 60)
        labelWidth = label.widthAnchor.constraint(equalToConstant: 60)
        NSLayoutConstraint.activate([
            width,
            heightAnchor.constraint(equalToConstant: 28),
            labelWidth,
        ])
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInActiveApp, .inVisibleRect], owner: self, userInfo: nil))
        // Nobody tells of the pointer while another app is in front.
        NotificationCenter.default.addObserver(self, selector: #selector(pointerLost), name: NSApplication.didResignActiveNotification, object: nil)
        popover.behavior = .transient
        popover.animates = false
        popover.delegate = self
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
        setAccessibilityLabel("No file")
        setAccessibilityHelp("Shows what you can do with the path")
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// `room` is the most the toolbar can give. Measures only if something changed.
    func show(path: String?, room: CGFloat) {
        guard path != self.path || room != self.room else { return }
        if path != self.path {
            closeMenu()
            setAccessibilityLabel(path ?? "No file")
        }
        self.path = path
        self.room = room
        let text = path.map { Paths.short($0) } ?? ""
        let fit = PathFitting.fit(text, width: Double(room - 2 * Self.margin), measure: Self.measure)
        label.stringValue = fit.text
        label.font = Theme.nameFont(CGFloat(fit.fontSize))
        fullWidth = text.isEmpty ? 0 : min(room, CGFloat(Self.measure(fit.text, fit.fontSize)) + 2 * Self.margin)
        labelWidth.constant = max(0, fullWidth - 2 * Self.margin)
        place()
    }

    /// The whole path while the pointer is on it or on its menu, and the pill otherwise.
    func growOrShrink() {
        let isWanted = isPointerHere || popover.isShown
        guard isWanted != isGrown else { return }
        isGrown = isWanted
        growing?.cancel()
        let from = grown, to: CGFloat = isWanted ? 1 : 0
        growing = Motion.run(on: self, { [weak self] part in
            self?.grown = from + (to - from) * CGFloat(part)
            self?.place()
        })
    }

    private func place() {
        let small = path == nil ? 0 : min(fullWidth, CGFloat(Self.measure(pill.stringValue, 13)) + 2 * Self.margin)
        width.constant = (small + (fullWidth - small) * grown).rounded()
        label.alphaValue = grown
        pill.alphaValue = max(0, 1 - 2 * grown) // gone before the path is as strong, so that they aren't read as one
    }

    /// The font may have changed.
    func applyLooks() {
        let room = self.room
        self.room = -1
        pill.font = Theme.nameFont(13)
        show(path: path, room: room)
    }

    /// Whole points and a little more, because a label adds a small margin of its own.
    private static func measure(_ text: String, _ size: Double) -> Double {
        let font = Theme.nameFont(CGFloat(size))
        return Double((text as NSString).size(withAttributes: [.font: font]).width.rounded(.up)) + 4
    }

    /// The toolbar is part of the title bar: without this a click would move the window.
    override var mouseDownCanMoveWindow: Bool { false }

    /// The label is only drawn; the clicks are for this view.
    override func hitTest(_ point: NSPoint) -> NSView? { super.hitTest(point) == nil ? nil : self }

    override func mouseEntered(with event: NSEvent) {
        isPointerHere = true
        growOrShrink()
        wait?.cancel()
        wait = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            if !Task.isCancelled { self?.openMenu() }
        }
    }

    @objc private func pointerLost() {
        isPointerHere = false
        isPointerInMenu = false
        closeMenu()
    }

    override func mouseExited(with event: NSEvent) {
        isPointerHere = false
        closeSoon()
    }

    /// Before macOS 26 the toolbar has no glass of its own behind a view.
    override func draw(_ dirtyRect: NSRect) {
        if #available(macOS 26, *) { return }
        NSColor.quaternaryLabelColor.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: bounds.height / 2, yRadius: bounds.height / 2).fill()
    }

    override func mouseDown(with event: NSEvent) { openMenu() }

    override func accessibilityPerformPress() -> Bool {
        openMenu()
        return true
    }
}
