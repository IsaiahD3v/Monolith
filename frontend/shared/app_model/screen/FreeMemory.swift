import AppKit

/// Gives memory back to macOS after something large was closed, or after a pinch or a slide. What is freed otherwise stays with the app, in
/// pages that nobody uses.
@MainActor
enum FreeMemory {
    private static var waiting: Task<Void, Never>?

    /// Once it has been quiet for a moment, and not on the main thread.
    static func soon() {
        waiting?.cancel()
        waiting = Task {
            try? await Task.sleep(for: .seconds(1))
            if !Task.isCancelled { DispatchQueue.global(qos: .utility).async { malloc_zone_pressure_relief(nil, 0) } }
        }
    }

    /// Call before a view draws. Our colours are Display P3, and for those macOS would keep the letters with 16 bits for
    /// each colour: 15 MB for a page on a Retina screen, and several of them while its size changes. 8 bits look the same.
    static func keepSmall(_ view: NSView) {
        for layer in view.layer?.sublayers ?? [] where !(layer.delegate is NSView) {
            if layer.contentsFormat != .RGBA8Uint { layer.contentsFormat = .RGBA8Uint }
        }
    }

    /// Drops the pictures of views that are out of sight. They draw themselves again when they come back.
    static func dropPictures(of view: NSView) {
        view.needsDisplay = true
        if let layer = view.layer { drop(layer) }
        view.subviews.forEach { dropPictures(of: $0) }
    }

    private static func drop(_ layer: CALayer) {
        if layer.contents != nil {
            layer.contents = nil
            layer.setNeedsDisplay()
        }
        layer.sublayers?.forEach { drop($0) }
    }
}
