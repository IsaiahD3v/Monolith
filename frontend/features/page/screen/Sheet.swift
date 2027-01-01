import AppKit

/// The page in the middle, as in Pages: a sheet on a desk. The text view is as wide as the sheet and the gap
/// around it, `SheetClipView` keeps it in the middle, and `SheetView` shows the sheet.
struct Sheet: Equatable {
    /// The line numbers have this much room, at the left edge of the sheet.
    var numbers: CGFloat

    /// Between the sheet and the end of what can be scrolled.
    static let gap: CGFloat = 10
    static let rightMargin: CGFloat = 28
    private static let topMargin: CGFloat = 16
    /// So many letters fit in a line, if the window has the room.
    static let columns = 92
    /// How much of the sheet's own colour is there while the desk under it is see-through.
    /// With the desk under it, a fifth of what is behind the window comes through.
    private static let cover = 2.0 / 3

    /// Everything beside the lines.
    var sides: CGFloat { 2 * Self.gap + numbers + Self.rightMargin }
    /// The text system wants the same on both sides. `origin` puts it right.
    var inset: NSSize { NSSize(width: sides / 2, height: Self.gap + Self.topMargin) }
    var origin: NSPoint { NSPoint(x: Self.gap + numbers, y: Self.gap + Self.topMargin) }

    @MainActor static var color: NSColor { Theme.isSeeThrough ? Theme.codeBackground.withAlphaComponent(cover) : Theme.codeBackground }
}
