import Foundation

/// Control-Tab: goes through the recent files in an order that stays as it is until Control is let go.
public struct RecentCycle: Equatable, Sendable {
    private let paths: [String]
    private var at = 0

    /// `paths`: the one on show first, then the one used last. Nil if there is nothing to go to.
    public init?(_ paths: [String]) {
        guard paths.count > 1 else { return nil }
        self.paths = paths
    }

    public mutating func next(backwards: Bool) -> String {
        at = (at + (backwards ? paths.count - 1 : 1)) % paths.count
        return paths[at]
    }
}
