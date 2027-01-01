import MonolithKit
import SwiftUI

/// Every commit, the newest on top, as dots on a line.
struct HistoryList: View {
    @ObservedObject var store: SourceStore
    let hasCommits: Bool
    private static let height: CGFloat = 52

    var body: some View {
        if !hasCommits {
            Message(symbol: "clock", title: "No commits yet", text: "Each commit is a version you can come back to") { EmptyView() }
        } else {
            RowList(items: store.commits, height: { _ in Self.height },
                    footer: store.hasMore ? AnyView(ProgressView().controlSize(.small)) : nil, onEnd: { store.loadMore() }) { row($0) }
        }
    }

    private func row(_ commit: Commit) -> some View {
        let isSelected = store.commit?.id == commit.id
        return HStack(spacing: 8) {
            ZStack {
                Rectangle().fill(Color.secondary.opacity(0.3)).frame(width: 2)
                // Hollow: only this Mac has it.
                Circle().fill(commit.pushed ? Color(nsColor: .systemBlue) : Color(nsColor: Theme.paneBackground)).frame(width: 10, height: 10)
                Circle().strokeBorder(isSelected ? .white : Color(nsColor: .systemBlue), lineWidth: 2).frame(width: 10, height: 10)
            }
            .frame(width: 12)
            .help(commit.pushed ? "On the server" : "Only on this Mac")
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(HiddenCharacters.shown(commit.title)).font(.system(size: 12, weight: .medium)).lineLimit(1)
                    ForEach(commit.refs.prefix(2), id: \.self) { name in
                        Text(name).font(.system(size: 11)).lineLimit(1).padding(.horizontal, 6)
                            .background(Color.primary.opacity(0.1), in: Capsule())
                    }
                }
                HStack(spacing: 4) {
                    Person(name: commit.author)
                    Text(commit.author).lineLimit(1)
                    Text("·")
                    Text(Words.ago(commit.time)).lineLimit(1).layoutPriority(1)
                }
                .font(.system(size: 11)).foregroundStyle(isSelected ? Color.white.opacity(0.8) : .quiet)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(isSelected ? .white : .primary)
        .padding(.horizontal, 8).frame(height: Self.height)
        .background(isSelected ? Color(nsColor: .systemBlue) : .clear, in: RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onTapGesture { store.show(commit: commit) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// A letter in a circle. Pictures of people would have to come from a server.
struct Person: View {
    let name: String
    private static let colors: [Color] = [.blue, .purple, .pink, .cyan, .green, .teal, .indigo, .brown]

    var body: some View {
        Text(Words.initial(name)).font(.system(size: 11, weight: .semibold)).foregroundStyle(.white).frame(width: 16, height: 16)
            .background(Self.colors[Words.colorNumber(name, of: Self.colors.count)], in: Circle())
            .accessibilityHidden(true)
    }
}

/// What a commit says, and its files.
struct CommitDetail: View {
    @ObservedObject var store: SourceStore
    let commit: Commit

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(HiddenCharacters.shown(commit.title)).font(.system(size: 13, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
            if !commit.text.isEmpty {
                Text(HiddenCharacters.shown(commit.text)).font(.system(size: 12)).foregroundStyle(.quiet).lineLimit(6)
            }
            HStack(spacing: 4) {
                Person(name: commit.author)
                Text("\(commit.author) · \(Words.ago(commit.time)) · \(String(commit.id.prefix(7)))").lineLimit(1).textSelection(.enabled)
            }
            .font(.system(size: 11)).foregroundStyle(.quiet)
            if store.commitFiles.count > 1 {
                RowList(items: store.commitFiles, height: { _ in FileLine.height }) { file in
                    let isSelected = store.selection?.file == file
                    FileLine(file: file, isSelected: isSelected)
                        .padding(.horizontal, 8).frame(height: FileLine.height - 2)
                        .background(isSelected ? Color(nsColor: .systemBlue) : .clear, in: RoundedRectangle(cornerRadius: 6))
                        .contentShape(Rectangle())
                        .onTapGesture { store.show(file, of: commit.id) }
                }
                .frame(height: min(CGFloat(store.commitFiles.count) * FileLine.height, 130))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
    }
}
