import Foundation

/// Replacing a plain text in a part of another one.
extension TextEdit {
    /// The edits that replace `find` everywhere in `range`, from the last one to the first.
    public static func replacing(_ find: String, with new: String, in text: NSString, _ range: NSRange, matchCase: Bool) -> [TextEdit] {
        ranges(of: find, in: text, range, matchCase: matchCase).reversed().map { TextEdit($0, new) }
    }

    /// Where `find` stands in `range`, from the first to the last.
    static func ranges(of find: String, in text: NSString, _ range: NSRange, matchCase: Bool, limit: Int = .max) -> [NSRange] {
        guard !find.isEmpty else { return [] }
        var found: [NSRange] = [], from = range.location
        while from < range.end, found.count < limit {
            let next = text.range(of: find, options: matchCase ? .literal : [.literal, .caseInsensitive],
                                  range: NSRange(location: from, length: range.end - from))
            if next.location == NSNotFound || next.length == 0 { break }
            found.append(next)
            from = next.end
        }
        return found
    }
}
