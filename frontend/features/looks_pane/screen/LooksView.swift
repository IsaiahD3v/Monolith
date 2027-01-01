import AppKit
import MonolithKit
import SwiftUI

/// The switches, and everything under Advanced.
struct LooksView: View {
    @ObservedObject var form: LooksForm

    var body: some View {
        VStack(spacing: 8) {
            PaneTitle(title: "Looks")
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    row("Light mode", form.light)
                    row("Page in the middle", form.isSideBySide ? .constant(false) : $form.looks.hasPage)
                        .disabled(form.isSideBySide)
                        .help(form.isSideBySide ? "Two files side by side have no page. It comes back with one file" : "")
                    row("Automatic wrapping", $form.looks.wrapsLines)
                    row("Dyslexic font", $form.looks.dyslexicFont)
                    row("Reduced motion", $form.looks.reducedMotion)
                    row("Reduced transparency", $form.looks.reducedTransparency)
                    row("Colored file icons", $form.looks.coloredIcons)
                    VStack(alignment: .leading, spacing: 2) {
                        row("Custom shell", .constant(false)).disabled(true)
                        Text("Not ready yet").font(.system(size: 11)).foregroundStyle(.quiet)
                    }
                    Divider()
                    row("Advanced", form.advanced)
                    if form.looks.advanced { free.transition(.opacity) }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
        }
        .tint(Color(nsColor: Theme.accent))
        .controlSize(.small)
    }

    private func row(_ title: String, _ value: Binding<Bool>) -> some View {
        Toggle(isOn: value) {
            Text(title).font(.system(size: 12)).frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
    }

    private var free: some View {
        VStack(alignment: .leading, spacing: 12) {
            heading("Font")
            Picker("Font", selection: $form.font) {
                Text("System").tag("")
                if !Fonts.added.isEmpty { Section("Added by You") { names(Fonts.added) } }
                Section("Fixed Width") { names(form.fixedWidth) }
                Section("Others") { names(form.others) }
            }
            .labelsHidden()
            .disabled(form.looks.dyslexicFont)
            Button("Add Font…") { form.addFont() }.buttonBorderShape(.capsule)
            Stepper(value: $form.textSize, in: MonolithSettings.textSizes, step: 1) { label("Size", "\(Int(form.textSize)) pt") }
            VStack(alignment: .leading, spacing: 2) {
                label("Line spacing", "\(Int((form.looks.lineSpacing * 100).rounded())) %")
                Slider(value: $form.looks.lineSpacing, in: Looks.lineSpacings)
            }
            Divider()
            heading(form.isDark ? "Colors in Dark Mode" : "Colors in Light Mode")
            wells(Looks.Part.window)
            Divider()
            heading("Code")
            wells(Looks.Part.code)
            Divider()
            if form.looks.lightMode != nil {
                Button("Follow macOS for Light and Dark") { form.looks.lightMode = nil }.buttonStyle(.link)
            }
            Button("Back to Monolith’s Own Looks") { form.reset() }.buttonStyle(.link).disabled(!form.canReset)
        }
        .font(.system(size: 12))
    }

    private func heading(_ text: String) -> some View { Text(text).font(.system(size: 12, weight: .semibold)) }

    private func label(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundStyle(.quiet).monospacedDigit()
        }
        .font(.system(size: 12))
    }

    private func names(_ families: [String]) -> some View { ForEach(families, id: \.self) { Text($0).tag($0) } }

    private func wells(_ parts: [Looks.Part]) -> some View {
        ForEach(parts, id: \.self) { part in
            HStack {
                Text(part.title)
                Spacer()
                ColorPicker(part.title, selection: form.color(part), supportsOpacity: false).labelsHidden()
            }
        }
    }
}
