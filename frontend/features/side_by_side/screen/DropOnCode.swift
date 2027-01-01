import AppKit
import MonolithKit

/// Where a file that is dragged over the code would open.
enum DropPlace: Equatable { case whole, left, right }

/// One file dropped on the code. While another is open it stands beside that one, on the side where it is dropped. Two
/// are the most: with two open it takes the place of the one under it.
extension EditorViewController {
    /// `point`: in the window. Nil outside the code.
    func dropPlace(at point: NSPoint) -> DropPlace? {
        let place = view.convert(point, from: nil)
        guard view.bounds.contains(place) else { return nil }
        if isSideBySide { return place.x < slots[1].convert(slots[1].bounds, to: view).minX ? .left : .right }
        if case .empty = active.shown { return .whole }
        return place.x < view.bounds.midX ? .left : .right
    }

    func open(path: String, at place: DropPlace) {
        lookup = nil
        if isSideBySide, place != .whole {
            active = slots[place == .left ? 0 : 1]
        } else if place != .whole, path != currentPath {
            split(newOnLeft: place == .left)
        }
        open(path: path)
    }

    /// Marks the place while the file is over it.
    func showDrop(_ place: DropPlace?) {
        guard let place else {
            dropMark?.removeFromSuperview()
            dropMark = nil
            return
        }
        let mark = dropMark ?? DropMark(frame: .zero)
        if dropMark == nil {
            dropMark = mark
            view.addSubview(mark, positioned: .above, relativeTo: nil)
        }
        let (left, right) = view.bounds.divided(atDistance: view.bounds.width / 2, from: .minXEdge)
        var area = place == .whole ? view.bounds : place == .left ? left : right
        if isSideBySide, place != .whole {
            let slot = slots[place == .left ? 0 : 1]
            area = slot.convert(slot.bounds, to: view)
        }
        mark.frame = area.insetBy(dx: 8, dy: 8)
    }
}

/// A tinted area. The mouse goes through it.
final class DropMark: NSView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func draw(_ dirtyRect: NSRect) {
        let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 10, yRadius: 10)
        NSColor.systemBlue.withAlphaComponent(0.15).setFill()
        shape.fill()
        NSColor.systemBlue.setStroke()
        shape.lineWidth = 2
        shape.stroke()
    }
}
