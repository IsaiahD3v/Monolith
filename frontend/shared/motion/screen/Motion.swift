import AppKit
import MonolithKit
import QuartzCore

/// A movement along the exponential ease-out, worked out once for each frame of the screen: 120 times a second on a
/// MacBook Pro, 60 on a MacBook Air.
/// Nothing runs while nothing moves.
@MainActor
final class Motion: NSObject {
    nonisolated static let seconds = 0.4
    static var isReduced: Bool {
        Theme.looks.reducedMotion || !Theme.ignoresSystem && NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    private var link: CADisplayLink?
    /// From the first frame on. What the preparations took isn't skipped, where the curve is at its fastest.
    private var start: Double?
    private let length: Double
    private let step: (Double) -> Void
    private let done: () -> Void

    /// `step` gets values from 0 to 1, always ending with 1; then comes `done`. With reduced motion, or where
    /// nobody can see it, both are called at once and there is nothing to keep.
    @discardableResult
    static func run(on view: NSView, seconds: Double = seconds, _ step: @escaping (Double) -> Void,
                    done: @escaping () -> Void = {}) -> Motion? {
        guard !isReduced, let window = view.window, window.isVisible, !window.isMiniaturized else {
            step(1)
            done()
            return nil
        }
        step(0)
        return Motion(view, seconds, step, done)
    }

    private init(_ view: NSView, _ length: Double, _ step: @escaping (Double) -> Void, _ done: @escaping () -> Void) {
        self.length = length
        self.step = step
        self.done = done
        super.init()
        let link = view.displayLink(target: self, selector: #selector(frame(_:)))
        // Without this macOS may save power with fewer.
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.link = link
        // The link sleeps when the window is covered or on another desktop. The end must come all the same.
        DispatchQueue.main.asyncAfter(deadline: .now() + length + 0.2) { MainActor.assumeIsolated { self.finish() } }
    }

    @objc private func frame(_ link: CADisplayLink) {
        let start = self.start ?? link.timestamp
        self.start = start
        let t = (link.targetTimestamp - start) / length
        if t >= 1 { finish() } else { step(EaseOut.value(t)) }
    }

    private func finish() {
        guard link != nil else { return }
        cancel()
        step(1)
        done()
    }

    /// Stops where it is, without `done`.
    func cancel() {
        link?.invalidate()
        link = nil
    }
}
