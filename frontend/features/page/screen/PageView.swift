import AppKit
import MonolithKit

/// The desk under the page, or without one the page itself, behind everything in the centre. It can take the focus when there is no text to have it.
/// Unless transparency is reduced, macOS blurs what is behind the window, and its colour lies over that.
final class PageView: NSView {
    /// How much of its own colour is there. Less would make the text hard to read.
    /// The page on the desk adds its own to that.
    static var cover: Double { Theme.looks.hasPage ? 0.4 : 0.64 }
    static var color: NSColor { Theme.looks.hasPage ? Theme.paneBackground : Theme.codeBackground }
    private var blur: NSVisualEffectView?

    override var acceptsFirstResponder: Bool { true }
    override var wantsUpdateLayer: Bool { true }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        applyLooks()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func applyLooks() {
        if Theme.isSeeThrough, blur == nil {
            let blur = NSVisualEffectView(frame: bounds)
            blur.material = .underWindowBackground
            blur.blendingMode = .behindWindow
            blur.state = .followsWindowActiveState // no blurring while another app is in front
            blur.autoresizingMask = [.width, .height]
            addSubview(blur, positioned: .below, relativeTo: nil)
            let cover = CoverView(frame: bounds)
            cover.autoresizingMask = [.width, .height]
            blur.addSubview(cover)
            self.blur = blur
        } else if !Theme.isSeeThrough {
            blur?.removeFromSuperview()
            blur = nil
        }
        needsDisplay = true
        blur?.subviews.forEach { $0.needsDisplay = true }
    }

    override func updateLayer() {
        layer?.backgroundColor = Theme.isSeeThrough ? nil : Self.color.cgColor
    }
}

/// The desk's colour, partly see-through.
private final class CoverView: NSView {
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() { layer?.backgroundColor = PageView.color.withAlphaComponent(PageView.cover).cgColor }
}
