import Foundation

/// One more cursor: at a place, on the next line, or at the same name.
extension Cursors {
    /// Adds one and makes it the main one.
    public mutating func add(_ range: NSRange) {
        guard count < Self.most else { return }
        anchors.append(range.location)
        heads.append(range.end)
        main = heads.count - 1
        settle()
    }

    /// A click with Option: a cursor more, or one fewer where one stands already.
    public mutating func toggle(at offset: Int) {
        if count > 1, let i = heads.indices.first(where: { self[$0] == NSRange(location: offset, length: 0) }) {
            anchors.remove(at: i)
            heads.remove(at: i)
            main = min(main > i ? main - 1 : main, heads.count - 1)
        } else {
            add(NSRange(location: offset, length: 0))
        }
    }

    /// A cursor in the line above the first one or below the last one, in the same column. False at the edge.
    public mutating func addLine(above: Bool, lines: LineIndex) -> Bool {
        let from = above ? heads[0] : heads[count - 1]
        let line = lines.line(at: from) + (above ? -1 : 1)
        guard (1...lines.lineCount).contains(line) else { return false }
        add(NSRange(location: lines.offset(line: line, column: lines.column(at: from)), length: 0))
        return true
    }

    /// Selects the name at each cursor. Once something is selected: also the next place with the same text,
    /// going on from the start after the end. False if there is no other.
    public mutating func addNext(in text: NSString) -> Bool {
        if mainRange.length == 0 { return selectNames(in: text) }
        let find = text.substring(with: mainRange)
        let all = NSRange(location: 0, length: text.length)
        let after = NSRange(location: mainRange.end, length: text.length - mainRange.end)
        for area in [after, all] {
            let found = TextEdit.ranges(of: find, in: text, area, matchCase: true, limit: count + 1)
            if let next = found.first(where: { !ranges.contains($0) }) {
                add(next)
                return true
            }
        }
        return false
    }

    /// Selects every place with the text of the main selection, or with the name at the main cursor.
    public mutating func addAll(in text: NSString) -> Bool {
        if mainRange.length == 0, !selectNames(in: text) { return false }
        let find = text.substring(with: mainRange), place = mainRange
        let found = TextEdit.ranges(of: find, in: text, NSRange(location: 0, length: text.length), matchCase: true, limit: Self.most)
        self = Cursors(anchors: found.map(\.location), heads: found.map(\.end), main: found.firstIndex(of: place) ?? 0)
        return true
    }

    private mutating func selectNames(in text: NSString) -> Bool {
        guard TextPlaces.name(at: heads[main], in: text) != nil else { return false }
        for i in heads.indices where anchors[i] == heads[i] {
            if let name = TextPlaces.name(at: heads[i], in: text) { (anchors[i], heads[i]) = (name.location, name.end) }
        }
        settle()
        return true
    }
}
