import AppKit
import MonolithKit
import UniformTypeIdentifiers

/// The fonts in the list, and adding one of the user's own.
extension LooksForm {
    func listFonts() {
        let names = NSFontManager.shared.availableFontNames(with: .fixedPitchFontMask) ?? []
        let fixed = Set(names.compactMap { NSFont(name: $0, size: 12)?.familyName }.filter { !$0.hasPrefix(".") })
        let own = Set(Fonts.added)
        fixedWidth = fixed.subtracting(own).sorted()
        others = NSFontManager.shared.availableFontFamilies.filter { !$0.hasPrefix(".") && !fixed.contains($0) && !own.contains($0) }.sorted()
    }

    func addFont() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.font]
        panel.allowsMultipleSelection = true
        panel.message = "Choose font files. They are added to Monolith only."
        panel.prompt = "Add"
        guard let window = model?.window else { return }
        panel.beginSheetModal(for: window) { [weak self] answer in
            guard answer == .OK, let self else { return }
            for file in panel.urls {
                do { font = try Fonts.add(file) } catch { model?.present(error: error) }
            }
            listFonts()
        }
    }
}
