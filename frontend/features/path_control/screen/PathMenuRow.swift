import AppKit
import MonolithKit

/// One action, highlighted under the pointer like a menu item.
@MainActor
final class MenuRow: NSButton {
    let command: Command
    private var isHovered = false { didSet { needsDisplay = true } }

    init(command: Command) {
        self.command = command
        super.init(frame: .zero)
        title = command.title
        image = Self.icon(command)
        imagePosition = .imageLeading
        alignment = .left
        isBordered = false
        refusesFirstResponder = true // the keyboard stays with the code
        font = NSFont.systemFont(ofSize: 13)
        heightAnchor.constraint(equalToConstant: 26).isActive = true
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil))
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func mouseEntered(with event: NSEvent) { isHovered = true }
    override func mouseExited(with event: NSEvent) { isHovered = false }

    override func draw(_ dirtyRect: NSRect) {
        if isHovered {
            NSColor.quaternaryLabelColor.setFill()
            NSBezierPath(roundedRect: bounds, xRadius: 6, yRadius: 6).fill()
        }
        super.draw(dirtyRect)
    }

    /// All of one size, so that the titles stand in line.
    private static func icon(_ command: Command) -> NSImage? {
        guard let symbol = NSImage(systemSymbolName: symbol(command), accessibilityDescription: nil) else { return nil }
        let icon = NSImage(size: NSSize(width: 22, height: 18), flipped: false) { place in
            let size = symbol.size
            symbol.draw(in: NSRect(x: place.midX - size.width / 2, y: place.midY - size.height / 2, width: size.width, height: size.height))
            return true
        }
        icon.isTemplate = true
        return icon
    }

    private static func symbol(_ command: Command) -> String {
        switch command {
        case .copyRelativePath: "arrow.turn.down.right"
        case .copyFileName: "textformat"
        case .copyPathAndLine: "number"
        case .openInTerminal: "terminal"
        case .openInTerminalApp: "macwindow"
        case .revealInFinder: "folder"
        default: "doc.on.doc"
        }
    }
}
