import Foundation

/// Says when waiting output may be fed: as soon as it is there. Drawing isn't its
/// business: macOS does that once per refresh, however often something was fed. Only output that takes long to read in waits for the next refresh,
/// so that the rest of the app always has half of the time. Nothing is scheduled while nothing waits.
public struct FeedPacer {
    public static let interval = 1.0 / 60
    /// The most seconds to spend feeding in one interval, for all terminals together.
    public static let budget = 0.008

    private var began = -Double.infinity
    private var spent = 0.0
    private var isScheduled = false

    public init() {}

    /// While nobody sees it, output is gathered for so long. The program doesn't notice: the core holds much more.
    public static let unseen = 0.25

    /// Seconds to wait before the next feed, or nil if one is coming already.
    public mutating func request(now: Double, isSeen: Bool = true) -> Double? {
        if isScheduled { return nil }
        isScheduled = true
        if !isSeen { return Self.unseen }
        return left(now: now) > 0 ? 0 : max(0, began + Self.interval - now)
    }

    /// How many seconds feeding may take now.
    public mutating func left(now: Double) -> Double {
        if now - began >= Self.interval { (began, spent) = (now, 0) }
        return max(0, Self.budget - spent)
    }

    /// Call when feeding ends.
    public mutating func fed(from start: Double, to now: Double) {
        spent += now - start
        isScheduled = false
    }
}
