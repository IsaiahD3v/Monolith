import Foundation

/// The user's settings and the remembered layout, kept in `UserDefaults`. Use it on the main thread only.
public final class Settings {
    let store: UserDefaults
    private var observers: [() -> Void] = []
    public static let textSizes = 9.0...32.0
    public static let normalTextSize = 13.0

    /// How much larger or smaller than its real size the code is shown.
    public static let zooms = 0.5...3.0

    public static let tabWidths = 1...8

    /// Seconds between automatic saves. 0: never.
    public static let autosaveTimes = [1, 5, 10, 15, 0]

    static let maxFolders = 100

    public init(store: UserDefaults = .standard) {
        self.store = store
        fontName = store.string(forKey: "fontName")
        textSize = Self.clamp(store.object(forKey: "textSize") as? Double ?? Self.normalTextSize, Self.textSizes)
        zoom = Self.clamp(store.object(forKey: "zoom") as? Double ?? 1, Self.zooms)
        tabWidth = Self.clamp(store.object(forKey: "tabWidth") as? Int ?? 4, Self.tabWidths)
        customAgentCommand = store.string(forKey: "customAgentCommand") ?? ""
        agentWidth = store.object(forKey: "agentWidth") as? Double ?? 320
        treeWidth = store.object(forKey: "treeWidth") as? Double ?? 240
        terminalHeight = store.object(forKey: "terminalHeight") as? Double
        lastFolder = store.string(forKey: "lastFolder")
        looks = store.data(forKey: "looks").flatMap { try? JSONDecoder().decode(Looks.self, from: $0) } ?? Looks()
        declinedInstalls = Set(store.stringArray(forKey: "declinedInstalls") ?? [])
        claudeSignedIn = store.bool(forKey: "claudeSignedIn")
        autosave = (store.object(forKey: "autosave") as? Int).flatMap { Self.autosaveTimes.contains($0) ? $0 : nil } ?? 1
        showsBoxes = store.object(forKey: "showsBoxes") as? Bool ?? true
        encoding = store.string(forKey: "encoding").flatMap(Reading.Encoding.init) ?? .utf8
        checksCode = store.bool(forKey: "checksCode")
        formatsOnSave = store.bool(forKey: "formatsOnSave")
        sourceInPane = store.object(forKey: "sourceInPane") as? Bool ?? true
    }

    public var looks: Looks { didSet { if looks != oldValue { save(try? JSONEncoder().encode(looks), "looks", notify: true) } } }

    /// `nil` means the system's monospaced font.
    public var fontName: String? { didSet { if fontName != oldValue { save(fontName, "fontName", notify: true) } } }

    public var textSize: Double {
        didSet {
            textSize = Self.clamp(textSize, Self.textSizes)
            if textSize != oldValue { save(textSize, "textSize", notify: true) }
        }
    }

    /// Set by pinching on the trackpad.
    public var zoom: Double {
        didSet {
            zoom = zoom.isFinite ? Self.clamp(zoom, Self.zooms) : 1
            if zoom != oldValue { save(zoom, "zoom", notify: true) }
        }
    }

    /// Two files stand side by side, each as wide as its half and at its real size, so that only the text size counts.
    /// Not kept: one file alone has its page and its zoom back.
    public var isSideBySide = false { didSet { if isSideBySide != oldValue { observers.forEach { $0() } } } }

    /// `zoom` and `looks` as they count right now.
    public var shownZoom: Double { isSideBySide ? 1 : zoom }

    public var shownLooks: Looks {
        var shown = looks
        if isSideBySide { shown.hasPage = false }
        return shown
    }

    public var tabWidth: Int {
        didSet {
            tabWidth = Self.clamp(tabWidth, Self.tabWidths)
            if tabWidth != oldValue { save(tabWidth, "tabWidth", notify: true) }
        }
    }

    /// As typed by the user, for example `claude --model opus`. Empty: none.
    public var customAgentCommand: String {
        didSet { if customAgentCommand != oldValue { save(customAgentCommand, "customAgentCommand", notify: true) } }
    }

    /// One of `autosaveTimes`.
    public var autosave: Int { didSet { if autosave != oldValue { save(autosave, "autosave", notify: true) } } }

    /// Characters that are hidden or can't be read are white boxes.
    public var showsBoxes: Bool { didSet { if showsBoxes != oldValue { save(showsBoxes, "showsBoxes", notify: true) } } }

    /// For files that aren't UTF-8.
    public var encoding: Reading.Encoding { didSet { if encoding != oldValue { save(encoding.rawValue, "encoding", notify: true) } } }

    public var reading: Reading { Reading(encoding, boxes: showsBoxes) }

    /// Calls `handler` after every change of a setting above.
    public func onChange(_ handler: @escaping () -> Void) { observers.append(handler) }

    /// Languages, by their id, that the user said "Not Now" to. Run still offers to install them.
    public var declinedInstalls: Set<String> { didSet { save(declinedInstalls.sorted(), "declinedInstalls") } }

    /// Claude Code said once that it is signed in, so it needn't be asked at every start.
    public var claudeSignedIn: Bool { didSet { save(claudeSignedIn, "claudeSignedIn") } }

    /// Look for mistakes in the code.
    public var checksCode: Bool { didSet { save(checksCode, "checksCode") } }

    /// Cmd-S tidies the code with the language's own tool first.
    public var formatsOnSave: Bool { didSet { save(formatsOnSave, "formatsOnSave") } }

    /// Source control is in the pane on the right, and not in a window of its own.
    public var sourceInPane: Bool { didSet { save(sourceInPane, "sourceInPane") } }

    public var agentWidth: Double { didSet { save(agentWidth, "agentWidth") } }
    public var treeWidth: Double { didSet { save(treeWidth, "treeWidth") } }

    /// `nil` until the user has chosen a height: then a third of the window.
    public var terminalHeight: Double? { didSet { save(terminalHeight, "terminalHeight") } }

    public var lastFolder: String? { didSet { save(lastFolder, "lastFolder") } }

    private func save(_ value: Any?, _ key: String, notify: Bool = false) {
        if let value { store.set(value, forKey: key) } else { store.removeObject(forKey: key) }
        if notify { observers.forEach { $0() } }
    }

    private static func clamp<T: Comparable>(_ value: T, _ range: ClosedRange<T>) -> T {
        min(max(value, range.lowerBound), range.upperBound)
    }
}
