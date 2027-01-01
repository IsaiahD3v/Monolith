import Foundation

/// Decides which part of a text to colour next and keeps the colours of that part only: what is on
/// screen plus a margin. They are one flat array of numbers, thrown away with the plan.
///
/// - A slice starts where the core can't be in the middle of a string or comment: after a line known to
///   end in plain code. After a jump there is no such line, so the slice starts at the top of the file,
///   or in a very large one at the nearest line above that looks like a new start.
/// - After an edit only the changed lines are asked for again, with a few below them. As soon as one of those
///   ends in plain code and has its old colours, everything further down is still right.
/// - An answer for an older text is dropped. Until the next one, the old colours move along with the text.
///
/// The core never lets a token span lines, so only strings and comments that reach the end of a line
/// can go on in the next one.
public struct HighlightPlan: Sendable {
    public struct Request: Equatable, Sendable {
        /// The text to send.
        public let range: NSRange
        /// Where the colours start that are worth keeping. What is before only gives the core its bearings.
        let from: Int
        /// The changed lines, if this is about them.
        let repairs: NSRange?
        let revision: Int
    }

    static let margin = 6_000

    /// Up to here a jump is coloured from the top of the file, which is exact.
    static let exactLimit = 200_000

    /// How much below changed lines is read to see whether their change went further.
    static let look = 600

    /// The core takes at most 2 MiB, and a UTF-16 unit is at most 3 bytes of UTF-8.
    static let maxSlice = 600_000

    /// start, length, kind, start, length, kind, ... in order, without overlaps.
    var tokens: [Int32] = []

    /// The part with final colours.
    public var window = NSRange(location: 0, length: 0)

    /// A line start, not after the end of the window, that isn't inside a string or comment.
    var safe: Int?

    /// Changed lines inside the window that haven't been coloured again.
    var dirty: NSRange?

    var revision = 0
    var waiting: Request?
    public init() {}

    /// Forgets which part is done, so it is asked for again. For a new core or language.
    public mutating func restart() {
        revision += 1
        waiting = nil
        window = NSRange(location: 0, length: 0)
        safe = nil
        dirty = nil
    }

    /// Calls `body` for every coloured piece that touches `range`.
    public func forEachToken(in range: NSRange, _ body: (NSRange, _ kind: Int) -> Void) {
        var i = firstToken(endingAfter: range.location)
        while i < tokens.count, tokens[i] < range.end {
            body(NSRange(location: Int(tokens[i]), length: Int(tokens[i + 1])), Int(tokens[i + 2]))
            i += 3
        }
    }
}
