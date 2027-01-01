import AppKit
import MonolithKit

/// Small windows that appear and go away softly.
extension NSWindow {
    /// Lets a small window appear.
    @MainActor
    func fadeIn() {
        guard let view = contentView else { return }
        Motion.run(on: view, seconds: 0.2) { [weak self] part in self?.alphaValue = part }
    }

    @MainActor
    func fadeOut(then: @escaping () -> Void) {
        guard let view = contentView else { return then() }
        Motion.run(on: view, seconds: 0.15, { [weak self] part in self?.alphaValue = 1 - part }, done: then)
    }
}
