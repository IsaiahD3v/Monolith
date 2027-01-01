import AppKit
import MonolithKit
import SwiftUI

/// The first window, like that of Xcode: start a new project, or go on where the user was. Closing it goes on too, so
/// that nobody is left without a window.
@MainActor
final class WelcomeWindow: NSObject, NSWindowDelegate {
    /// The folder of the new project, which isn't there yet.
    var onNewProject: ((URL) -> Void)?
    var onContinue: (() -> Void)?
    let window: NSWindow
    private var isDone = false

    /// `last`: the folder that was open the last time, as it is shown.
    init(last: String?) {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 460, height: 400), styleMask: [.titled, .closable, .fullSizeContentView],
                          backing: .buffered, defer: true)
        super.init()
        window.title = "Welcome to Monolith"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.backgroundColor = Theme.paneBackground
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
        window.delegate = self
        let content = NSHostingView(rootView: WelcomeView(last: last, onNew: { [weak self] in self?.askForFolder() },
                                                          onContinue: { [weak self] in self?.window.performClose(nil) }))
        content.sizingOptions = []
        window.contentView = content
        window.center()
    }

    func show() { window.makeKeyAndOrderFront(nil) }

    /// Something else is on show now.
    func dismiss() {
        guard !isDone else { return } // it is closing already
        isDone = true
        window.close()
    }

    func windowWillClose(_ notification: Notification) {
        guard !isDone else { return }
        isDone = true
        onContinue?()
    }

    /// macOS asks for the name and the place of the new folder.
    private func askForFolder() {
        let panel = NSSavePanel()
        panel.nameFieldLabel = "Project name:"
        panel.nameFieldStringValue = "New Project"
        panel.prompt = "Create"
        panel.message = "Monolith makes a new folder for your project"
        panel.canCreateDirectories = true
        panel.beginSheetModal(for: window) { [weak self] response in
            if response == .OK, let folder = panel.url { self?.onNewProject?(folder) }
        }
    }
}

struct WelcomeView: View {
    let last: String?
    let onNew: () -> Void
    let onContinue: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(width: 112, height: 112).accessibilityHidden(true)
            Text("Welcome to Monolith").font(.system(size: 24, weight: .bold)).accessibilityAddTraits(.isHeader)
            Spacer(minLength: 24)
            VStack(spacing: 8) {
                choice("folder.badge.plus", "Start New Project", "Make a new folder and open it", onNew)
                choice("arrow.right.circle", "Continue", last ?? "Open Monolith without a project", onContinue).keyboardShortcut(.defaultAction)
            }
        }
        .padding(EdgeInsets(top: 40, leading: 40, bottom: 32, trailing: 40))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
    }

    private func choice(_ symbol: String, _ title: String, _ note: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol).font(.system(size: 20)).foregroundStyle(Color(nsColor: Theme.accent)).frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 13, weight: .semibold))
                    Text(note).font(.system(size: 11)).foregroundStyle(.quiet).lineLimit(1).truncationMode(.middle)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(ChoiceStyle())
    }
}

/// A wide, quiet button that gets darker while it is pressed.
private struct ChoiceStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.primary.opacity(configuration.isPressed ? 0.14 : 0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
