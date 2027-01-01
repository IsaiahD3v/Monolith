import Foundation

/// The one curve of every movement in Monolith: an exponential ease-out, 1 − 2^(−10t). It is off the line at once,
/// at its fastest in the first frame, and then settles ever more softly.
public enum EaseOut {
    /// The bare formula ends at 1023/1024. Divided by that it ends at 1, without a last little jump.
    static let whole: Double = 1 - pow(2.0, -10.0)

    /// How far a movement is, 0 to 1, when `t` of its time (0 to 1) has passed.
    public static func value(_ t: Double) -> Double {
        if t >= 1 { return 1 }
        // Also for what is no number.
        guard t > 0 else { return 0 }
        return min((1 - pow(2.0, -10.0 * t)) / whole, 1)
    }

    /// The nearest place that the screen can show: half points on a Retina screen.
    public static func place(_ part: Double, from start: Double, to end: Double, pixelsPerPoint: Double) -> Double {
        let pixels = max(pixelsPerPoint, 1)
        return ((start + (end - start) * part) * pixels).rounded() / pixels
    }
}
