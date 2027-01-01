import AppKit

/// The page itself, behind the text and not drawn with it. So it can get wider and narrower with every step of a
/// pane that slides, while no letter is drawn again.
final class SheetView: NSView {
    private let paper = PaperView()

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        clipsToBounds = true
        addSubview(paper)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// The page in the coordinates of this view. Of a long one only a little more than what shows is kept.
    func place(_ page: NSRect) {
        let seen = page.intersection(bounds.insetBy(dx: -4, dy: -4))
        paper.isHidden = seen.isEmpty
        if !seen.isEmpty, paper.frame != seen { paper.frame = seen }
    }

    func applyLooks() { paper.needsDisplay = true }
}

private final class PaperView: NSView {
    init() {
        super.init(frame: .zero)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {
        layer?.backgroundColor = Sheet.color.cgColor
        layer?.borderColor = Theme.separator.cgColor
        layer?.borderWidth = 0.5
    }
}
