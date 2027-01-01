import AppKit
import MonolithKit

/// The calm bar above the code when a document needs a decision: one sentence and at most two buttons.
@MainActor
final class EditorBar: NSView {
    let height: CGFloat = 38
    private let label = NSTextField(labelWithString: "")
    private let first = NSButton(title: "", target: nil, action: nil)
    private let second = NSButton(title: "", target: nil, action: nil)
    private var actions: [() -> Void] = []

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        label.lineBreakMode = .byTruncatingTail
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)
        for (index, button) in [first, second].enumerated() {
            button.tag = index
            button.target = self
            button.action = #selector(pressed(_:))
            button.controlSize = .small
            button.bezelStyle = .rounded
            button.setContentCompressionResistancePriority(.required, for: .horizontal)
        }
        let row = NSStackView(views: [label, first, second])
        row.spacing = 8
        row.edgeInsets = NSEdgeInsets(top: 0, left: 16, bottom: 0, right: 12)
        let line = NSBox()
        line.boxType = .separator
        for view in [row, line] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
        }
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: height),
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor),
            row.topAnchor.constraint(equalTo: topAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor),
            line.leadingAnchor.constraint(equalTo: leadingAnchor),
            line.trailingAnchor.constraint(equalTo: trailingAnchor),
            line.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func show(_ message: String, _ firstButton: (String, () -> Void), _ secondButton: (String, () -> Void)) {
        if label.stringValue != message {
            NSAccessibility.post(element: NSApplication.shared, notification: .announcementRequested,
                                 userInfo: [.announcement: message])
        }
        label.stringValue = message
        label.toolTip = message
        first.title = firstButton.0
        second.title = secondButton.0
        actions = [firstButton.1, secondButton.1]
    }

    @objc private func pressed(_ sender: NSButton) { actions[sender.tag]() }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() { layer?.backgroundColor = Theme.paneBackground.cgColor }
}
