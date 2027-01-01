import Foundation

/// Comments lines, or removes the comments.
extension EditPlan {
    /// Comments the selected lines, or removes the comments when every line has one. Nil if the language has none.
    public static func toggleComment(_ text: NSString, _ selection: NSRange, lines: LineIndex,
                                     language: String?) -> EditPlan? {
        guard let language, let mark = Language.comment(language) else { return nil }
        let touched = touchedLines(selection, lines)
        let open = Array(mark.open.utf16), close = Array(mark.close.utf16)

        /// The text of a line without its surrounding blanks.
        func content(_ line: Int) -> (start: Int, units: ArraySlice<UInt16>) {
            let range = lines.range(ofLine: line)
            let units = text.units(range)
            guard let first = units.firstIndex(where: { !isBlank($0) && $0 != 10 }),
                  let last = units.lastIndex(where: { !isBlank($0) && $0 != 10 }) else { return (range.location, []) }
            return (range.location, units[first...last])
        }
        var all = touched.map(content)
        if all.contains(where: { !$0.units.isEmpty }) { all.removeAll { $0.units.isEmpty } }

        var edits: [TextEdit] = []
        let commented = all.allSatisfy {
            $0.units.starts(with: open) && $0.units.count >= open.count + close.count
                && $0.units.reversed().starts(with: close.reversed())
        }
        if commented {
            for line in all {
                var first = open.count, last = close.count
                let inner = line.units.dropFirst(open.count).dropLast(close.count)
                let after = line.start + line.units.startIndex + open.count
                if after < text.length, text.character(at: after) == space { first += 1 }     // may end the line
                if !close.isEmpty, inner.count > 1, inner.last == space { last += 1 }
                edits.append(TextEdit(NSRange(location: line.start + line.units.startIndex, length: first), ""))
                if !close.isEmpty {
                    edits.append(TextEdit(NSRange(location: line.start + line.units.endIndex - last, length: last), ""))
                }
            }
        } else {
            let column = all.map { $0.units.startIndex }.min() ?? 0
            for line in all {
                if !close.isEmpty, contains(line.units, close) { return nil }     // it would end the comment too early
                edits.append(TextEdit(NSRange(location: line.start + column, length: 0), mark.open + " "))
                if !close.isEmpty {
                    edits.append(TextEdit(NSRange(location: line.start + max(column, line.units.endIndex), length: 0),
                                          " " + mark.close))
                }
            }
        }
        return spanning(edits.reversed(), selection, lines, touched)
    }

    static func contains(_ units: ArraySlice<UInt16>, _ part: [UInt16]) -> Bool {
        units.indices.contains { units[$0...].starts(with: part) }
    }
}
