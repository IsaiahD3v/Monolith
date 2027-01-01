import Foundation

/// Where the text stands while it is pinched. The place under the fingers stays there, a page narrower than the
/// window stays in the middle, and nothing scrolls past its ends. All measured from the top left.
public struct PinchPlace: Sendable {
    /// What can be seen of the text, on screen.
    public var room: CGSize
    /// The text at its real size.
    public var text: CGSize
    public var isCentered: Bool
    /// The fingers, on screen and in the text.
    public var fingers: CGPoint
    public var place: CGPoint

    public init(room: CGSize, text: CGSize, isCentered: Bool, fingers: CGPoint, place: CGPoint) {
        (self.room, self.text, self.isCentered, self.fingers, self.place) = (room, text, isCentered, fingers, place)
    }

    /// Where the top left corner of the text is on screen at a size.
    public func origin(at scale: CGFloat) -> CGPoint {
        let width = text.width * scale, height = text.height * scale
        let wantedX: CGFloat = fingers.x - place.x * scale
        let wantedY: CGFloat = fingers.y - place.y * scale
        let leastX: CGFloat = room.width - width
        let leastY: CGFloat = room.height - height
        var x: CGFloat = min(0, max(wantedX, leastX))
        if leastX > 0 { x = isCentered ? leastX / 2 : 0 }
        let y: CGFloat = leastY > 0 ? 0 : min(0, max(wantedY, leastY))
        return CGPoint(x: x, y: y)
    }

    /// The part of the text that can be seen at a size.
    public func seen(at scale: CGFloat) -> (origin: CGPoint, size: CGSize) {
        let origin = self.origin(at: scale)
        let left: CGFloat = max(0, -origin.x / scale)
        let top: CGFloat = max(0, -origin.y / scale)
        let right: CGFloat = min(text.width, (room.width - origin.x) / scale)
        let bottom: CGFloat = min(text.height, (room.height - origin.y) / scale)
        return (CGPoint(x: left, y: top), CGSize(width: max(0, right - left), height: max(0, bottom - top)))
    }
}
