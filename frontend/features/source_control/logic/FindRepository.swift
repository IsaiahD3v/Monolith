import Foundation

/// Names of repositories: finding one in the list, and making one from the name of a folder.
public enum RepositoryNames {
    /// Those with every typed word in the name or the description.
    public static func find(_ typed: String, in all: [Repository]) -> [Repository] {
        let words = typed.lowercased().split(separator: " ")
        var found = all.filter { one in
            let text = (one.name + " " + one.about).lowercased()
            return words.allSatisfy { text.contains($0) }
        }
        // Somebody else's, or one that isn't in the list: the whole name, or its address.
        if let name = whole(typed), !all.contains(where: { $0.name.lowercased() == name.lowercased() }) { found.append(Repository(name: name)) }
        return found
    }

    /// "owner/name", also out of "https://github.com/owner/name.git".
    public static func whole(_ typed: String) -> String? {
        var text = typed.trimmingCharacters(in: .whitespaces)
        for start in ["https://github.com/", "git@github.com:", "github.com/"] where text.hasPrefix(start) { text = String(text.dropFirst(start.count)) }
        if text.hasSuffix("/") { text.removeLast() }
        if text.hasSuffix(".git") { text.removeLast(4) }
        let parts = text.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        return parts.count == 2 && parts.allSatisfy(isAllowed) ? text : nil
    }

    /// Letters, digits, "-", "_" and ".", as GitHub wants it.
    public static func isAllowed(_ name: String) -> Bool {
        !name.isEmpty && name.count <= 100 && !name.hasPrefix("-") && name != "." && name != ".." && name.unicodeScalars.allSatisfy(isAllowed)
    }

    private static func isAllowed(_ letter: Unicode.Scalar) -> Bool {
        letter.isASCII && (letter.properties.isAlphabetic || ("0"..."9").contains(letter) || "-_.".unicodeScalars.contains(letter))
    }

    /// "Corner Shop" becomes "Corner-Shop".
    public static func suggestion(for folder: String) -> String {
        var out = ""
        for letter in folder.folding(options: .diacriticInsensitive, locale: nil).unicodeScalars {
            if isAllowed(letter) { out.unicodeScalars.append(letter) } else if !out.isEmpty, !out.hasSuffix("-") { out += "-" }
        }
        while out.hasPrefix("-") { out.removeFirst() }
        while out.hasSuffix("-") { out.removeLast() }
        return isAllowed(out) ? out : ""
    }

    /// GitHub's time in milliseconds since 1970.
    public static func milliseconds(_ time: String) -> Int? {
        ISO8601DateFormatter().date(from: time).map { Int($0.timeIntervalSince1970 * 1000) }
    }
}
