import Foundation

/// Several cursors at once. Where each selection starts and where its moving end is are two plain lists of
/// numbers, sorted and without duplicates, so one key is one pass over them and one step for undo.
public struct Cursors: Equatable, Sendable {
    /// Where each selection was begun, and the end that moves. The same number: a cursor.
    var anchors: [Int]

    var heads: [Int]

    /// The one the text view shows itself. New ones become it.
    public var main: Int

    /// More than this many would make every key slow, and nobody keeps an eye on them.
    static let most = 5_000

    public init(_ selection: NSRange) {
        (anchors, heads, main) = ([selection.location], [selection.end], 0)
    }

    init(anchors: [Int], heads: [Int], main: Int) {
        (self.anchors, self.heads, self.main) = (anchors, heads, main)
        settle()
    }

    public var count: Int { heads.count }

    public subscript(_ i: Int) -> NSRange {
        NSRange(location: min(anchors[i], heads[i]), length: abs(anchors[i] - heads[i]))
    }

    public var ranges: [NSRange] { heads.indices.map { self[$0] } }
    public var mainRange: NSRange { self[main] }

    /// All but the main one.
    public var others: [NSRange] { heads.indices.filter { $0 != main }.map { self[$0] } }

    /// Where the moving ends stand, which is where the cursors are drawn.
    public var otherHeads: [Int] { heads.indices.filter { $0 != main }.map { heads[$0] } }

    /// Sorts, and makes one of those that overlap or stand at the same place.
    mutating func settle() {
        let order = heads.indices.sorted { (self[$0].location, self[$0].end) < (self[$1].location, self[$1].end) }
        var anchors: [Int] = [], heads: [Int] = [], main = 0
        for i in order {
            let range = self[i]
            if let last = heads.indices.last {
                let before = NSRange(location: min(anchors[last], heads[last]), length: abs(anchors[last] - heads[last]))
                if range.location < before.end || range.location == before.end && (range.length == 0 || before.length == 0) {
                    let end = max(before.end, range.end)
                    // It keeps the direction of the longer one.
                    let isBackward = before.length >= range.length ? heads[last] < anchors[last] : self.heads[i] < self.anchors[i]
                    (anchors[last], heads[last]) = isBackward ? (end, before.location) : (before.location, end)
                    if i == self.main { main = last }
                    continue
                }
            }
            if i == self.main { main = heads.count }
            anchors.append(self.anchors[i])
            heads.append(self.heads[i])
        }
        (self.anchors, self.heads, self.main) = (anchors, heads, main)
    }
}
