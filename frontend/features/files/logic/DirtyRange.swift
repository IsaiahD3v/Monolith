import Foundation

/// The one stretch of a text that covers every edit since some moment. Two texts that differ only inside it
/// needn't be compared or copied.
struct DirtyRange: Equatable {
    private(set) var start = 0
    /// How long the stretch was then, and is now.
    private(set) var oldLength = 0, newLength = 0
    private var isEmpty = true

    init() {}
    init(whole old: Int, _ new: Int) { (oldLength, newLength, isEmpty) = (old, new, false) }

    mutating func replaced(_ old: NSRange, newLength added: Int) {
        if isEmpty {
            (start, oldLength, newLength, isEmpty) = (old.location, old.length, added, false)
            return
        }
        let from = min(start, old.location), to = max(start + newLength, old.end)
        oldLength += (start - from) + (to - (start + newLength))
        newLength = to - from + added - old.length
        start = from
    }
}
