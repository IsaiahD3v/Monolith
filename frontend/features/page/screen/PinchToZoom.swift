import AppKit
import MonolithKit

/// Gives the pinch to the code, instead of drawing everything anew for every step of it as macOS would.
final class CodeScrollView: NSScrollView {
    var onPinch: ((NSEvent) -> Void)?

    override func magnify(with event: NSEvent) {
        if allowsMagnification { onPinch?(event) }
    }

    /// A tap with two fingers has nothing to fit to the window here.
    override func smartMagnify(with event: NSEvent) {}
}

/// A pinch that is going on.
struct Pinch {
    var scale: CGFloat
    let place: PinchPlace
    let picture: PinchPicture
}

/// Larger and smaller with two fingers.
extension CodePane {
    func pinched(_ event: NSEvent) {
        switch event.phase {
        case .began: startPinch(at: event.locationInWindow)
        case .ended, .cancelled: endPinch()
        default: break
        }
        if event.phase != .ended, event.magnification != 0 { changePinch(by: event.magnification) }
    }

    func startPinch(at point: NSPoint) {
        endPinch()
        let clip = scrollView.contentView, isOnSheet = textView.sheet != nil
        // Without a page the numbers have a column of their own, which grows too.
        var area = clip.convert(clip.bounds, to: self)
        if !isOnSheet { area = NSRect(x: 0, y: area.minY, width: area.maxX, height: area.height) }
        let picture = PinchPicture(frame: area)
        let inArea = convert(point, from: nil)
        let fingers = CGPoint(x: inArea.x - area.minX, y: isFlipped ? inArea.y - area.minY : area.maxY - inArea.y)
        let place = textView.convert(point, from: nil)
        addSubview(picture)
        picture.colorSheet()
        let pinch = Pinch(scale: zoom, place: PinchPlace(room: area.size, text: CGSize(width: textView.frame.width, height: textHeight), isCentered: isOnSheet,
                                                         fingers: fingers, place: place), picture: picture)
        self.pinch = pinch
        takePicture(pinch)
        showPinch(pinch)
        clip.alphaValue = 0
        sheetView.alphaValue = 0
        numbers.alphaValue = 0
    }

    func changePinch(by part: CGFloat) {
        guard var pinch else { return }
        pinch.scale = min(max(pinch.scale * (1 + part), scrollView.minMagnification), scrollView.maxMagnification)
        self.pinch = pinch
        // A new one costs several frames. So it is made only where the old one doesn't reach, and a blurred one is
        // replaced when the fingers rest.
        if !pinch.picture.part.insetBy(dx: -2, dy: -2).contains(seen(pinch, at: pinch.scale)) { takePicture(pinch) }
        showPinch(pinch)
        NSObject.cancelPreviousPerformRequests(withTarget: self, selector: #selector(sharpenPinch), object: nil)
        if pinch.scale > pinch.picture.scale * 1.2 { perform(#selector(sharpenPinch), with: nil, afterDelay: 0.12, inModes: [.common]) }
    }

    @objc private func sharpenPinch() {
        guard let pinch else { return }
        takePicture(pinch)
        showPinch(pinch)
    }

    func endPinch() {
        guard let pinch else { return }
        self.pinch = nil
        let scale = abs(pinch.scale - 1) < 0.04 ? 1 : pinch.scale // the real size is easy to find again
        zoom = scale
        scrollView.magnification = scale
        applyShape()
        let origin = pinch.place.origin(at: scale), clip = scrollView.contentView
        clip.scroll(to: clip.constrainBoundsRect(NSRect(origin: NSPoint(x: -origin.x / scale, y: -origin.y / scale), size: clip.bounds.size)).origin)
        scrollView.reflectScrolledClipView(clip)
        clip.alphaValue = 1
        sheetView.alphaValue = 1
        numbers.alphaValue = 1
        pinch.picture.removeFromSuperview()
        FreeMemory.soon()
        settings.zoom = Double(scale) // the other documents follow
    }

    /// The text may be shorter than the pane, which the text view never is.
    private var textHeight: CGFloat {
        guard textView.frame.height <= textView.minSize.height + 1, let layout = textView.layoutManager, let container = textView.textContainer else { return textView.frame.height }
        return ceil(layout.usedRect(for: container).height) + 2 * textView.textContainerInset.height
    }

    /// With as much around it as can be seen when everything is half as large.
    private func takePicture(_ pinch: Pinch) {
        let least = max(pinch.scale / 2, scrollView.minMagnification)
        pinch.picture.take(seen(pinch, at: pinch.scale).union(seen(pinch, at: least)), of: self, scale: pinch.scale)
    }

    private func seen(_ pinch: Pinch, at scale: CGFloat) -> NSRect {
        let part = pinch.place.seen(at: scale)
        return NSRect(origin: part.origin, size: part.size)
    }

    private func showPinch(_ pinch: Pinch) {
        var origin = pinch.place.origin(at: pinch.scale)
        var page: NSRect?
        if textView.sheet != nil {
            let height = max(pinch.place.text.height, pinch.place.room.height / pinch.scale)
            page = NSRect(x: 0, y: 0, width: pinch.place.text.width, height: height).insetBy(dx: Sheet.gap, dy: Sheet.gap)
        } else {
            origin.x += numbersWidth * pinch.scale
        }
        pinch.picture.place(origin, scale: pinch.scale, sheet: page, numbersAt: page == nil ? -numbersWidth : Sheet.gap, numbersWidth: numbersWidth)
    }

    func applyZoom() {
        let isAtTop = textView.visibleRect.minY <= 0
        zoom = settings.shownZoom
        keepingPlace {
            scrollView.magnification = zoom
            applyShape()
        }
        if isAtTop { scroll(to: 0) }
    }
}

extension EditorViewController {
    /// Two files side by side have their real size, and only the text size counts.
    func allowPinching() {
        for pane in panes { pane.scrollView.allowsMagnification = !isSideBySide }
    }
}
