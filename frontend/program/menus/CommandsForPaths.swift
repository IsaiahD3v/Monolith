import AppKit
import MonolithKit

/// Copies paths, and opens places in Terminal.
extension MainWindowController {
    /// The current file, else the open folder.
    var placePath: String? { editor.currentPath ?? model.rootPath }

    /// The folder to open a terminal in.
    var placeFolder: String? { editor.currentPath.map(Paths.folder) ?? model.rootPath }

    func copy(_ text: String?) {
        guard let text else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    func openTerminalApp() {
        guard let placeFolder, let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") else { return }
        NSWorkspace.shared.open([URL(fileURLWithPath: placeFolder, isDirectory: true)], withApplicationAt: app,
                                configuration: NSWorkspace.OpenConfiguration(), completionHandler: nil)
    }
}
