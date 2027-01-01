import MonolithKit
import SwiftUI

/// Which repository, which branch, and the button that keeps it in step with the server.
struct SourceHeader: View {
    @ObservedObject var store: SourceStore
    @ObservedObject var gitHub: GitHubAccount
    let status: GitStatus.Response
    let isWide: Bool
    let onMove: () -> Void

    var body: some View {
        Group {
            if isWide {
                HStack(spacing: 8) {
                    repository
                    branch
                    Spacer()
                    server
                    MoveButton(toPane: true, action: onMove)
                }
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    repository
                    HStack(spacing: 8) {
                        branch
                        server
                    }
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
    }

    @ViewBuilder private var server: some View {
        if let busy = store.busy {
            ProgressView().controlSize(.small)
            Text(busy).font(.system(size: 12)).foregroundStyle(.quiet).lineLimit(1)
        } else if let step = store.step {
            // The button does what is useful now. The arrow has all of it.
            Menu {
                Button("Pull") { store.sync(.pull) }.disabled(status.upstream == nil)
                Button("Push") { store.sync(.push) }.disabled(status.head == nil)
                Button("Check for News") { store.sync(.fetch) }
            } label: {
                Label(step.title, systemImage: step.symbol).labelStyle(.titleAndIcon).lineLimit(1)
            } primaryAction: {
                store.sync(step.action)
            }
            .fixedSize().help(step.explanation)
        } else if !status.remote {
            Button { store.open(.publish) } label: { Label("Publish…", systemImage: "icloud.and.arrow.up").lineLimit(1) }
                .help("Only this Mac has this project. This puts it on GitHub.")
        } else if status.branch == nil {
            Text("No branch").font(.system(size: 11)).foregroundStyle(.quiet).lineLimit(1)
                .help("One commit is checked out, and no branch. Choose a branch to pull and push.")
        } else {
            Text("Nothing to push").font(.system(size: 11)).foregroundStyle(.quiet).lineLimit(1).help("Make a first commit. Then it can go to the server.")
        }
    }

    private var repository: some View {
        Menu {
            if status.github != nil { Button("Show on GitHub") { store.openOnGitHub() } }
            if !status.remote {
                Button("Publish to GitHub…") { store.open(.publish) }
                Button("Connect to a Repository…") { store.open(.connect) }
            }
            Button("Open Another Repository…") { store.open(.open) }
            Divider()
            if let login = gitHub.login {
                Section(login.isEmpty ? "Signed in with GH_TOKEN" : "Signed in as \(login)") { Button("Sign Out…") { gitHub.askToSignOut() }.disabled(login.isEmpty) }
            } else {
                Button("Sign In to GitHub…") { store.open(.account) }
            }
        } label: {
            Label(status.github ?? status.root.map(Paths.name) ?? "", systemImage: "shippingbox").labelStyle(.titleAndIcon)
        }
        .disabled(store.isBusy)
        .frame(maxWidth: isWide ? 260 : .infinity, alignment: .leading)
        .fixedSize(horizontal: isWide, vertical: false)
        .help("\(status.root ?? "")\nClick for other repositories, and for your GitHub account.")
    }

    private var branch: some View {
        Menu {
            let here = store.branches.filter { !$0.remote }, there = store.branches.filter(\.remote)
            ForEach(here, id: \.name) { branch in
                Button { if !branch.current { store.switchTo(branch.name) } } label: {
                    if branch.current { Label(branch.name, systemImage: "checkmark") } else { Text(branch.name) }
                }
            }
            if !there.isEmpty {
                Section("On the Server") {
                    ForEach(there, id: \.name) { branch in Button(branch.name) { store.switchTo(branch.name) } }
                }
            }
            Divider()
            Button("New Branch…") { store.askForBranch() }
        } label: {
            Label(status.branch ?? "No branch", systemImage: "arrow.triangle.branch").labelStyle(.titleAndIcon)
        }
        .disabled(store.isBusy)
        .frame(maxWidth: isWide ? 260 : .infinity, alignment: .leading)
        .fixedSize(horizontal: isWide, vertical: false)
        .help("The branch you are on. Click for others.")
    }
}
