import MonolithKit
import SwiftUI

/// All of source control. In the window the list is on the left and what changed on the right. In the pane there is
/// room for one of them.
struct SourceView: View {
    @ObservedObject var store: SourceStore
    let isWide: Bool
    let onMove: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            if !isWide { PaneTitle(title: "Source Control") { MoveButton(toPane: false, action: onMove) } }
            if let page = store.page {
                problem
                GitHubPage(store: store, gitHub: store.gitHub, page: page)
            } else if let status = store.status, status.root != nil {
                SourceHeader(store: store, gitHub: store.gitHub, status: status, isWide: isWide, onMove: onMove)
                Divider()
                problem
                if store.problem == nil { SignInHint(store: store, gitHub: store.gitHub) }
                content(status)
            } else {
                problem
                NoRepository(store: store, onMove: isWide ? onMove : nil)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: Theme.paneBackground))
        .tint(Color(nsColor: .systemBlue))
    }

    @ViewBuilder private var problem: some View {
        if let problem = store.problem {
            ProblemBar(text: problem, onSignIn: store.needsSignIn && store.page == nil ? { store.open(.account) } : nil) { store.problem = nil }
        }
    }

    @ViewBuilder private func content(_ status: GitStatus.Response) -> some View {
        if isWide {
            HStack(spacing: 0) {
                list(status).frame(width: 310)
                Divider()
                detail(status).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } else if store.selection != nil || store.commit != nil {
            VStack(spacing: 0) {
                HStack {
                    Button(action: store.goBack) { Label(store.tab == .changes ? "Changes" : "History", systemImage: "chevron.left") }
                        .buttonStyle(.plain).foregroundStyle(Color(nsColor: .systemBlue))
                    Spacer()
                }
                .font(.system(size: 12)).padding(.horizontal, 12).padding(.vertical, 8)
                Divider()
                detail(status)
            }
        } else {
            list(status)
        }
    }

    private func list(_ status: GitStatus.Response) -> some View {
        VStack(spacing: 0) {
            Picker("", selection: $store.tab) {
                Text(status.files.isEmpty ? "Changes" : "Changes  \(status.files.count)\(status.truncated ? "+" : "")").tag(SourceStore.Tab.changes)
                Text("History").tag(SourceStore.Tab.history)
            }
            .pickerStyle(.segmented).labelsHidden().padding(.horizontal, 12).padding(.vertical, 8)
            switch store.tab {
            case .changes:
                if status.files.isEmpty, !status.merging {
                    NothingToCommit(store: store, status: status)
                } else {
                    ChangedFiles(store: store, status: status)
                }
                CommitBox(store: store, status: status, isWide: isWide)
            case .history: HistoryList(store: store, hasCommits: status.head != nil)
            }
        }
    }

    @ViewBuilder private func detail(_ status: GitStatus.Response) -> some View {
        VStack(spacing: 0) {
            if let commit = store.commit {
                CommitDetail(store: store, commit: commit)
                Divider()
            }
            if let selection = store.selection {
                DiffView(store: store, selection: selection)
            } else if store.commit == nil {
                Message(symbol: store.tab == .changes ? "checkmark.circle" : "clock", title: store.tab == .changes ? "Nothing to look at" : "Choose a commit",
                        text: store.tab == .changes ? "What you change shows up here, line by line" : "Here is what it changed") { EmptyView() }
            } else {
                Spacer()
            }
        }
    }
}

struct MoveButton: View {
    let toPane: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) { Image(systemName: toPane ? "sidebar.right" : "macwindow") }
            .buttonStyle(.borderless)
            .help(toPane ? "Show in the pane on the right" : "Show in a window of its own")
            .accessibilityLabel(toPane ? "Show in Side Pane" : "Show in Window")
    }
}

/// What went wrong, in words.
private struct ProblemBar: View {
    let text: String
    let onSignIn: (() -> Void)?
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.blue)
            VStack(alignment: .leading, spacing: 8) {
                Text(text).fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                if let onSignIn { Button("Sign In to GitHub…", action: onSignIn).buttonBorderShape(.capsule) }
            }
            Spacer(minLength: 0)
            Button(action: onClose) { Image(systemName: "xmark") }.buttonStyle(.borderless).accessibilityLabel("Close")
        }
        .font(.system(size: 12))
        .padding(12)
        .background(Color.blue.opacity(0.14))
    }
}

/// Nobody is signed in to GitHub, so private repositories can't be reached.
private struct SignInHint: View {
    @ObservedObject var store: SourceStore
    @ObservedObject var gitHub: GitHubAccount

    var body: some View {
        if let text, !gitHub.isQuiet {
            HStack(spacing: 8) {
                Text(text).foregroundStyle(.quiet).lineLimit(1)
                Spacer(minLength: 0)
                Button("Sign In…") { store.open(.account) }.controlSize(.small).disabled(store.isBusy)
                Button { gitHub.isQuiet = true } label: { Image(systemName: "xmark") }.buttonStyle(.borderless).accessibilityLabel("Close")
            }
            .font(.system(size: 12)).padding(.horizontal, 12).padding(.vertical, 8)
            .background(Color.primary.opacity(0.04))
        }
    }

    private var text: String? {
        switch gitHub.state {
        case .signedOut, .noTool: "Not signed in to GitHub"
        default: nil
        }
    }
}

/// A picture, a line, and what to do next.
struct Message<Buttons: View>: View {
    let symbol: String
    let title: String
    let text: String
    @ViewBuilder let buttons: () -> Buttons

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 32, weight: .light)).foregroundStyle(.secondary)
            Text(title).font(.system(size: 15, weight: .semibold))
            Text(text).font(.system(size: 12)).foregroundStyle(.quiet).fixedSize(horizontal: false, vertical: true)
            buttons()
        }
        .multilineTextAlignment(.center)
        .padding(20)
        .frame(maxWidth: 340)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
