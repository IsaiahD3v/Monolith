// How one row looks.

import AppKit
import MonolithKit

extension Theme {
    /// Each kind of file has its colour, unless the user wants none. White would be invisible on the light pane, so
    /// markup is nearly black there.
    static func icon(_ tint: FileIcon.Tint) -> NSColor {
        guard looks.coloredIcons else { return .secondaryLabelColor }
        return switch tint {
        case .folder: .systemBlue
        case .code: color(light: 0x3A9BDC, dark: 0x7CC7F7)
        case .markup: color(light: 0x2B2825, dark: 0xFFFFFF)
        case .picture: .systemOrange
        case .text: color(light: 0x8A857E, dark: 0xC9C6C1)
        case .plain: .secondaryLabelColor
        }
    }
}

/// A selected row is always grey, never the system's accent colour.
@MainActor
final class TreeRowView: NSTableRowView {
    override var isEmphasized: Bool {
        get { false }
        set {}
    }
}

@MainActor
final class TreeCellView: NSTableCellView {
    static let id = NSUserInterfaceItemIdentifier("file")

    let icon = NSImageView()
    let label = NSTextField(labelWithString: "")
    private static var images: [String: NSImage] = [:]

    init() {
        super.init(frame: .zero)
        identifier = Self.id
        icon.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 12, weight: .regular)
        icon.imageScaling = .scaleProportionallyDown
        label.font = .systemFont(ofSize: 12)
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        for part in [icon, label] {
            part.translatesAutoresizingMaskIntoConstraints = false
            addSubview(part)
        }
        NSLayoutConstraint.activate([
            icon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            icon.widthAnchor.constraint(equalToConstant: 18),
            icon.centerYAnchor.constraint(equalTo: centerYAnchor),
            label.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 4),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        // Not set as the cell's own `imageView` and `textField`: macOS would turn those blue in a selected row,
        // which is hard to read on grey in the dark.
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func show(_ node: TreeNode) {
        icon.image = Self.image(FileIcon.symbol(for: node.name, kind: node.kind))
        icon.contentTintColor = Theme.icon(FileIcon.tint(for: node.name, kind: node.kind))
        // What Git leaves out is fainter, and keeps its colour.
        icon.alphaValue = node.isIgnored ? 0.55 : 1
        label.font = Theme.nameFont(12)
        label.stringValue = HiddenCharacters.shown(node.name)
        label.textColor = node.isIgnored || node.kind == .brokenLink ? .tertiaryLabelColor : .labelColor
        label.toolTip = node.isLink ? "\(node.name) (link)" : nil
        setTyping(false)
    }

    func setTyping(_ on: Bool) {
        label.isEditable = on
        label.isSelectable = on
        label.isBordered = false
        label.drawsBackground = on
        // A long name scrolls while it is typed and is shortened otherwise.
        label.cell?.isScrollable = on
        label.lineBreakMode = on ? .byClipping : .byTruncatingMiddle
        label.backgroundColor = .textBackgroundColor
    }

    private static func image(_ symbol: String) -> NSImage? {
        if let image = images[symbol] { return image }
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            ?? NSImage(systemSymbolName: "doc", accessibilityDescription: nil)
        images[symbol] = image
        return image
    }
}
