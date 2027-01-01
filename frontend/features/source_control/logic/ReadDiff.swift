import Foundation

/// One line of a difference, as it is shown.
public struct DiffRow: Equatable, Sendable, Identifiable {
    public enum Kind: Sendable { case gap, same, added, removed, note }

    public let id: Int
    public let kind: Kind
    /// The line in the file before, and after.
    public let old: Int?
    public let new: Int?
    public let text: String
    /// What exactly changed in the line, in letters, where a line was replaced by a similar one.
    public var strong: Range<Int>?
}

/// Reads what `git diff` says.
public enum DiffReader {
    /// More lines than this nobody reads here.
    static let mostRows = 5000

    public static func rows(_ diff: String) -> [DiffRow] {
        var rows: [DiffRow] = []
        var old = 0, new = 0, isInside = false
        // Lines of the file can end in \r\n, which Swift takes for one letter.
        for part in diff.utf8.split(separator: 10, omittingEmptySubsequences: false) {
            var line = Substring(String(decoding: part, as: UTF8.self))
            if line.unicodeScalars.last == "\r" { line = line.unicodeScalars.dropLast().isEmpty ? "" : Substring(String(line.unicodeScalars.dropLast())) }
            func add(_ kind: DiffRow.Kind, _ text: String, old: Int? = nil, new: Int? = nil) {
                rows.append(DiffRow(id: rows.count, kind: kind, old: old, new: new, text: text))
            }
            if line.hasPrefix("@@"), let start = starts(line) {
                // Where nothing is left out before the first lines, nothing needs to say so.
                if isInside || max(start.old, start.new) > 1 { add(.gap, start.place) }
                (old, new, isInside) = (start.old, start.new, true)
                continue
            }
            guard isInside else {
                if line.hasPrefix("Binary files") { add(.note, "This isn’t text, so there is nothing to compare") }
                if line.hasPrefix("old mode") { add(.note, "Only who may run or read the file has changed") }
                continue
            }
            if rows.count >= mostRows {
                add(.note, "There is more. Open the file to see all of it.")
                break
            }
            switch line.first {
            case "+":
                add(.added, String(line.dropFirst()), new: new)
                new += 1
            case "-":
                add(.removed, String(line.dropFirst()), old: old)
                old += 1
            case " ":
                add(.same, String(line.dropFirst()), old: old, new: new)
                old += 1
                new += 1
            default: break // the end, or "No newline at end of file"
            }
        }
        // The file is renamed and nothing else, or it has other rights and new text: then the text says enough.
        if rows.contains(where: { $0.kind != .note }) { rows.removeAll { $0.kind == .note && $0.text.hasPrefix("Only") } }
        mark(&rows)
        return rows
    }

    /// `@@ -12,7 +12,9 @@ func total()`
    private static func starts(_ line: Substring) -> (old: Int, new: Int, place: String)? {
        let words = line.split(separator: " ", maxSplits: 4)
        guard words.count >= 4, let old = number(words[1]), let new = number(words[2]) else { return nil }
        return (old, new, words.count > 4 ? String(words[4]) : "")
    }

    private static func number(_ word: Substring) -> Int? { Int(word.dropFirst().prefix { $0 != "," }) }

    /// As many lines went as came in their place: each is compared with its successor.
    private static func mark(_ rows: inout [DiffRow]) {
        var at = 0
        while at < rows.count {
            let removed = rows[at...].prefix { $0.kind == .removed }.count
            let added = rows[(at + removed)...].prefix { $0.kind == .added }.count
            if removed > 0, removed == added {
                for i in at..<at + removed {
                    guard let (before, after) = difference(rows[i].text, rows[i + removed].text) else { continue }
                    rows[i].strong = before
                    rows[i + removed].strong = after
                }
            }
            at += max(removed + added, 1)
        }
    }

    /// What lies between the same start and the same end. Nil: the lines have too little in common.
    static func difference(_ a: String, _ b: String) -> (Range<Int>, Range<Int>)? {
        let a = Array(a), b = Array(b)
        guard max(a.count, b.count) < 2000 else { return nil }
        let start = zip(a, b).prefix { $0 == $1 }.count
        let end = zip(a[start...].reversed(), b[start...].reversed()).prefix { $0 == $1 }.count
        let common = a[..<start].filter { !$0.isWhitespace }.count + a[(a.count - end)...].filter { !$0.isWhitespace }.count
        guard common * 3 >= min(a.count, b.count) else { return nil }
        return (start..<(a.count - end), start..<(b.count - end))
    }
}
