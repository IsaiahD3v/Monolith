import AppKit
import MonolithKit
import SwiftUI

/// What the pane shows. Each change counts at once.
/// An `ObservableObject`, not `@State`: in newer SDKs that is a macro, which needs the whole of Xcode to build.
@MainActor
final class LooksForm: ObservableObject {
    @Published var looks: Looks { didSet { settings.looks = looks } }
    @Published var font: String { didSet { settings.fontName = font.isEmpty ? nil : font } }
    @Published var textSize: Double { didSet { settings.textSize = textSize } }
    @Published var fixedWidth: [String] = []
    @Published var others: [String] = []
    /// Two files side by side have no page.
    @Published var isSideBySide = false
    private let settings: MonolithSettings
    weak var model: AppModel?

    init(_ model: AppModel) {
        self.model = model
        settings = model.settings
        looks = settings.looks
        isSideBySide = settings.isSideBySide
        font = settings.fontName ?? ""
        textSize = settings.textSize
        settings.onChange { [weak self] in self?.settingsChanged() }
    }

    /// Cmd-+ changes the text size too.
    private func settingsChanged() {
        if looks != settings.looks { looks = settings.looks }
        if isSideBySide != settings.isSideBySide { isSideBySide = settings.isSideBySide }
        if font != settings.fontName ?? "" { font = settings.fontName ?? "" }
        if textSize != settings.textSize { textSize = settings.textSize }
    }

    func appeared() { if looks.advanced { listFonts() } }
    var isDark: Bool { Theme.isDark(NSApplication.shared.effectiveAppearance) }

    var light: Binding<Bool> {
        Binding(get: { self.looks.lightMode ?? !self.isDark }, set: { self.looks.lightMode = $0 })
    }

    var advanced: Binding<Bool> {
        Binding(get: { self.looks.advanced }, set: { on in
            if on { self.listFonts() }
            guard !Motion.isReduced else { return self.looks.advanced = on }
            withAnimation(Motion.curve) { self.looks.advanced = on }
        })
    }

    func color(_ part: Looks.Part) -> Binding<Color> {
        Binding(get: { Color(nsColor: Theme.color(part)) }, set: { color in
            guard let plain = NSColor(color).usingColorSpace(.extendedSRGB), let strong = NSColor(color).usingColorSpace(.displayP3) else { return }
            // Outside of sRGB it is kept as P3.
            let isWide = [plain.redComponent, plain.greenComponent, plain.blueComponent].contains { $0 < -0.002 || $0 > 1.002 }
            let rgb = isWide ? strong : plain
            func byte(_ value: CGFloat) -> Int { Int((min(max(value, 0), 1) * 255).rounded()) }
            let number = byte(rgb.redComponent) << 16 | byte(rgb.greenComponent) << 8 | byte(rgb.blueComponent)
            self.looks.setColor(isWide ? number | Looks.wide : number, part, dark: self.isDark)
        })
    }

    func reset() {
        looks.resetChoices()
        font = ""
        textSize = MonolithSettings.normalTextSize
    }

    var canReset: Bool { looks.hasOwnChoices || !font.isEmpty || textSize != MonolithSettings.normalTextSize }
}
