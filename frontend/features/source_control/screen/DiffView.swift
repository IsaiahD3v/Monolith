import AppKit
import MonolithKit
import SwiftUI

/// What changed in a file: red lines went, green ones came.
struct DiffView: View {
    @ObservedObject var store: SourceStore
    let selection: SourceStore.Selection

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                FileLine(file: selection.file, isSelected: false)
                if added > 0 { Text("+\(added)").foregroundStyle(.green) }
                if removed > 0 { Text("−\(removed)").foregroundStyle(.red) }
                if selection.commit == nil, selection.file.state != .deleted {
                    Button("Open") { store.open(selection.file) }.controlSize(.small)
                }
            }
            .font(.system(size: 11, weight: .medium)).monospacedDigit()
            .padding(.horizontal, 12).padding(.vertical, 8)
            Divider()
            DiffText(rows: store.rows, isCut: store.isCut, file: selection.file.path + (selection.commit ?? ""))
        }
    }

    private var added: Int { store.rows.lazy.filter { $0.kind == .added }.count }
    private var removed: Int { store.rows.lazy.filter { $0.kind == .removed }.count }
}
