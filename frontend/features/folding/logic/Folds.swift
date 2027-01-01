import Foundation

/// The parts of a text that are folded away: sorted ranges that never touch. The text itself stays as it is,
/// so saving, searching and undo know nothing about folding. With nothing folded this is an empty list.
public struct Folds: Equatable, Sendable {
    public private(set) var ranges: [NSRange] = []
    public init() {}
    public var isEmpty: Bool { ranges.isEmpty }

    /// The fold that hides the character at `offset`.
    public func fold(at offset: Int) -> NSRange? {
        var low = 0, high = ranges.count
        while low < high {
            let middle = (low + high) / 2
            if ranges[middle].end <= offset { low = middle + 1 } else { high = middle }
        }
        return low < ranges.count && ranges[low].location <= offset ? ranges[low] : nil
    }

    /// The fold a cursor at `offset` would be hidden in. Before the first folded character it is still in sight.
    public func fold(around offset: Int) -> NSRange? { offset > 0 ? fold(at: offset - 1) : nil }

    /// Folds inside the new one become part of it.
    public mutating func add(_ range: NSRange) {
        guard range.length > 0 else { return }
        let touching = ranges.filter { $0.location <= range.end && $0.end >= range.location }
        let start = min(range.location, touching.first?.location ?? .max), end = max(range.end, touching.last?.end ?? 0)
        ranges.removeAll { $0.location <= range.end && $0.end >= range.location }
        let place = ranges.firstIndex { $0.location > start } ?? ranges.count
        ranges.insert(NSRange(location: start, length: end - start), at: place)
    }

    public mutating func remove(_ range: NSRange) { ranges.removeAll { $0 == range } }
    public mutating func removeAll() { ranges = [] }

    /// Follows an edit. A fold whose own text changed, or got longer at its end, opens; these are returned, as places in the new text.
    public mutating func replaced(_ old: NSRange, newLength: Int) -> [NSRange] {
        if ranges.isEmpty { return [] }
        let delta = newLength - old.length
        var opened: [NSRange] = []
        ranges = ranges.compactMap { fold in
            if old.end <= fold.location { return NSRange(location: fold.location + delta, length: fold.length) }
            if old.location > fold.end { return fold }
            let start = min(fold.location, old.location), end = max(fold.end, old.end) + delta
            opened.append(NSRange(location: start, length: end - start))
            return nil
        }
        return opened
    }
}
