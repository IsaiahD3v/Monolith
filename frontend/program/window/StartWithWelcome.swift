import AppKit
import MonolithKit

/// What the first window leads to. The main window waits behind it, ready but out of sight.
extension MainWindowController {
    func welcome() {
        let last = model.settings.lastFolder.flatMap { FileManager.default.fileExists(atPath: $0) ? Paths.short($0) : nil }
        let welcome = WelcomeWindow(last: last)
        welcome.onContinue = { [weak self] in self?.goOn() }
        welcome.onNewProject = { [weak self] in self?.startProject(in: $0) }
        self.welcomeWindow = welcome
        welcome.show()
    }

    /// Where the user was the last time.
    func goOn() {
        enter()
        restoreLastFolder()
    }

    /// Makes the folder and opens it. One that is there already is opened as it is, and nothing in it is replaced.
    func startProject(in folder: URL) {
        var isFolder: ObjCBool = false
        do {
            if !FileManager.default.fileExists(atPath: folder.path, isDirectory: &isFolder) || !isFolder.boolValue {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            }
            open([folder])
        } catch {
            enter()
            model.present(error: error)
        }
    }

    /// The main window takes the place of the first one. Nothing if it has done so already.
    func enter() {
        guard let welcomeWindow else { return }
        self.welcomeWindow = nil
        showWindow(nil)
        welcomeWindow.dismiss()
        editor.recover()
    }

    /// A command from the menu while the first window is there.
    func leaveWelcome(for command: Command) {
        guard welcomeWindow != nil else { return }
        switch command {
        case .settings, .formatting, .shortcuts, .closeFile: break
        case .open: enter()
        default: goOn()
        }
    }
}
