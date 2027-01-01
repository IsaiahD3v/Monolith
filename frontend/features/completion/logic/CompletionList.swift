import Foundation

/// The names the core gave for a prefix. As long as the user types on, they are filtered here, without asking again.
struct CompletionList {
    private let prefix: String
    private let isComplete: Bool
    private let names: [CompleteNames.Name]

    init(_ answer: CompleteNames.Response, for prefix: String) {
        (names, isComplete, self.prefix) = (answer.names, answer.complete, prefix)
    }

    func covers(_ typed: String) -> Bool { typed == prefix || isComplete && typed.hasPrefix(prefix) }

    /// The same capitals first, then the order of the core, which knows what is near.
    func matching(_ typed: String) -> [CompleteNames.Name] {
        let small = typed.lowercased()
        let found = names.filter { $0.name != typed && $0.name.lowercased().hasPrefix(small) }
        return found.filter { $0.name.hasPrefix(typed) } + found.filter { !$0.name.hasPrefix(typed) }
    }
}
