import Foundation

/// What is on each tab. The name that the user gave; else the program that runs in it; else "Terminal", with a
/// number as soon as there are two.
extension TerminalPanelModel {
    mutating func nameTabs() {
        let shells = tabs.indices.filter { tabs[$0].kind == .shell }
        if shells.count == 1 { tabs[shells[0]].number = 1 }
        for index in tabs.indices {
            let tab = tabs[index]
            let own = tab.kind == .run ? tab.run : tab.program ?? (shells.count > 1 ? "Terminal \(tab.number)" : "Terminal")
            tabs[index].title = tab.given ?? own
        }
    }

    /// The smallest number that no shell has.
    func freeNumber() -> Int {
        let taken = Set(tabs.filter { $0.kind == .shell }.map(\.number))
        return (1...).first { !taken.contains($0) } ?? 1
    }

    /// The user typed a name. It stays, whatever runs in the tab. An empty one gives the tab its own name back.
    public mutating func rename(_ id: Int, to name: String) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        // Left as it was: then it isn't a name of the user's.
        if name == tabs[index].title { return }
        tabs[index].given = name.isEmpty ? nil : String(name.prefix(60))
        nameTabs()
    }

    /// What runs in front in a shell now, or `nil` when it waits for a command. Returns true if that is new.
    public mutating func runs(_ program: String?, in id: Int) -> Bool {
        guard let index = tabs.firstIndex(where: { $0.id == id }), tabs[index].program != program else { return false }
        tabs[index].program = program
        nameTabs()
        return true
    }
}

/// The name of a program from the words it was started with.
public enum ProgramName {
    /// They run a file, and its name says more than theirs.
    private static let interpreters: Set<String> = ["python", "node", "ruby", "perl", "php", "lua", "bash", "sh", "zsh", "fish", "deno", "bun", "env"]

    /// `["/usr/bin/python3", "-u", "server.py"]` is "server.py".
    public static func of(_ words: [String]) -> String? {
        guard let first = words.first.map(bare), !first.isEmpty else { return nil }
        let plain = first.lowercased().prefix { !$0.isNumber && $0 != "." }
        guard interpreters.contains(String(plain)) else { return first }
        var rest = words.dropFirst()
        while let word = rest.popFirst() {
            if word == "-m", let module = rest.first { return module }
            if word == "-c" || word == "-e" { return first }
            if !word.hasPrefix("-"), word != "run" { return bare(word) }
        }
        return first
    }

    /// Without the folder, and without the dash in front of a login shell.
    private static func bare(_ word: String) -> String {
        let name = word.split(separator: "/").last.map(String.init) ?? ""
        return name.hasPrefix("-") ? String(name.dropFirst()) : name
    }
}
