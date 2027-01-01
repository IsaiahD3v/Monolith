import MonolithKit
import SwiftUI

/// Takes the place of the lists while the user signs in, chooses a repository or publishes the folder.
struct GitHubPage: View {
    @ObservedObject var store: SourceStore
    @ObservedObject var gitHub: GitHubAccount
    let page: SourceStore.Page

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button(action: store.closePage) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.plain).foregroundStyle(Color(nsColor: .systemBlue)).disabled(store.isBusy)
                Spacer()
                if let busy = store.busy {
                    ProgressView().controlSize(.small)
                    Text(busy).foregroundStyle(.quiet)
                } else if let login = gitHub.login {
                    Menu(login.isEmpty ? "GH_TOKEN" : login) { Button("Sign Out…") { gitHub.askToSignOut() }.disabled(login.isEmpty) }.menuStyle(.borderlessButton).fixedSize()
                        .help("Signed in to GitHub")
                }
            }
            .font(.system(size: 12)).padding(.horizontal, 12).padding(.vertical, 8)
            Divider()
            if gitHub.login == nil {
                SignInToGitHub(gitHub: gitHub)
            } else {
                switch page {
                case .account:
                    Message(symbol: "checkmark.circle", title: "You are signed in", text: "Pull, push and your private repositories work now") {
                        MainButton(title: "Done") { store.closePage() }
                    }
                case .open: ChooseRepository(store: store, gitHub: gitHub, connects: false)
                case .connect: ChooseRepository(store: store, gitHub: gitHub, connects: true)
                case .publish: PublishFolder(store: store)
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}

/// From no tool to a code to being signed in. Each step says why it is there.
struct SignInToGitHub: View {
    @ObservedObject var gitHub: GitHubAccount

    var body: some View {
        switch gitHub.state {
        case .unknown, .asking:
            Message(symbol: "person.crop.circle", title: "One moment…", text: "Looking for who is signed in on this Mac") { ProgressView().controlSize(.small) }
        case .noTool(let canInstall):
            Message(symbol: "shippingbox", title: "GitHub’s tool isn’t installed",
                    text: with("Monolith signs in through gh, GitHub’s own tool. It keeps your sign-in in the keychain, and Monolith never sees it."
                        + (canInstall ? " Homebrew can install it for you." : " Download it from GitHub, install it, and try again."))) {
                if canInstall {
                    MainButton(title: "Install gh") { gitHub.install() }
                } else {
                    MainButton(title: "Download gh…") { URL(string: "https://cli.github.com").map { _ = NSWorkspace.shared.open($0) } }
                }
                Button("Try Again") { gitHub.look(again: true) }.buttonBorderShape(.capsule)
            }
        case .installing:
            Message(symbol: "shippingbox", title: "Installing gh…", text: "Homebrew does it. This can take a few minutes.") { ProgressView().controlSize(.small) }
        case .signedOut:
            Message(symbol: "person.crop.circle", title: "Sign in to GitHub",
                    text: with("You get a short code to type on github.com, in your own browser. Monolith never sees your password.")) {
                MainButton(title: "Sign In") { gitHub.signIn() }
            }
        case .waiting(nil):
            Message(symbol: "person.crop.circle", title: "Asking GitHub for a code…", text: "It takes a moment") {
                ProgressView().controlSize(.small)
                Button("Cancel") { gitHub.cancel() }.buttonBorderShape(.capsule)
            }
        case .waiting(let code?):
            Message(symbol: "person.crop.circle", title: "Type this code on GitHub", text: "Once you are done there, it goes on here by itself") {
                Text(code).font(.system(size: 17, weight: .semibold, design: .monospaced)).textSelection(.enabled).padding(8)
                    .accessibilityLabel(code.map(String.init).joined(separator: " "))
                MainButton(title: "Copy Code and Open GitHub") { gitHub.copyAndOpen() }
                Button("Cancel") { gitHub.cancel() }.buttonBorderShape(.capsule)
            }
        case .failed(let why):
            Message(symbol: "wifi.exclamationmark", title: "That didn’t work", text: why) {
                Button("Try Again") { gitHub.look(again: true) }.buttonBorderShape(.capsule)
            }
        case .signedIn: EmptyView()
        }
    }

    /// What went wrong comes first.
    private func with(_ text: String) -> String { (gitHub.problem.map { $0 + "\n\n" } ?? "") + text }
}

/// A new repository for the open folder.
struct PublishFolder: View {
    @ObservedObject var store: SourceStore

    var body: some View {
        let isAllowed = RepositoryNames.isAllowed(store.newName)
        VStack(alignment: .leading, spacing: 12) {
            Text("Put this folder on GitHub").font(.system(size: 15, weight: .semibold))
            TextField("Name", text: $store.newName).textFieldStyle(.roundedBorder)
            if !store.newName.isEmpty, !isAllowed {
                Text("Only letters, digits, “-”, “_” and “.”, without spaces").font(.system(size: 11)).foregroundStyle(.quiet)
            }
            Toggle("Private", isOn: $store.isNewPrivate).toggleStyle(.checkbox)
            Text(store.isNewPrivate ? "Only you, and those you invite, can see it" : "Everybody on the internet can see it")
                .font(.system(size: 11)).foregroundStyle(.quiet)
            MainButton(title: "Publish", fillsWidth: true) { store.publish(name: store.newName, isPrivate: store.isNewPrivate) }
                .controlSize(.large).disabled(!isAllowed || store.isBusy)
            Button("Use One That Is There Already…") { store.open(.connect) }.buttonStyle(.link).disabled(store.isBusy)
        }
        .padding(20).frame(maxWidth: 340).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
