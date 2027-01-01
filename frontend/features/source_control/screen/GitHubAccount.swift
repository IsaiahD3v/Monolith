import AppKit
import MonolithKit

/// Who is signed in to GitHub, and the steps until somebody is.
@MainActor
final class GitHubAccount: ObservableObject {
    enum State: Equatable {
        case unknown, asking
        /// `gh` isn't there. `canInstall`: Homebrew is.
        case noTool(canInstall: Bool)
        case installing
        case signedOut
        /// GitHub waits for the code. Nil: it is on its way.
        case waiting(code: String?)
        case signedIn(String)
        /// GitHub couldn't be asked, and why.
        case failed(String)
    }

    @Published var state = State.unknown
    /// What went wrong the last time, under what can be tried again.
    @Published private(set) var problem: String?
    @Published var repositories: [Repository]?
    @Published private(set) var hasMore = false
    /// Of the chosen repository.
    @Published var branches: [String] = []
    /// The user doesn't want to be told again that nobody is signed in.
    @Published var isQuiet = false

    private let model: AppModel
    private var number = 0
    private var address = "https://github.com/login/device"

    init(model: AppModel) {
        self.model = model
        model.onEvent(GitHubCode.self) { [weak self] event in
            guard let self, event.number == number, case .waiting = state else { return }
            address = event.url
            state = .waiting(code: event.code)
        }
        model.onEvent(CoreRestarted.self) { [weak self] _ in
            if case .waiting = self?.state { self?.state = .signedOut }
        }
    }

    var login: String? { if case .signedIn(let login) = state { login } else { nil } }

    /// Only asks this Mac, so it needs no click. `again`: also when the answer is known. Somebody may have signed in from the terminal.
    func look(again: Bool = false) {
        switch state {
        case .asking, .installing, .waiting: return
        case .unknown: state = .asking
        default: if !again { return }
        }
        if again { state = .asking }
        Task { await ask() }
    }

    private func ask() async {
        do { take(try await model.client.send(GitHubAccountRequest())) } catch { state = .failed(error.localizedDescription) }
    }

    private func take(_ answer: GitHubAccountRequest.Response) {
        problem = nil
        if let login = answer.login { state = .signedIn(login) } else { state = answer.tool ? .signedOut : .noTool(canInstall: answer.brew) }
    }

    func signIn() {
        number += 1
        let mine = number
        state = .waiting(code: nil)
        problem = nil
        Task {
            do {
                let answer = try await model.client.send(GitHubSignIn(number: mine))
                if mine == number { take(answer) }
            } catch {
                guard mine == number else { return }
                state = .signedOut
                problem = error.localizedDescription
            }
        }
    }

    /// The code goes to the clipboard, and the page that asks for it opens.
    func copyAndOpen() {
        guard case .waiting(let code?) = state, let url = URL(string: address) else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(code, forType: .string)
        NSWorkspace.shared.open(url)
    }

    func cancel() {
        guard case .waiting = state else { return }
        let mine = number
        number += 1
        state = .signedOut
        Task { _ = try? await model.client.send(GitHubCancel(number: mine)) }
    }

    func askToSignOut() {
        guard let login else { return }
        let alert = NSAlert()
        alert.messageText = "Sign out of GitHub?"
        alert.informativeText = "“\(login)” is then signed out for gh in the terminal too. Your repositories stay as they are."
        alert.addButton(withTitle: "Sign Out")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        state = .asking
        (repositories, branches) = (nil, [])
        Task {
            do { _ = try await model.client.send(GitHubSignOut(login: login)) } catch { model.present(error: error) }
            await ask()
        }
    }

    func install() {
        state = .installing
        problem = nil
        Task {
            var said: String?
            do { _ = try await model.client.send(GitHubInstall()) } catch { said = error.localizedDescription }
            await ask()
            if let said { problem = said }
        }
    }

    // MARK: Repositories

    func loadRepositories() {
        problem = nil
        Task {
            do {
                let answer = try await model.client.send(GitHubRepos())
                (repositories, hasMore) = (answer.repos, answer.more)
            } catch let error as CoreError where error.code == .signIn {
                state = .signedOut
                problem = error.localizedDescription
            } catch {
                repositories = repositories ?? []
                problem = error.localizedDescription
            }
        }
    }

    func loadBranches(of repository: Repository) {
        branches = []
        Task {
            guard let found = try? await model.client.send(GitHubBranches(name: repository.name)).branches else { return }
            branches = found
        }
    }
}
