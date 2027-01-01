import AppKit
import MonolithKit

/// The small panel under the path: the whole path, then the actions.
@MainActor
final class PathMenu: NSViewController {
    var onCommand: ((Command) -> Void)?
    var onPointer: ((Bool) -> Void)?
    private static let width: CGFloat = 250
    private let path: String

    init(path: String) {
        self.path = path
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func loadView() {
        let title = NSTextField(wrappingLabelWithString: path)
        title.font = NSFont.systemFont(ofSize: 11)
        title.textColor = .secondaryLabelColor
        title.isSelectable = false
        title.preferredMaxLayoutWidth = Self.width - 8

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 1
        stack.addArrangedSubview(title)
        stack.setCustomSpacing(8, after: title)
        for command in Command.pathActions {
            let row: NSView
            if let command {
                let button = MenuRow(command: command)
                button.target = self
                button.action = #selector(choose(_:))
                row = button
            } else {
                let line = NSBox()
                line.boxType = .separator
                row = line
            }
            stack.addArrangedSubview(row)
            row.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        let content = NSView()
        if Theme.looks.reducedTransparency { content.addSolidBackground { Theme.paneBackground } }
        content.addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.widthAnchor.constraint(equalToConstant: Self.width),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -12),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -10),
        ])
        content.addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil))
        view = content
    }

    override func mouseEntered(with event: NSEvent) { onPointer?(true) }
    override func mouseExited(with event: NSEvent) { onPointer?(false) }

    @objc private func choose(_ sender: MenuRow) { onCommand?(sender.command) }
}
