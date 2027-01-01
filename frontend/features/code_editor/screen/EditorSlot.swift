import AppKit
import MonolithKit

/// One place for a document in the centre: the bar with a question, if there is one, and below it the code or a calm page.
@MainActor
final class EditorSlot: NSView {
    enum Shown {
        case empty
        case document(CodePane)
        /// A file that can't be shown as text.
        case notice(path: String)
    }

    var shown = Shown.empty
    let bar = EditorBar()
    /// Closes this side. Only there while there are two.
    private let closeButton = NSButton()
    private static let closeHeight: CGFloat = 24
    private var barTop: NSLayoutConstraint!
    private var content: NSView?
    private var contentTop: NSLayoutConstraint?

    init() {
        super.init(frame: NSRect(x: 0, y: 0, width: 700, height: 500))
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.isHidden = true
        addSubview(bar)
        barTop = bar.topAnchor.constraint(equalTo: topAnchor)
        closeButton.image = NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: "Close This File")?
            .withSymbolConfiguration(.init(pointSize: 13, weight: .regular))
        closeButton.isBordered = false
        closeButton.contentTintColor = .secondaryLabelColor
        closeButton.toolTip = "Close this file, and give the other one all the room"
        closeButton.refusesFirstResponder = true
        closeButton.target = self
        closeButton.action = #selector(closeClicked)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.isHidden = true
        addSubview(closeButton)
        NSLayoutConstraint.activate([
            closeButton.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            closeButton.centerYAnchor.constraint(equalTo: topAnchor, constant: Self.closeHeight / 2),
            closeButton.widthAnchor.constraint(equalToConstant: 20),
            closeButton.heightAnchor.constraint(equalToConstant: 20),
        ])
        NSLayoutConstraint.activate([
            barTop,
            bar.leadingAnchor.constraint(equalTo: leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    var pane: CodePane? {
        if case .document(let pane) = shown { return pane }
        return nil
    }

    var path: String? {
        switch shown {
        case .empty: nil
        case .document(let pane): pane.document.path
        case .notice(let path): path
        }
    }

    var isBarShown = false {
        didSet {
            bar.isHidden = !isBarShown
            contentTop?.constant = top
        }
    }

    /// Set while there are two files side by side.
    var onClose: (() -> Void)? {
        didSet {
            closeButton.isHidden = onClose == nil
            barTop.constant = onClose == nil ? 0 : Self.closeHeight
            contentTop?.constant = top
        }
    }

    @objc private func closeClicked() { onClose?() }

    /// What is above the code.
    private var top: CGFloat { barTop.constant + (isBarShown ? bar.height : 0) }

    func clear() {
        content?.removeFromSuperview()
        content = nil
        shown = .empty
    }

    /// Puts a view in the place of the one on show.
    func place(_ new: NSView) {
        content?.removeFromSuperview()
        content = new
        new.translatesAutoresizingMaskIntoConstraints = false
        addSubview(new)
        let edge = new.topAnchor.constraint(equalTo: topAnchor, constant: top)
        contentTop = edge
        NSLayoutConstraint.activate([
            edge,
            new.leadingAnchor.constraint(equalTo: leadingAnchor),
            new.trailingAnchor.constraint(equalTo: trailingAnchor),
            new.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }
}
