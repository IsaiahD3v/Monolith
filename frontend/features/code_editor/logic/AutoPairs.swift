import Foundation

/// Closing brackets and quotes that are added for the user. They must never get in the way, so one is added
/// only where nothing follows, and typing it or deleting its partner treats the two as one.
public struct AutoPairs: Sendable {
    /// Pairs the user hasn't finished yet, innermost last. A bracket the user typed is never skipped over.
    private var pairs: [(open: Int, close: Int)] = []

    public init() {}

    /// What a typed character does. Nil: insert it as usual.
    public mutating func typed(_ typed: String, _ text: NSString, _ selection: NSRange,
                               lines: LineIndex, language: String?) -> EditPlan? {
        guard typed.utf16.count == 1, let unit = typed.utf16.first else { return nil }
        let at = selection.location
        let next = selection.end < text.length ? text.character(at: selection.end) : 10
        if selection.length == 0, let pair = pairs.last, pair.close == at, next == unit {
            return EditPlan([], NSRange(location: at + 1, length: 0))
        }

        let closer: UInt16
        if let bracket = closers[unit] {
            closer = bracket
        } else if Language.quotes(language).utf16.contains(unit) {
            closer = unit
        } else {
            return nil
        }
        let close = String(decoding: [closer], as: UTF16.self)
        let isQuote = closer == unit

        if selection.length > 0 {
            if isQuote, lines.line(at: at) != lines.line(at: selection.end) { return nil }
            return EditPlan([TextEdit(NSRange(location: selection.end, length: 0), close),
                             TextEdit(NSRange(location: at, length: 0), typed)],
                            NSRange(location: at + 1, length: selection.length))
        }

        guard isBlank(next) || next == 10 || ")]},;:".utf16.contains(next) else { return nil }
        let line = lines.range(ofLine: lines.line(at: at))
        if line.length > 5_000 { return nil }
        let before = text.units(NSRange(location: line.location, length: at - line.location))
        if isQuote {
            if let last = before.last, last == unit || last == backslash || isWord(last) { return nil }
            // An odd number of quotes before the cursor: this one ends a string.
            if before.filter({ $0 == unit }).count % 2 == 1 { return nil }
        } else if next == closer {
            let all = text.units(line)
            if all.filter({ $0 == closer }).count > all.filter({ $0 == unit }).count { return nil }
        }
        return EditPlan([TextEdit(selection, typed + close)], NSRange(location: at + 1, length: 0), opened: at)
    }

    /// Delete between an added pair removes both. Nil: delete as usual.
    public func backspace(_ selection: NSRange) -> EditPlan? {
        guard selection.length == 0, let pair = pairs.last,
              pair.open == selection.location - 1, pair.close == selection.location else { return nil }
        return EditPlan([TextEdit(NSRange(location: pair.open, length: 2), "")],
                        NSRange(location: pair.open, length: 0))
    }

    /// Call after a plan from `typed` was applied.
    public mutating func applied(_ plan: EditPlan) {
        if let open = plan.opened { pairs.append((open, open + 1)) }
    }

    /// Call after every change to the text.
    public mutating func replaced(_ old: NSRange, newLength: Int) {
        let delta = newLength - old.length
        pairs = pairs.compactMap { pair in
            if old.end <= pair.open { return (pair.open + delta, pair.close + delta) }
            if old.location > pair.open, old.end <= pair.close { return (pair.open, pair.close + delta) }
            return old.location > pair.close ? pair : nil
        }
    }

    /// Call when the cursor moved. Leaving a pair finishes it.
    public mutating func cursorMoved(to selection: NSRange) {
        if pairs.isEmpty { return }
        pairs.removeAll { selection.location <= $0.open || selection.end > $0.close }
    }

    private func isWord(_ unit: UInt16) -> Bool {
        guard let scalar = Unicode.Scalar(unit) else { return true }
        return scalar == "_" || CharacterSet.alphanumerics.contains(scalar)
    }
}
