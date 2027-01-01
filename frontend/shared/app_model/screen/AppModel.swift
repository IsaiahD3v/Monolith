import AppKit
import MonolithKit

/// For files that import SwiftUI, which has a `Settings` of its own.
typealias MonolithSettings = Settings

/// What the panes share: the core, the settings, the open folder, and how they reach each other.
/// Handlers stay for as long as the app runs, so capture `self` weakly in them.
@MainActor
final class AppModel {
    let client: CoreClient
    let settings: Settings

    /// The open folder, resolved by the core.
    var rootPath: String?

    /// The main window, for sheets.
    weak var window: NSWindow?

    /// Filled in by the main window. Use the functions below.
    var openFileAction: ((String, Int?, Int?) -> Void)?

    var openShellAction: ((String?) -> Void)?
    var openSettingsAction: (() -> Void)?
    var trashedAction: ((String) -> Void)?
    var rootHandlers: [(String?) -> Void] = []
    var moveHandlers: [(String, String) -> Void] = []

    init(client: CoreClient, settings: Settings) {
        self.client = client
        self.settings = settings
        Theme.looks = settings.shownLooks
        client.reading = settings.reading
        // The first to hear of a change, so that everybody after it asks the right `Theme`.
        settings.onChange { [weak settings] in
            guard let settings else { return }
            Theme.looks = settings.shownLooks
            client.reading = settings.reading
        }
    }
}
