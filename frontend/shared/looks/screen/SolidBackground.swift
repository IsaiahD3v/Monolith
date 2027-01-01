// A plain background, for when transparency is reduced.

import AppKit
import MonolithKit

extension NSView {
    /// Hides macOS's see-through material behind `self`, for reduced transparency.
    func addSolidBackground(_ color: @escaping () -> NSColor) {
        let back = SolidView(color)
        back.frame = bounds
        back.autoresizingMask = [.width, .height]
        addSubview(back, positioned: .below, relativeTo: nil)
    }
}

private final class SolidView: NSView {
    private let color: () -> NSColor

    init(_ color: @escaping () -> NSColor) {
        self.color = color
        super.init(frame: .zero)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() { layer?.backgroundColor = color().cgColor }
}
