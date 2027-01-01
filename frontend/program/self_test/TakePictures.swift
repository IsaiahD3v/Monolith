import AppKit
import MonolithKit

/// Takes a picture of the window.
extension SnapshotRun {
    /// Two pictures: the screen as the user sees it, and in `drawn` what the views draw themselves. The second
    /// needs no permission, but lacks what the system adds: glass, materials, shadows.
    func picture(_ name: String, of window: NSWindow? = nil) async {
        await pause(0.4) // for the colours and the system's animations
        pictures += 1
        let file = "/" + String(format: "%02d", pictures) + "-" + name + ".png"
        draw(window ?? main, withPanels: window == nil, to: folder + "/drawn" + file)
        await photograph(window ?? main, to: folder + file)
    }

    private func photograph(_ window: NSWindow, to file: String) async {
        guard let screen = NSScreen.screens.first?.frame else { return }
        let area = window.frame.insetBy(dx: -24, dy: -24).intersection(screen)
        let place = [area.minX, screen.maxY - area.maxY, area.width, area.height].map { String(Int($0)) }
        _ = await tool("/usr/sbin/screencapture", ["-x", "-R" + place.joined(separator: ","), file])
    }

    private func draw(_ window: NSWindow, withPanels: Bool, to file: String) {
        guard let picture = image(of: window) else { return }
        if withPanels, let context = NSGraphicsContext(bitmapImageRep: picture) {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            for panel in NSApplication.shared.windows where panel !== window && panel.isVisible && panel.frame.intersects(window.frame) {
                _ = image(of: panel)?.draw(in: panel.frame.offsetBy(dx: -window.frame.minX, dy: -window.frame.minY))
            }
            NSGraphicsContext.restoreGraphicsState()
        }
        try? picture.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: file))
    }

    /// The window with its title bar.
    func image(of window: NSWindow) -> NSBitmapImageRep? {
        guard let frame = window.contentView?.superview, let image = frame.bitmapImageRepForCachingDisplay(in: frame.bounds) else { return nil }
        frame.cacheDisplay(in: frame.bounds, to: image)
        return image
    }
}
