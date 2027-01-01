import Foundation

/// Every shortcut, in the groups that the window under Help shows. Those of the menus come from the commands
/// themselves, so the list can't say anything else than the menus.
public enum ShortcutList {
    public struct Line: Identifiable, Equatable, Sendable {
        public let title, keys: String
        public var id: String { title }
    }

    public struct Group: Identifiable, Equatable, Sendable {
        public let title: String
        public let lines: [Line]
        public var id: String { title }
    }

    public static let all: [Group] = Command.menus.compactMap { menu, items in
        let lines = items.compactMap { command in command.flatMap { command in command.shortcut.map { Line(title: command.title, keys: $0.text) } } }
        return lines.isEmpty ? nil : Group(title: menu.rawValue, lines: lines)
    } + [
        Group(title: "In the File Tree", lines: [
            Line(title: "Rename", keys: "↩"),
            Line(title: "Open", keys: "⌘↓"),
            Line(title: "Move to Trash", keys: "⌘⌫"),
            Line(title: "Close or open a folder", keys: "← →"),
            Line(title: "Quick look", keys: "Hold Space"),
            Line(title: "Open beside the file on show", keys: "Drag onto the code"),
        ]),
        Group(title: "In the Code", lines: [
            Line(title: "Larger or smaller", keys: "Pinch"),
            Line(title: "Go to the definition of a name", keys: "⌘ Click"),
            Line(title: "Show the block of a bracket", keys: "⌘ Double-click"),
            Line(title: "Add a cursor", keys: "⌥ Click"),
            Line(title: "Back to one cursor", keys: "esc"),
        ]),
    ]

    /// The lines with these words in them, or with these keys. A group's name finds all of it.
    public static func find(_ text: String) -> [Group] {
        let words = text.split(whereSeparator: \.isWhitespace)
        guard !words.isEmpty else { return all }
        return all.compactMap { group in
            let lines = group.lines.filter { line in
                words.allSatisfy { "\(group.title) \(line.title) \(line.keys)".range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
            }
            return lines.isEmpty ? nil : Group(title: group.title, lines: lines)
        }
    }

    /// In two columns, in order and about equally long.
    public static func columns(_ groups: [Group]) -> (left: [Group], right: [Group]) {
        // A title takes as much room as two lines.
        let sizes = groups.map { $0.lines.count + 2 }, total = sizes.reduce(0, +)
        var left = 0, best = (count: groups.count, longest: total)
        for count in groups.indices {
            left += sizes[count]
            if max(left, total - left) < best.longest { best = (count + 1, max(left, total - left)) }
        }
        return (Array(groups.prefix(best.count)), Array(groups.dropFirst(best.count)))
    }
}

extension Command.Shortcut {
    /// As the menus write it: ⌃⌥⇧⌘ and then the key.
    public var text: String {
        let names = ["\u{F700}": "↑", "\u{F701}": "↓", "\u{F702}": "←", "\u{F703}": "→", "\t": "⇥"]
        return (control ? "⌃" : "") + (option ? "⌥" : "") + (shift ? "⇧" : "") + (command ? "⌘" : "") + (names[key] ?? key.uppercased())
    }
}
