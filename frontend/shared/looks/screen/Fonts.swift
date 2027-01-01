import AppKit
import CoreText
import MonolithKit

/// The fonts that come with Monolith, and those the user added to it. Both are known to Monolith alone:
/// nothing is installed in macOS.
@MainActor
enum Fonts {
    private static let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Monolith/Fonts", isDirectory: true)
    private static var hasOwn = false

    /// Families the user added.
    private(set) static var added: [String] = []

    /// Call once, before the first text is shown.
    static func start() {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where register(file) { added += families(in: file) }
        added = Array(Set(added)).sorted()
    }

    /// Copies a font file into Monolith's own folder and makes it known. Returns its family.
    static func add(_ file: URL) throws -> String {
        guard let family = families(in: file).first else {
            throw CocoaError(.fileReadCorruptFile, userInfo: [NSLocalizedDescriptionKey: "“\(file.lastPathComponent)” isn’t a font that macOS can read."])
        }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let place = folder.appendingPathComponent(file.lastPathComponent)
        if !FileManager.default.fileExists(atPath: place.path) { try FileManager.default.copyItem(at: file, to: place) }
        _ = register(place)
        if !added.contains(family) { added = (added + [family]).sorted() }
        return family
    }

    /// OpenDyslexic: for names, or with letters of one width for code and terminals.
    static func dyslexic(_ size: CGFloat, fixedWidth: Bool) -> NSFont? {
        if !hasOwn {
            hasOwn = true
            let files = Bundle.main.urls(forResourcesWithExtension: "otf", subdirectory: "Fonts") ?? []
            for file in files { _ = register(file) }
        }
        return NSFont(name: fixedWidth ? "OpenDyslexicMono-Regular" : "OpenDyslexic-Regular", size: size)
    }

    static func isFixedWidth(_ font: NSFont) -> Bool {
        let widths = ["i", "M", "."].map { ($0 as NSString).size(withAttributes: [.font: font]).width }
        return abs(widths[0] - widths[1]) < 0.01 && abs(widths[0] - widths[2]) < 0.01
    }

    private static func register(_ file: URL) -> Bool {
        guard !families(in: file).isEmpty else { return false }
        // False too if it is known already, which is as good.
        CTFontManagerRegisterFontsForURL(file as CFURL, .process, nil)
        return true
    }

    private static func families(in file: URL) -> [String] {
        let found = CTFontManagerCreateFontDescriptorsFromURL(file as CFURL) as? [CTFontDescriptor] ?? []
        return found.compactMap { CTFontDescriptorCopyAttribute($0, kCTFontFamilyNameAttribute) as? String }
    }
}
