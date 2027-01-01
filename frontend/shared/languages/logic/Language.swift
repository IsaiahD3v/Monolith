import Foundation

/// The few facts about a language that typing needs. Its colours and how to run it are the core's business.
/// Language ids are the core's.
public enum Language {
    /// How a line becomes a comment. `close` is empty when the comment runs to the end of the line.
    static func comment(_ language: String) -> (open: String, close: String)? {
        switch language {
        case "python", "shell", "zsh", "fish", "ruby", "perl", "r", "julia", "elixir", "yaml", "toml", "config",
             "makefile", "dockerfile", "graphql", "terraform", "cmake", "powershell":
            return ("#", "")
        case "lua", "haskell", "sql", "applescript": return ("--", "")
        case "latex", "erlang": return ("%", "")
        case "html", "xml", "markdown", "vue", "svelte": return ("<!--", "-->")
        case "css": return ("/*", "*/")
        case "ocaml": return ("(*", "*)")
        case "text", "json", "csv", "diff": return nil
        default: return ("//", "")
        }
    }

    static func colonIndents(_ language: String?) -> Bool { language == "python" || language == "yaml" }

    /// The quotes that come in pairs. Prose gets none, and a single quote isn't a pair everywhere:
    /// Rust uses it for lifetimes, Haskell and OCaml as part of names.
    static func quotes(_ language: String?) -> String {
        switch language {
        case nil, "text", "markdown", "csv", "diff", "latex": return ""
        case "javascript", "jsx", "typescript", "tsx", "go", "shell", "zsh": return "\"'`"
        case "rust", "haskell", "swift", "json", "ocaml", "applescript": return "\""
        default: return "\"'"
        }
    }

    /// Text for people, not code.
    public static func isProse(_ language: String?) -> Bool {
        ["markdown", "text", "latex"].contains(language ?? "text")
    }

    /// One step of indentation: what the file uses already, otherwise what the language is known for.
    /// `width`: the user's setting, for a file that shows nothing.
    public static func indentUnit(_ text: NSString, language: String?, width: Int = 4) -> String {
        if language == "makefile" { return "\t" }
        let head = text.units(NSRange(location: 0, length: min(text.length, 60_000)))
        var tabs = 0, steps: [Int: Int] = [:], previous = 0
        for line in head.split(separator: 10).prefix(2_000) {
            if line.first == tab { tabs += 1; continue }
            let width = line.prefix { $0 == space }.count
            if width == line.count { continue }                       // blank
            if width > previous, [2, 3, 4, 8].contains(width - previous) { steps[width - previous, default: 0] += 1 }
            previous = width
        }
        let best = steps.max { ($0.value, -$0.key) < ($1.value, -$1.key) }
        if tabs > (best?.value ?? 0) { return "\t" }
        if let best { return String(repeating: " ", count: best.key) }
        switch language {
        case "go": return "\t"
        case "javascript", "jsx", "typescript", "tsx", "vue", "svelte", "json", "html", "xml", "css", "scss", "yaml",
             "ruby", "dart", "scala", "elixir", "lua": return "  "
        default: return String(repeating: " ", count: width)
        }
    }
}
