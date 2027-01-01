import AppKit
import MonolithKit
import SwiftUI

/// Help > Keyboard Shortcuts: every shortcut in one window, with a field to find one. It is gone from memory once
/// it is closed.
@MainActor
final class ShortcutsWindow {
    private(set) var window: NSWindow?
    private var closing: NSObjectProtocol?

    func show() {
        if let window { return window.makeKeyAndOrderFront(nil) }
        let panel = HelpPanel(contentRect: NSRect(x: 0, y: 0, width: 720, height: 620), styleMask: [.titled, .closable, .resizable],
                              backing: .buffered, defer: true)
        panel.title = "Keyboard Shortcuts"
        panel.titlebarAppearsTransparent = true
        panel.backgroundColor = Theme.paneBackground
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.isRestorable = false
        panel.contentMinSize = NSSize(width: 560, height: 320)
        let content = NSHostingView(rootView: ShortcutsView(finding: FindShortcut()))
        content.sizingOptions = []
        panel.contentView = content
        panel.center()
        window = panel
        closing = NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.closed() }
        }
        panel.makeKeyAndOrderFront(nil)
    }

    private func closed() {
        if let closing { NotificationCenter.default.removeObserver(closing) }
        (closing, window) = (nil, nil)
    }
}

/// Esc closes it.
private final class HelpPanel: NSPanel {
    override var canBecomeMain: Bool { false }
    override func cancelOperation(_ sender: Any?) { close() }
}

@MainActor
final class FindShortcut: ObservableObject {
    @Published var text = ""
}

struct ShortcutsView: View {
    @ObservedObject var finding: FindShortcut

    var body: some View {
        let groups = ShortcutList.find(finding.text), (left, right) = ShortcutList.columns(groups)
        VStack(spacing: 0) {
            TextField("Find a shortcut", text: $finding.text).textFieldStyle(.roundedBorder).padding(12)
            Divider()
            if groups.isEmpty {
                Text("Nothing found").font(.system(size: 13)).foregroundStyle(.quiet).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    HStack(alignment: .top, spacing: 32) {
                        column(left)
                        column(right)
                    }
                    .padding(20)
                }
            }
        }
    }

    private func column(_ groups: [ShortcutList.Group]) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(groups) { group in
                VStack(alignment: .leading, spacing: 6) {
                    Text(group.title).font(.system(size: 13, weight: .semibold)).accessibilityAddTraits(.isHeader)
                    ForEach(group.lines) { line in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text(line.title).lineLimit(1)
                            Spacer(minLength: 0)
                            Text(line.keys).foregroundStyle(.quiet).fixedSize()
                        }
                        .font(.system(size: 12))
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}
