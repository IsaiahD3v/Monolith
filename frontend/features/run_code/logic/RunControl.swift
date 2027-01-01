import Foundation

/// What the Run button shows and does. Pure state, fed by the window.
public struct RunControl: Equatable, Sendable {
    public private(set) var path: String?
    public private(set) var language: LangDetect.Response?
    /// A program is running. The terminal panel knows; the window passes it on.
    public var isRunning = false
    /// Between the click and the program's terminal.
    public var isStarting = false

    public init() {}

    public var canRun: Bool { !isRunning && !isStarting && whyNot == nil }

    /// What the user can install to run the file.
    public var offer: InstallOffer? {
        guard let path, let language else { return nil }
        return InstallOffer(language, path: path)
    }

    /// Whether a click on the button does something: run, stop, or offer what is missing.
    public var isUseful: Bool { isRunning || canRun || (!isStarting && offer != nil) }

    /// Why the file can't be run, or `nil`.
    public var whyNot: String? {
        guard path != nil else { return "Open a file to run it" }
        guard let language else { return "Finding out how to run this file" }
        if let missing = language.missing { return "\(language.name) needs \(missing), which isn’t installed" }
        if !language.runnable { return "\(language.name) files can’t be run" }
        return nil
    }

    public var tooltip: String {
        if isRunning { return "Stop (⌘.)" }
        if let offer { return "\(offer.title). Click to install it" }
        if let whyNot { return whyNot }
        let runner = language?.runner.map { " with " + $0 } ?? ""
        return "Run \(language?.name ?? "")\(runner) (⌘R)"
    }

    public mutating func show(path: String?) {
        guard path != self.path else { return }
        self.path = path
        language = nil
    }

    /// `path` is the file that was asked about; an answer for an earlier file is ignored.
    public mutating func detected(_ language: LangDetect.Response, for path: String) {
        if path == self.path { self.language = language }
    }
}
