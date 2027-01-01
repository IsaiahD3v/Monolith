import AppKit
import MonolithKit

/// A calm page in place of the code: nothing is open, or the file can't be shown as text.
@MainActor
final class NoticeView: NSView {
    private var actions: [() -> Void] = []

    init(symbol: String, title: String, message: String, buttons: [(title: String, action: () -> Void)] = []) {
        super.init(frame: .zero)
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 8

        let icon = NSImageView()
        icon.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        icon.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 32, weight: .light)
        icon.contentTintColor = .tertiaryLabelColor
        stack.addArrangedSubview(icon)
        stack.setCustomSpacing(12, after: icon)

        let heading = NSTextField(labelWithString: title)
        heading.font = .systemFont(ofSize: 15, weight: .semibold)
        heading.lineBreakMode = .byTruncatingMiddle
        heading.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        stack.addArrangedSubview(heading)

        let text = NSTextField(wrappingLabelWithString: message)
        text.font = .systemFont(ofSize: 12)
        text.textColor = .secondaryLabelColor
        text.alignment = .center
        text.isSelectable = false
        text.preferredMaxLayoutWidth = 320
        text.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        stack.addArrangedSubview(text)

        if !buttons.isEmpty {
            stack.setCustomSpacing(16, after: text)
            let row = NSStackView()
            row.spacing = 8
            for (index, button) in buttons.enumerated() {
                let view = NSButton(title: button.title, target: self, action: #selector(pressed(_:)))
                view.tag = index
                row.addArrangedSubview(view)
                actions.append(button.action)
            }
            stack.addArrangedSubview(row)
        }

        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.widthAnchor.constraint(lessThanOrEqualTo: widthAnchor, constant: -40),
            text.widthAnchor.constraint(lessThanOrEqualToConstant: 320),
        ])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    @objc private func pressed(_ sender: NSButton) { actions[sender.tag]() }

    /// Why a file isn't shown, in the user's words.
    static func unreadable(_ path: String, _ error: Error, reveal: @escaping () -> Void, openElsewhere: @escaping () -> Void) -> NoticeView {
        let name = Paths.name(path)
        var symbol = "doc"
        let message: String
        var buttons = [(title: "Show in Finder", action: reveal), (title: "Open in Its App", action: openElsewhere)]
        switch (error as? CoreError)?.code {
        case .binary: message = "This isn’t a text file, so there is nothing to edit here"
        case .tooLarge: message = "This file is larger than 20 MB, which is too large for Monolith"
        case .encoding: message = "This text isn’t in UTF-8. In Monolith > Settings you can choose its encoding, or turn on white boxes for what can’t be read."
        case .notFound:
            message = "This file doesn’t exist any more"
            buttons = []
        case .permission:
            symbol = "lock.doc"
            message = "You don’t have permission to read this file"
        default: message = error.localizedDescription
        }
        return NoticeView(symbol: symbol, title: name, message: message, buttons: buttons)
    }
}
