import AppKit

/// Keeps a sheet narrower than the pane in the middle, also while it is being pinched.
final class SheetClipView: NSClipView {
    /// How wide the sheet is, which is more than the text while a pane slides. Nil: as wide as the text.
    var pageWidth: CGFloat?

    override func constrainBoundsRect(_ proposedBounds: NSRect) -> NSRect {
        var bounds = super.constrainBoundsRect(proposedBounds)
        if let width = pageWidth ?? documentView?.frame.width, width < bounds.width {
            bounds.origin.x = (width - bounds.width) / 2
            // Between two pixels the letters would be blurred, and shimmer as they move.
            bounds.origin.x = backingAlignedRect(bounds, options: [.alignMinXNearest, .alignMinYNearest, .alignWidthNearest, .alignHeightNearest]).minX
        }
        return bounds
    }
}
