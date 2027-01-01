import Foundation

/// The unsaved part of a file: `inserted` stands where `removed` units were, in the file with this version.
public struct UnsavedText: Equatable, Sendable {
    public var path: String
    public var version: String
    public var start: Int
    public var removed: Int
    public var inserted: String
    public var cursor: Int

    public init(path: String, version: String, start: Int, removed: Int, inserted: String, cursor: Int) {
        (self.path, self.version, self.start, self.removed) = (path, version, start, removed)
        (self.inserted, self.cursor) = (inserted, cursor)
    }
}

extension Document {
    /// The unsaved text, for the journal. Nil if there is none.
    public func unsaved(cursor: Int) -> UnsavedText? {
        guard isEdited else { return nil }
        let text = self.text()
        // Without a file to start from, only the whole text helps.
        let isWhole = problem == .deleted || problem == .changedOnDisk
        let range = isWhole ? DirtyRange(whole: saved.length, text.length) : dirty
        guard range.start + range.newLength <= text.length else { return nil }
        return UnsavedText(path: path, version: version, start: range.start, removed: range.oldLength,
                           inserted: text.substring(with: NSRange(location: range.start, length: range.newLength)), cursor: cursor)
    }
}
