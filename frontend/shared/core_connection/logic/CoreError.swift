import Foundation

/// What can go wrong with a request, in words for the user.
public struct CoreError: LocalizedError, Decodable, Equatable, Sendable {
    public enum Code: String, Sendable {
        case badRequest = "bad_request", unknownMethod = "unknown_method", notFound = "not_found", exists
        case permission, isDir = "is_dir", notDir = "not_dir", notEmpty = "not_empty", conflict
        case tooLarge = "too_large", binary, encoding, noRunner = "no_runner", noTerm = "no_term", io
        case outsideRoot = "outside_root"
        // From Git.
        case noRepo = "no_repo", noIdentity = "no_identity", signIn = "sign_in", offline, merge, nothing, refused, noBranch = "no_branch"
        // From GitHub's own tool.
        case noGitHubTool = "no_gh", cancelled
        /// The app's own: the core stopped before it answered, or can't be started.
        case stopped
        /// The app's own: no answer in time. The request may still have been carried out.
        case timeout
        /// The app's own: an answer that doesn't fit the contract, or an unknown error code.
        case badReply = "bad_reply"
    }

    public let code: Code
    public let message: String

    public init(_ code: Code, _ message: String) {
        self.code = code
        self.message = message
    }

    private enum CodingKeys: String, CodingKey { case code, message }

    public init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        code = Code(rawValue: try box.decode(String.self, forKey: .code)) ?? .badReply
        message = try box.decodeIfPresent(String.self, forKey: .message) ?? ""
    }

    public var errorDescription: String? { message.isEmpty ? code.rawValue : message }
}
