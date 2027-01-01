import MonolithKit
import SwiftUI

/// The user's repositories on GitHub. One is chosen, then its branch.
struct ChooseRepository: View {
    @ObservedObject var store: SourceStore
    @ObservedObject var gitHub: GitHubAccount
    /// For the folder that is open. Otherwise it is downloaded into a new one.
    let connects: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                TextField("Find, or type owner/name", text: $store.finding).textFieldStyle(.roundedBorder)
                Button { gitHub.loadRepositories() } label: { Image(systemName: "arrow.clockwise") }
                    .buttonStyle(.borderless).help("Ask GitHub again").accessibilityLabel("Ask GitHub Again")
            }
            .padding(12)
            if let problem = gitHub.problem { Text(problem).font(.system(size: 12)).foregroundStyle(.quiet).padding(.horizontal, 12).padding(.bottom, 8) }
            list
            if let chosen = store.picked { choice(chosen) }
        }
        .onAppear { if gitHub.repositories == nil { gitHub.loadRepositories() } }
    }

    @ViewBuilder private var list: some View {
        if let all = gitHub.repositories {
            let found = RepositoryNames.find(store.finding, in: all)
            if found.isEmpty {
                Message(symbol: "magnifyingglass", title: all.isEmpty ? "No repositories yet" : "Nothing found",
                        text: "For one that isn’t yours, type its whole name, such as apple/swift") { EmptyView() }
            } else {
                RowList(items: found, height: { Self.height($0) }, footer: gitHub.hasMore && store.finding.isEmpty
                        ? AnyView(Text("These are the newest 500. For others, type the whole name.").font(.system(size: 11)).foregroundStyle(.quiet)) : nil) { row($0) }
                .frame(maxHeight: .infinity)
            }
        } else {
            ProgressView().controlSize(.small).frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// With the gap under it.
    private static func height(_ one: Repository) -> CGFloat { one.about.isEmpty ? 30 : 46 }

    private func row(_ one: Repository) -> some View {
        let isSelected = store.picked?.name == one.name
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text(one.name).font(.system(size: 12, weight: .medium)).lineLimit(1).truncationMode(.middle)
                if one.private { Image(systemName: "lock.fill").font(.system(size: 11)).accessibilityLabel("Private") }
                Spacer(minLength: 4)
                if let time = RepositoryNames.milliseconds(one.pushed) { Text(Words.ago(time)).font(.system(size: 11)).lineLimit(1) }
            }
            if !one.about.isEmpty { Text(HiddenCharacters.shown(one.about)).font(.system(size: 11)).lineLimit(1) }
        }
        .foregroundStyle(isSelected ? .white : .primary)
        .padding(.horizontal, 8).frame(height: Self.height(one) - 2)
        .background(isSelected ? Color(nsColor: .systemBlue) : .clear, in: RoundedRectangle(cornerRadius: 6))
        .contentShape(Rectangle())
        .onTapGesture { store.pick(one) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    private func choice(_ chosen: Repository) -> some View {
        VStack(spacing: 8) {
            if connects {
                Text("This folder is put together with it. No file changes until you pull or push.")
                    .font(.system(size: 11)).foregroundStyle(.quiet).fixedSize(horizontal: false, vertical: true)
                MainButton(title: "Connect to \(chosen.shortName)", fillsWidth: true) { store.connect(chosen) }.controlSize(.large).disabled(store.isBusy)
            } else {
                Picker("Branch", selection: $store.pickedBranch) {
                    if store.pickedBranch.isEmpty { Text("The main one").tag("") }
                    // The list of names may still be on its way.
                    ForEach(names(chosen), id: \.self) { Text($0).tag($0) }
                }
                MainButton(title: "Download and Open…", fillsWidth: true) {
                    store.askWhereToPut(chosen, branch: store.pickedBranch.isEmpty ? nil : store.pickedBranch)
                }
                .controlSize(.large).disabled(store.isBusy)
            }
        }
        .padding(12).background(Color.primary.opacity(0.04))
    }

    private func names(_ chosen: Repository) -> [String] {
        chosen.branch.isEmpty || gitHub.branches.contains(chosen.branch) ? gitHub.branches : [chosen.branch] + gitHub.branches
    }
}
