import MonolithKit
import SwiftUI

/// Every changed file. The ticked ones go into the next commit.
struct ChangedFiles: View {
    @ObservedObject var store: SourceStore
    let status: GitStatus.Response

    var body: some View {
        VStack(spacing: 0) {
            if status.merging {
                Text("You are in the middle of a merge. Settle the marked files, then commit.")
                    .font(.system(size: 11)).foregroundStyle(.quiet).fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12).padding(.bottom, 8)
            } else {
                HStack {
                    Toggle(isOn: Binding(get: { store.leftOut.isEmpty }, set: { store.leftOut = $0 ? [] : Set(store.files.map(\.path)) })) {
                        Text("\(store.chosen.count) of \(status.files.count) chosen").font(.system(size: 11)).foregroundStyle(.quiet)
                    }
                    .toggleStyle(.checkbox)
                    Spacer()
                }
                .padding(.horizontal, 12).padding(.bottom, 8)
            }
            RowList(items: status.files, height: { _ in FileLine.height }) { row($0) }
        }
        .frame(maxHeight: .infinity)
    }

    private func row(_ file: ChangedFile) -> some View {
        let isSelected = store.selection?.file.path == file.path && store.selection?.commit == nil
        return HStack(spacing: 8) {
            if !status.merging {
                Toggle("", isOn: Binding(get: { !store.leftOut.contains(file.path) }, set: { isIn in
                    if isIn { store.leftOut.remove(file.path) } else { store.leftOut.insert(file.path) }
                }))
                .toggleStyle(.checkbox).labelsHidden().accessibilityLabel("Commit \(file.name)")
            }
            FileLine(file: file, isSelected: isSelected)
        }
        .padding(.horizontal, 8).frame(height: FileLine.height - 2)
        .background(isSelected ? Color(nsColor: .systemBlue) : .clear, in: RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { store.open(file) }
        .simultaneousGesture(TapGesture().onEnded { store.show(file) })
        .contextMenu {
            Button("Open") { store.open(file) }.disabled(file.state == .deleted)
            Divider()
            Button(file.state == .new ? "Delete…" : "Discard Changes…") { store.askToDiscard(file) }
                .disabled(file.state == .conflict || store.isBusy)
        }
    }
}

/// What happened to a file, its name, and where it is.
struct FileLine: View {
    /// Of a row with one, and the gap under it.
    static let height: CGFloat = 26

    let file: ChangedFile
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: file.state.symbol).foregroundStyle(isSelected ? .white : file.state.color).font(.system(size: 12))
                .accessibilityLabel(file.state.words)
            Text(HiddenCharacters.shown(file.name)).foregroundStyle(isSelected ? .white : .primary).strikethrough(file.state == .deleted).lineLimit(1).layoutPriority(1)
            Text(HiddenCharacters.shown(file.folder)).foregroundStyle(isSelected ? Color.white.opacity(0.75) : .quiet).lineLimit(1).truncationMode(.head)
            Spacer(minLength: 0)
        }
        .font(.system(size: 12))
        .help(file.state.words + ": " + (file.from.map { "\($0) → " } ?? "") + file.path)
    }
}

extension ChangedFile.State {
    var symbol: String {
        switch self {
        case .new: "plus.square.fill"
        case .changed: "dot.square.fill"
        case .deleted: "minus.square.fill"
        case .renamed: "arrow.right.square.fill"
        case .conflict: "exclamationmark.triangle.fill"
        }
    }

    var color: Color {
        switch self {
        case .new: .green
        case .changed: .blue
        case .deleted: .red
        case .renamed: .purple
        case .conflict: .orange
        }
    }

    var words: String {
        switch self {
        case .new: "New"
        case .changed: "Changed"
        case .deleted: "Deleted"
        case .renamed: "Renamed"
        case .conflict: "Changed on both sides"
        }
    }
}
