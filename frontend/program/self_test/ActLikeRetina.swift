import AppKit
import ObjectiveC

/// GitHub's Macs have no Retina screen, and there each picture takes four times as much memory. This makes every
/// window of the test say that it is on one, so that layers draw as large as they would there.
@MainActor
enum ActLikeRetina {
    static func start() {
        let two: @convention(block) (AnyObject) -> CGFloat = { _ in 2 }
        for type in [NSWindow.self, NSScreen.self] as [AnyClass] {
            if let method = class_getInstanceMethod(type, NSSelectorFromString("backingScaleFactor")) {
                method_setImplementation(method, imp_implementationWithBlock(two))
            }
        }
        let name = NSSelectorFromString("setContentsScale:")
        if let method = class_getInstanceMethod(CALayer.self, name) {
            typealias Set = @convention(c) (AnyObject, Selector, CGFloat) -> Void
            let old = unsafeBitCast(method_getImplementation(method), to: Set.self)
            let set: @convention(block) (AnyObject, CGFloat) -> Void = { layer, _ in old(layer, name, 2) }
            method_setImplementation(method, imp_implementationWithBlock(set))
        }
        for window in NSApplication.shared.windows {
            if let layer = window.contentView?.superview?.layer { enlarge(layer) }
        }
    }

    /// macOS makes a window fit on the screen. This Mac's may be smaller than the one that is measured.
    static func allowAnySize() {
        let same: @convention(block) (AnyObject, NSRect, NSScreen?) -> NSRect = { _, rect, _ in rect }
        if let method = class_getInstanceMethod(NSWindow.self, #selector(NSWindow.constrainFrameRect(_:to:))) {
            method_setImplementation(method, imp_implementationWithBlock(same))
        }
    }

    private static func enlarge(_ layer: CALayer) {
        layer.contentsScale = 2
        if layer.contents != nil { layer.setNeedsDisplay() }
        layer.sublayers?.forEach { enlarge($0) }
    }
}
