import Foundation

/// One open text file: whether it has unsaved text, and what happens when it is saved or changes on disk.
///
/// The text itself lives in the text view. The one rule here: text the user typed is never replaced or
/// thrown away unless they ask for it, and a change made by another program is never overwritten unseen.
///
/// - An unedited document follows the file. The change arrives as small edits that can be undone.
/// - An edited one never does. `problem` says so, and the user picks a side with `keepMine` or `loadFromDisk`.
/// - Every save names the version it is based on, so the core refuses it when the file has another one.
/// - A failed save changes nothing but `problem`.
@MainActor
public final class Document {
    public enum Problem: Equatable {
        /// Another program changed the file, and there is unsaved text here.
        case changedOnDisk
        /// The file is gone. The text here may be the only copy.
        case deleted
        case saveFailed(String)
    }

    public var path: String
    public var language: String { didSet { if language != oldValue { onChange() } } }
    public var isReadOnly: Bool

    /// How many places in the file couldn't be read. Each is U+FFFD in the text.
    public var unreadable: Int

    /// Saving would put U+FFFD where something else was, so the text can't be changed here.
    public var isLocked: Bool { unreadable > 0 }

    /// The text differs from the file, or there is no file any more.
    public var isEdited = false

    public private(set) var problem: Problem?

    /// The live text. Set by the view as soon as it shows the document.
    public var text: () -> NSString = { "" }

    /// Applies edits, given from the last one to the first, as one step that can be undone.
    public var apply: ([TextEdit]) -> Void = { _ in }

    /// `isEdited`, `problem`, `path` or `language` changed.
    public var onChange: () -> Void = {}

    let core: FileCore
    var encoding: TextEncoding
    var eol: LineEnding

    /// The text and version of the file as this document last knew it.
    var saved: TextStamp

    var version: String
    var isMissing = false

    /// Texts we tried to write, while it isn't known if one arrived. Finding one on disk is our own save.
    var attempts: [TextStamp] = []

    /// The file was made again, empty, for the write that follows, so it has no line endings of its own yet.
    var isNew = false

    /// The file as it is on disk, while the user decides.
    var other: FileRead.Response?

    var saving: Task<Void, Error>?

    /// Counts the starts and ends of saves. What was read from disk around one is out of date.
    var saves = 0

    var isApplying = false
    var isChecking = false
    var mustCheckAgain = false
    let deletedDelay: Duration

    /// What differs from the saved text, and from the text that is being written.
    var dirty = DirtyRange(), sinceWrite = DirtyRange()

    /// `deletedDelay`: programs that save by replacing a file make it vanish for a moment.
    public init(_ file: FileRead.Response, core: FileCore, deletedDelay: Duration = .milliseconds(150)) {
        path = file.path
        language = file.language
        isReadOnly = file.readonly
        unreadable = file.unreadable ?? 0
        encoding = file.encoding
        eol = file.eol
        version = file.version
        saved = TextStamp(file.text as NSString)
        self.core = core
        self.deletedDelay = deletedDelay
    }

    public var encodingTitle: String {
        switch encoding {
        case .utf8, .utf8BOM: "UTF-8"
        case .utf16LE, .utf16BE: "UTF-16"
        case .western: "Windows Latin 1"
        }
    }

    public var name: String { (path as NSString).lastPathComponent }

    /// Call for every edit, before `textChanged`: what stood at `old` has `newLength` units now.
    public func replaced(_ old: NSRange, newLength: Int) {
        dirty.replaced(old, newLength: newLength)
        sinceWrite.replaced(old, newLength: newLength)
    }

    /// Call after every change to the text, whoever made it.
    public func textChanged() {
        if isApplying { return }
        let text = self.text()
        // Undoing back to the saved text counts as unedited. The lengths tell nearly always.
        let edited = isMissing || !attempts.isEmpty || text.length != saved.length || TextStamp(text) != saved
        if !edited { dirty = DirtyRange() }
        if edited != isEdited {
            isEdited = edited
            if !edited, case .saveFailed = problem { problem = nil }        // nothing is unsaved any more
            onChange()
        }
    }

    /// Hides the note about a failed save. The text stays marked as edited.
    public func dismissProblem() {
        if case .saveFailed = problem { set(problem: nil) }
    }

    /// `stamp` is what the file holds now. Whether the text here is edited follows from it.
    func adopt(_ stamp: TextStamp, version: String, format file: FileRead.Response? = nil, keepsDirty: Bool = false) {
        if let file { (encoding, eol) = (file.encoding, file.eol) }
        saved = stamp
        self.version = version
        isMissing = false
        isNew = false
        attempts = []
        other = nil
        let text = self.text()
        let edited = TextStamp(text) != stamp
        if !edited { dirty = DirtyRange() } else if !keepsDirty { dirty = DirtyRange(whole: stamp.length, text.length) }
        let changed = problem != nil || edited != isEdited
        problem = nil
        isEdited = edited
        if changed { onChange() }
    }

    func set(problem new: Problem?) {
        problem = new
        onChange()
    }
}
