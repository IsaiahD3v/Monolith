// Monolith's own movement, for SwiftUI.

import AppKit
import MonolithKit
import SwiftUI

extension Motion {
    /// The exponential ease-out for SwiftUI, which wants its own kind of curve.
    static var curve: Animation { Animation(EaseOutAnimation(seconds: seconds)) }
}

private struct EaseOutAnimation: CustomAnimation {
    let seconds: Double

    func animate<V: VectorArithmetic>(value: V, time: TimeInterval, context: inout AnimationContext<V>) -> V? {
        time >= seconds ? nil : value.scaled(by: EaseOut.value(time / seconds))
    }
}
