import Foundation

/// Names to complete what is being typed, in the background. Nothing on screen uses it yet.
///
/// At most one question is on its way. The answer to an older one is dropped.
@MainActor
public final class NameCompleter {
    private let client: CoreClient
    private var completion: Task<[CompleteNames.Name], Never>?
    private var completionNumber = 0
    private var names: (path: String, start: Int, list: CompletionList)?

    public init(_ client: CoreClient) { self.client = client }

    /// How much text around the cursor the core looks at.
    static let near = 20_000

    /// The names that fit what stands before the cursor, best first. Typing on filters the list that is here already.
    public func complete(_ document: Document, at cursor: Int) async -> [CompleteNames.Name] {
        let text = document.text()
        guard let word = TextPlaces.name(at: cursor, in: text), word.location < cursor else {
            names = nil
            return []
        }
        let prefix = text.substring(with: NSRange(location: word.location, length: cursor - word.location))
        if let names, names.path == document.path, names.start == word.location, names.list.covers(prefix) { return names.list.matching(prefix) }

        completion?.cancel()
        completionNumber += 1
        let number = completionNumber
        let from = max(0, word.location - Self.near), to = min(text.length, cursor + Self.near)
        let question = CompleteNames(path: document.path, language: document.language, prefix: prefix,
                                     before: text.substring(with: text.whole(NSRange(location: from, length: word.location - from))),
                                     after: text.substring(with: text.whole(NSRange(location: cursor, length: to - cursor))))
        let task = Task { [weak self, client] () -> [CompleteNames.Name] in
            guard let answer = try? await client.send(question), let self, number == self.completionNumber else { return [] }
            let list = CompletionList(answer, for: prefix)
            self.names = (question.path, word.location, list)
            return list.matching(prefix)
        }
        completion = task
        return await task.value
    }
}
