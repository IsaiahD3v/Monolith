import Foundation

/// Finds mistakes, in the background. Nothing on screen uses it yet.
///
/// At most one question is on its way. The answer to an older one is dropped.
@MainActor
public final class CodeChecker {
    private let client: CoreClient
    private var check: Task<Void, Never>?
    private var checkNumber = 0

    /// The mistakes in the document that was checked last.
    public private(set) var problems: (path: String, list: [CodeProblem])?

    public var onProblems: () -> Void = {}

    public init(_ client: CoreClient) { self.client = client }

    /// `thoroughly`: with the language's own tool, for after a save. Else brackets and strings, after a pause in typing.
    public func check(_ document: Document, thoroughly: Bool) {
        check?.cancel()
        checkNumber += 1
        let number = checkNumber, path = document.path, language = document.language
        check = Task { [weak self, client] in
            if !thoroughly { try? await Task.sleep(for: .milliseconds(400), tolerance: .milliseconds(100)) }
            guard !Task.isCancelled else { return }
            let text = String(document.text())
            let found = thoroughly
                ? try? await client.send(CheckFile(path: path, language: language, text: text)).problems
                : try? await client.send(CheckBrackets(path: path, language: language, text: text)).problems
            guard let self, let found, number == self.checkNumber else { return }
            self.problems = (path, found)
            self.onProblems()
        }
    }
}
