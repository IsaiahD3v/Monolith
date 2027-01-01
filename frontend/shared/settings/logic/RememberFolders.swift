import Foundation

/// What was open in each folder the last time.
extension Settings {
    public func folderState(_ root: String) -> FolderState {
        folders()[root] ?? FolderState()
    }

    public func setFolderState(_ state: FolderState, for root: String) {
        var all = folders()
        var state = state
        state.lastUsed = Date()
        all[root] = state
        if all.count > Self.maxFolders, let oldest = all.min(by: { $0.value.lastUsed < $1.value.lastUsed }) {
            all[oldest.key] = nil
        }
        if let data = try? JSONEncoder().encode(all) { store.set(data, forKey: "folders") }
    }

    private func folders() -> [String: FolderState] {
        guard let data = store.data(forKey: "folders") else { return [:] }
        return (try? JSONDecoder().decode([String: FolderState].self, from: data)) ?? [:]
    }
}
