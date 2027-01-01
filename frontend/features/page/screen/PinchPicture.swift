import AppKit
import IOSurface
import MonolithKit

/// What is on screen while the user pinches: a picture of the text on its page, which the graphics processor makes
/// larger and smaller. Drawing the letters anew for every step is what would make it stutter; that happens once,
/// when the fingers are lifted.
@MainActor
final class PinchPicture: NSView {
    private let sheet = CALayer()
    private let text = CALayer()
    private let numbers = CALayer()

    /// The part of the text that is in the picture, and the size it was drawn for.
    private(set) var part = NSRect.zero
    private(set) var scale: CGFloat = 1

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        clipsToBounds = true
        for part in [sheet, text, numbers] {
            part.contentsGravity = .resize
            layer?.addSublayer(part)
        }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// The gesture belongs to the code below.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Draws a part of the text, as sharp as it has to be for a size.
    func take(_ part: NSRect, of pane: CodePane, scale: CGFloat) {
        let part = part.integral.intersection(pane.textView.bounds)
        guard part.width >= 1, part.height >= 1 else { return }
        self.part = part
        self.scale = scale
        // At most 8 million pixels, which is 32 MB for the moment of the gesture.
        let wanted = scale * (pane.window?.backingScaleFactor ?? 2)
        let pixels = min(wanted, sqrt(8_000_000 / (part.width * part.height)))
        pane.effectiveAppearance.performAsCurrentDrawingAppearance { draw(part, of: pane, pixels) }
    }

    private func draw(_ part: NSRect, of pane: CodePane, _ pixels: CGFloat) {
        // The one before goes first, so that there are never two. Nothing is shown in between.
        text.contents = nil
        text.contents = Self.picture(part.size, pixels) { context in
            context.cgContext.translateBy(x: -part.minX, y: -part.minY)
            pane.textView.displayIgnoringOpacity(part, in: context)
        }
        numbers.contents = Self.picture(NSSize(width: pane.numbersWidth, height: part.height), pixels) { context in
            context.cgContext.translateBy(x: 0, y: -part.minY)
            pane.numbers.drawForPicture(part, width: pane.numbersWidth)
        }
    }

    /// Drawn straight into memory that the graphics processor reads too. A `CGImage` existed up to three times, and up to
    /// 55 MB of it stayed with the app afterwards. The y axis points down, as in the views that are drawn.
    private static func picture(_ size: NSSize, _ pixels: CGFloat, _ draw: (NSGraphicsContext) -> Void) -> IOSurface? {
        let wide = Int(ceil(size.width * pixels)), high = Int(ceil(size.height * pixels))
        guard let colors = CGColorSpace(name: CGColorSpace.displayP3),
              let surface = IOSurface(properties: [.width: wide, .height: high, .bytesPerElement: 4, .pixelFormat: kCVPixelFormatType_32BGRA]) else { return nil }
        surface.lock(options: [], seed: nil)
        defer { surface.unlock(options: [], seed: nil) }
        let layout = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        guard let context = CGContext(data: surface.baseAddress, width: wide, height: high, bitsPerComponent: 8, bytesPerRow: surface.bytesPerRow,
                                      space: colors, bitmapInfo: layout) else { return nil }
        context.translateBy(x: 0, y: CGFloat(high))
        context.scaleBy(x: CGFloat(wide) / size.width, y: -CGFloat(high) / size.height)
        let flipped = NSGraphicsContext(cgContext: context, flipped: true)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = flipped
        draw(flipped)
        NSGraphicsContext.restoreGraphicsState()
        if let tag = colors.copyPropertyList() { IOSurfaceSetValue(surface, kIOSurfaceColorSpace, tag) }
        return surface
    }

    /// The picture of the text, for the app's test of itself.
    var surface: IOSurface? { text.contents as? IOSurface }

    /// Moves the picture to where the text is at a size. `origin` is the top left corner of the text in this view.
    func place(_ origin: CGPoint, scale: CGFloat, sheet page: NSRect?, numbersAt x: CGFloat, numbersWidth: CGFloat) {
        func onScreen(_ rect: NSRect) -> NSRect {
            NSRect(x: origin.x + rect.minX * scale, y: bounds.height - origin.y - rect.maxY * scale, width: rect.width * scale, height: rect.height * scale)
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        text.frame = onScreen(part)
        numbers.frame = onScreen(NSRect(x: x, y: part.minY, width: numbersWidth, height: part.height))
        sheet.isHidden = page == nil
        if let page { sheet.frame = onScreen(page) }
        CATransaction.commit()
    }

    /// The colours of the page, as `SheetView` has them.
    func colorSheet() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            sheet.backgroundColor = Sheet.color.cgColor
            sheet.borderColor = Theme.separator.cgColor
            sheet.borderWidth = 0.5
        }
    }
}
