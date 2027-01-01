import AppKit
import MonolithKit

/// What source control shows. `DoWithGit.swift` has what the user can do.
@MainActor
final class SourceStore: ObservableObject {
    enum Tab { case changes, history }

    /// What takes the place of the lists.
    enum Page { case account, open, connect, publish }

    /// A file whose difference is on show, and the commit that changed it.
    struct Selection: Equatable { var file: ChangedFile; var commit: String? }

    @Published var tab = Tab.changes { didSet { if tab != oldValue { tabChanged() } } }

    /// Nil: not asked yet, or no folder is open.
    @Published private(set) var status: GitStatus.Response?
    @Published private(set) var branches: [GitBranches.Branch] = []
    /// Files that stay out of the next commit.
    @Published var leftOut: Set<String> = []
    @Published var title = ""
    @Published var text = ""

    @Published private(set) var selection: Selection?
    @Published private(set) var rows: [DiffRow] = []
    @Published private(set) var isCut = false

    @Published private(set) var commits: [Commit] = []
    @Published private(set) var hasMore = false
    @Published private(set) var commit: Commit?
    @Published private(set) var commitFiles: [ChangedFile] = []

    /// What Git does now: "Pushing…".
    @Published var busy: String?
    @Published var problem: String?
    /// The problem goes away with a new sign-in.
    @Published var needsSignIn = false
    /// The commit that was just made here. It can be taken back.
    @Published var last: (id: String, title: String, text: String)?
    /// Git wants to know who the user is.
    @Published var asksWho = false
    @Published var name = NSFullUserName()
    @Published var email = ""

    @Published var page: Page?
    /// For the list of repositories.
    @Published var finding = ""
    @Published private(set) var picked: Repository?
    @Published var pickedBranch = ""
    /// For a new repository.
    @Published var newName = ""
    @Published var isNewPrivate = true

    let gitHub: GitHubAccount
    let model: AppModel
    var isSeen = false
    var isWide = true
    var onOpenFolder: (() -> Void)?
    var onOpenFile: ((String) -> Void)?
    var onSave: (() async throws -> Void)?
    /// A repository was downloaded and is open now.
    var onDownloaded: (() -> Void)?
    var onRepository: ((String?) -> Void)?
    private var loadingDiff: Task<Void, Never>?
    private var loadingLog: Task<Void, Never>?
    private var isRefreshing = false
    private var again = false

    init(model: AppModel) {
        self.model = model
        gitHub = GitHubAccount(model: model)
    }

    var hasFolder: Bool { model.rootPath != nil }
    var isBusy: Bool { busy != nil }
    var files: [ChangedFile] { status?.files ?? [] }
    var chosen: [ChangedFile] { status?.merging == true ? files : files.filter { !leftOut.contains($0.path) } }
    var step: SyncStep? { status.flatMap(SyncStep.init) }
    var canCommit: Bool { !isBusy && !title.trimmingCharacters(in: .whitespaces).isEmpty && (!chosen.isEmpty || status?.merging == true) }

    /// Another folder is open.
    func forget() {
        loadingDiff?.cancel()
        loadingLog?.cancel()
        status = nil
        (branches, leftOut, title, text) = ([], [], "", "")
        (commits, hasMore, commit, commitFiles) = ([], false, nil, [])
        (selection, rows, isCut, problem, last, asksWho) = (nil, [], false, nil, nil, false)
        (page, finding, picked, isNewPrivate) = (nil, "", nil, true)
        newName = RepositoryNames.suggestion(for: model.rootPath.map(Paths.name) ?? "")
        onRepository?(nil)
    }

    /// Asks for everything on show. While it is being asked, another wish to ask waits.
    func refresh() async {
        guard !isRefreshing else {
            again = true
            return
        }
        isRefreshing = true
        defer { isRefreshing = false }
        repeat {
            again = false
            guard let root = model.rootPath else { return }
            do {
                let new = try await model.client.send(GitStatus())
                guard root == model.rootPath else { continue }
                let before = status
                if new != status { status = new }
                leftOut.formIntersection(new.files.map(\.path))
                onRepository?(new.root)
                guard new.root != nil else { continue }
                let found = try await model.client.send(GitBranches()).branches
                guard root == model.rootPath else { continue }
                if found != branches { branches = found }
                if last != nil, last?.id != new.head { last = nil }
                followFiles(new)
                // A push changes no commit, but which of them are on the server.
                if tab == .history, before?.head != new.head || before?.ahead != new.ahead || before?.upstream != new.upstream || commits.isEmpty { loadLog() }
            } catch {
                if root == model.rootPath { tell(error) }
            }
        } while again && isSeen
    }

    /// Nobody looks. What is long is asked for again when somebody does.
    func rest() {
        show(nil)
        (commits, hasMore, commit, commitFiles) = ([], false, nil, [])
        FreeMemory.soon()
    }

    func tell(_ error: Error) {
        guard !(error is CancellationError) else { return }
        problem = error.localizedDescription
        needsSignIn = (error as? CoreError)?.code == .signIn
    }

    func pick(_ repository: Repository) {
        guard repository != picked else { return }
        picked = repository
        pickedBranch = repository.branch
        gitHub.loadBranches(of: repository)
    }

    // MARK: Files

    /// The file on show may be gone, or have other changes by now.
    private func followFiles(_ status: GitStatus.Response) {
        guard tab == .changes else { return }
        if let now = selection, now.commit == nil, let file = status.files.first(where: { $0.path == now.file.path }) {
            selection = Selection(file: file)
            loadDiff()
        } else if isWide, let first = status.files.first {
            show(first)
        } else {
            show(nil)
        }
    }

    func show(_ file: ChangedFile?, of commit: String? = nil) {
        let new = file.map { Selection(file: $0, commit: commit) }
        guard new != selection else { return }
        selection = new
        loadingDiff?.cancel()
        (rows, isCut) = ([], false)
        if new != nil { loadDiff() }
    }

    private func loadDiff() {
        guard let selection else { return }
        loadingDiff?.cancel()
        loadingDiff = Task {
            do {
                let answer = try await model.client.send(GitDiff(selection.file, commit: selection.commit))
                let rows = await Self.read(answer.text)
                guard !Task.isCancelled, self.selection == selection else { return }
                if rows != self.rows { self.rows = rows }
                isCut = answer.truncated
            } catch {
                // Meanwhile it may have been put away. The next look at the files says so.
                if !Task.isCancelled, self.selection == selection { rows = [] }
            }
        }
    }

    /// Not on the main thread: it may be long.
    private nonisolated static func read(_ text: String) async -> [DiffRow] { DiffReader.rows(text) }

    // MARK: Commits

    private func tabChanged() {
        show(nil)
        commit = nil
        if tab == .history { loadLog() } else if let status { followFiles(status) }
    }

    private func loadLog() {
        loadingLog?.cancel()
        loadingLog = Task {
            do {
                // As many as were there, so that nobody loses their place.
                let answer = try await model.client.send(GitLog(limit: min(max(60, commits.count), 500)))
                guard !Task.isCancelled else { return }
                (commits, hasMore) = (answer.commits, answer.more)
                if let now = commit, !commits.contains(where: { $0.id == now.id }) { show(commit: nil) }
                if isWide, commit == nil { show(commit: commits.first) }
            } catch {
                if !Task.isCancelled { tell(error) }
            }
        }
    }

    /// The end of the list came on screen.
    func loadMore() {
        guard hasMore else { return }
        hasMore = false
        let count = commits.count
        loadingLog = Task {
            guard let answer = try? await model.client.send(GitLog(skip: count)), !Task.isCancelled, commits.count == count else { return }
            let known = Set(commits.map(\.id))
            commits += answer.commits.filter { !known.contains($0.id) }
            hasMore = answer.more
        }
    }

    func show(commit new: Commit?) {
        guard new != commit else { return }
        commit = new
        commitFiles = []
        show(nil)
        guard let new else { return }
        Task {
            guard let files = try? await model.client.send(GitShow(id: new.id)).files, commit == new else { return }
            commitFiles = files
            if let first = files.first { show(first, of: new.id) }
        }
    }

    /// Back to the list, in the narrow pane.
    func goBack() {
        show(nil)
        commit = nil
        commitFiles = []
    }
}
