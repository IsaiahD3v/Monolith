import Foundation

/// The one useful thing to do with the server now.
public enum SyncStep: Equatable, Sendable {
    case publish, pull(Int), push(Int), fetch

    /// Nil: there is no server, or no branch to keep in step with it.
    public init?(_ status: GitStatus.Response) {
        guard status.remote, status.branch != nil, status.head != nil || status.behind > 0 else { return nil }
        if status.upstream == nil {
            self = .publish
        } else if status.behind > 0 {
            self = .pull(status.behind)
        } else if status.ahead > 0 {
            self = .push(status.ahead)
        } else {
            self = .fetch
        }
    }

    public var action: GitSync.Action {
        switch self {
        case .publish, .push: .push
        case .pull: .pull
        case .fetch: .fetch
        }
    }

    public var title: String {
        switch self {
        case .publish: "Publish Branch"
        case .pull(let count): "Pull \(count)"
        case .push(let count): "Push \(count)"
        case .fetch: "Check for News"
        }
    }

    public var symbol: String {
        switch self {
        case .publish: "icloud.and.arrow.up"
        case .pull: "arrow.down"
        case .push: "arrow.up"
        case .fetch: "arrow.triangle.2.circlepath"
        }
    }

    public var explanation: String {
        switch self {
        case .publish: "The server doesn’t have this branch yet"
        case .pull(let count): "\(Words.commits(count)) on the server \(count == 1 ? "isn’t" : "aren’t") on this Mac yet"
        case .push(let count): "\(Words.commits(count)) \(count == 1 ? "is" : "are") only on this Mac"
        case .fetch: "Looks for new commits on the server"
        }
    }
}

/// Short words for numbers, times and people.
public enum Words {
    public static func commits(_ count: Int) -> String { count == 1 ? "1 commit" : "\(count) commits" }
    public static func files(_ count: Int) -> String { count == 1 ? "1 File" : "\(count) Files" }

    /// The button: "Commit 3 Files to main".
    public static func commitButton(files count: Int, branch: String?, merging: Bool) -> String {
        if merging { return "Finish the Merge" }
        return (count == 0 ? "Commit" : "Commit \(files(count))") + (branch.map { " to \($0)" } ?? "")
    }

    /// "now", "5 min", "3 h", "yesterday", "4 days", and the date after a week.
    public static func ago(_ milliseconds: Int, now: Date = Date()) -> String {
        let date = Date(timeIntervalSince1970: Double(milliseconds) / 1000)
        let seconds = now.timeIntervalSince(date)
        switch seconds {
        case ..<60: return "now"
        case ..<3600: return "\(Int(seconds / 60)) min"
        case ..<86_400: return "\(Int(seconds / 3600)) h"
        case ..<172_800: return "yesterday"
        case ..<604_800: return "\(Int(seconds / 86_400)) days"
        default:
            let format = DateFormatter()
            format.dateStyle = .medium
            format.timeStyle = .none
            return format.string(from: date)
        }
    }

    /// "Ada Lovelace" is "A".
    public static func initial(_ name: String) -> String {
        name.first { $0.isLetter || $0.isNumber }.map { String($0).uppercased() } ?? "?"
    }

    /// The same person always has the same colour.
    public static func colorNumber(_ name: String, of count: Int) -> Int {
        Int(name.utf8.reduce(UInt32(5381)) { $0 &* 33 ^ UInt32($1) } % UInt32(count))
    }

    /// What the user could have left in a file of a merge.
    public static func hasMarks(_ text: String) -> Bool {
        text.hasPrefix("<<<<<<< ") || text.contains("\n<<<<<<< ") || text.contains("\n>>>>>>> ")
    }
}
