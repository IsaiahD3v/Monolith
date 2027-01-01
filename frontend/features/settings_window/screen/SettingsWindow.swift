import AppKit
import MonolithKit
import SwiftUI

/// How text is read, and the custom agent command. How Monolith looks is behind the accessibility button.
@MainActor
final class SettingsWindow {
    private let model: AppModel
    private let window = SmallWindow("Settings")

    init(model: AppModel) { self.model = model }
    func show() { window.show { SettingsView(form: SettingsForm(model.settings)) } }
}

/// What tidies the code, and when.
@MainActor
final class FormattingWindow {
    private let model: AppModel
    private let window = SmallWindow("Formatting")
    private let format: () async -> String

    /// `format` tidies the file on show and says how it went.
    init(model: AppModel, format: @escaping () async -> String) { (self.model, self.format) = (model, format) }
    func show() { window.show { FormattingView(form: FormattingForm(model.settings, format)) } }
}

/// A small window with a few settings.
@MainActor
private final class SmallWindow {
    private let title: String
    private var window: NSWindow?

    init(_ title: String) { self.title = title }

    /// Made anew each time, so it shows the values of now.
    func show<Content: View>(_ content: () -> Content) {
        if window == nil || window?.isVisible == false {
            let window = NSWindow(contentViewController: NSHostingController(rootView: content()))
            window.title = title
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        window?.makeKeyAndOrderFront(nil)
    }
}
