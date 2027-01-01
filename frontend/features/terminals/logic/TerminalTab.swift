import Foundation

/// One tab: a shell or a run.
public struct TerminalTab: Equatable, Identifiable, Sendable {
    public enum Kind: Equatable, Sendable { case shell, run }

    /// The app's own number. The core's `term_id` starts over when the core restarts.
    public let id: Int
    public let kind: Kind

    /// What is on the tab. `NameTabs.swift` decides it.
    public internal(set) var title = ""

    /// Of a run: the file. It is found again by this, whatever the user called the tab.
    let run: String
    /// Of a shell: 1, 2 and so on, as long as there are several.
    var number = 1
    /// What the user called it.
    var given: String?
    /// The program that runs in front in a shell.
    var program: String?

    public var end: TerminalEnd?
    /// The folder that was open when the shell was opened. `nil`: none was.
    public var place: String?
    /// There is new output the user has not seen.
    public var hasActivity = false

    public var isRunning: Bool { end == nil }
}
