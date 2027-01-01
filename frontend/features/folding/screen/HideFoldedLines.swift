import AppKit
import MonolithKit

/// Hides folded lines from the layout, not from the text: their letters become no glyphs, and their rows have
/// no height. Made at the first fold. `LetterShaper` carries it out.
final class Folding {
    var folds = Folds()
    /// Folds that opened because their text changed, to be laid out again once the edit is done.
    private var opened: [NSRange] = []

    static let mark = "···"

    /// Bookkeeping for every change to the text. It must not touch the layout manager.
    func replaced(_ old: NSRange, newLength: Int) {
        let delta = newLength - old.length
        opened = opened.map { $0.location >= old.end ? NSRange(location: $0.location + delta, length: $0.length) : $0 }
        opened += folds.replaced(old, newLength: newLength)
    }

    /// True: some opened.
    func layOutOpened(_ layout: NSLayoutManager) -> Bool {
        let ranges = opened
        opened = []
        ranges.forEach { refresh($0, layout) }
        return !ranges.isEmpty
    }

    func refresh(_ range: NSRange, _ layout: NSLayoutManager) {
        let all = NSRange(location: 0, length: layout.textStorage?.length ?? 0)
        // One further on both sides: the rows beside it move.
        let range = NSIntersectionRange(NSRange(location: max(0, range.location - 1), length: range.length + 2), all)
        guard range.length > 0 else { return }
        layout.invalidateGlyphs(forCharacterRange: range, changeInLength: 0, actualCharacterRange: nil)
        layout.invalidateLayout(forCharacterRange: range, actualCharacterRange: nil)
        layout.invalidateDisplay(forCharacterRange: range)
    }

    /// Something between two places is folded.
    func touches(_ first: Int, _ last: Int) -> Bool { folds.ranges.contains { $0.location <= last && $0.end > first } }

    /// Turns folded letters into nothing.
    func hide(_ properties: inout [NSLayoutManager.GlyphProperty], _ places: UnsafePointer<Int>, _ text: NSString) {
        var fold: NSRange?
        for i in properties.indices {
            let place = places[i]
            if fold == nil || place >= fold!.end { fold = folds.fold(at: place) }
            // The ends of lines stay, so that the text system still finds every line.
            if fold != nil, place < text.length, text.character(at: place) != 10 { properties[i] = .null }
        }
    }
}
