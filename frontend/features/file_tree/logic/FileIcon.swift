import Foundation

/// The SF Symbol for a file, by its name, and which colour it has. There are few on purpose, all of them
/// outlines: the tree stays calm.
public enum FileIcon {
    public enum Tint: Sendable { case folder, code, markup, picture, text, plain }

    /// What is a program or a script.
    static let braces = "curlybraces"
    /// What is marked up or only data: HTML, CSS, JSON and the like.
    static let tags = "chevron.left.forwardslash.chevron.right"
    private static let picture = "photo", text = "doc.text"

    public static func symbol(for name: String, kind: TreeNode.Kind) -> String {
        switch kind {
        case .folder: return "folder"
        case .brokenLink: return "questionmark.folder"
        case .file: break
        }
        if let symbol = names[name.lowercased()] { return symbol }
        guard let dot = name.lastIndex(of: ".") else { return "doc" }
        return symbols[name[name.index(after: dot)...].lowercased()] ?? "doc"
    }

    public static func tint(for name: String, kind: TreeNode.Kind) -> Tint {
        switch kind {
        case .folder: return .folder
        case .brokenLink: return .plain
        case .file:
            if name.lowercased() == "makefile" { return .text }
            return switch symbol(for: name, kind: kind) {
            case braces: .code
            case tags: .markup
            case picture: .picture
            case text: .text
            default: .plain
            }
        }
    }

    private static let symbols = map([
        (braces, """
            blood swift c h cc cpp cxx hpp hh m mm rs go java kt kts scala cs fs py pyi pyw rb php pl lua r jl dart zig nim ex \
            exs erl hs ml clj js mjs cjs jsx ts mts cts tsx sql sh bash zsh fish ksh command ps1 bat cmd awk tcl applescript \
            asm s sol cr v groovy gradle cmake mk f90 pas lisp el rkt scm vim metal glsl
            """),
        (tags, """
            html htm xhtml xml css scss sass less vue svelte astro json jsonc json5 yaml yml toml ini cfg conf config \
            plist env lock properties graphql proto editorconfig gitignore gitattributes
            """),
        (text, "md markdown txt rst adoc tex log"),
        ("doc.richtext", "pdf rtf doc docx pages"),
        ("tablecells", "csv tsv xls xlsx numbers"),
        (picture, "png jpg jpeg gif webp heic svg ico icns bmp tif tiff"),
        ("waveform", "mp3 wav aac m4a flac ogg"),
        ("film", "mp4 mov m4v webm mkv avi"),
        ("shippingbox", "zip tar gz tgz bz2 xz 7z dmg jar"),
    ])

    /// Scripts that are known by their whole name.
    private static let names = map([(braces, "makefile dockerfile rakefile gemfile justfile podfile jenkinsfile brewfile cmakelists.txt")])

    private static func map(_ groups: [(symbol: String, words: String)]) -> [String: String] {
        var map: [String: String] = [:]
        for group in groups {
            for word in group.words.split(whereSeparator: \.isWhitespace) { map[String(word)] = group.symbol }
        }
        return map
    }
}
