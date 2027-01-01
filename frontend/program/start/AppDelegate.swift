import AppKit
import MonolithKit

/// What macOS tells the app: it started, files are to be opened, it is about to quit.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model: AppModel
    private var window: MainWindowController?
    /// What Finder asked for before the window was there.
    private var waiting: [URL] = []
    private var isAsking = false

    override init() {
        model = AppModel(client: CoreClient(executable: Self.coreURL), settings: Settings())
        super.init()
    }

    /// monolith-core, which is called Monolith too inside the app, so that Activity Monitor shows one name.
    /// MONOLITH_CORE is for development.
    private static var coreURL: URL {
        if let path = ProcessInfo.processInfo.environment["MONOLITH_CORE"] { return URL(fileURLWithPath: path) }
        return Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/Monolith")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
        _ = Attention.shared // it listens from the start
        model.client.start()
        Fonts.start()
        let window = MainWindowController(model: model)
        self.window = window
        NSApplication.shared.mainMenu = Menus.build(target: window, action: #selector(MainWindowController.menuCommand(_:)), filled: window)
        window.hideAgentMenus()
        NSApplication.shared.activate()

        if let test = SnapshotRun(controller: window, model: model) { // see tests/mac/run.sh
            window.showWindow(nil)
            return test.start()
        }
        let asked = waiting + LaunchArguments.paths(CommandLine.arguments).map { URL(fileURLWithPath: $0) }
        waiting = []
        if asked.isEmpty { return window.welcome() }
        window.showWindow(nil)
        window.open(asked)
        window.editor.recover()
    }

    /// Double click, "Open With", a drag onto the Dock icon, or a recent folder in the Dock's menu.
    func application(_ application: NSApplication, open urls: [URL]) {
        let files = urls.filter(\.isFileURL)
        if let window { window.open(files) } else { waiting += files }
    }

    func applicationDidBecomeActive(_ notification: Notification) { window?.appBecameActive() }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let window, window.needsToAskBeforeQuitting else { return .terminateNow }
        if isAsking { return .terminateCancel }
        isAsking = true
        Task {
            let quit = await window.askBeforeQuitting()
            isAsking = false
            sender.reply(toApplicationShouldTerminate: quit)
        }
        return .terminateLater
    }

    func applicationWillTerminate(_ notification: Notification) {
        window?.editor.dropJournals() // the user was asked, so nothing in them is missed
        model.client.shutdownNow()
    }
}
