// What every message between the app and the core looks like: a request with its answer, or an event.

import Foundation

// Every method and event of docs/CONTRACT.md as a Codable type.
// Use: let file = try await client.send(FileRead(path: path))

/// A request to monolith-core. The request value itself is the `params` object.
public protocol CoreRequest: Encodable, Sendable {
    associatedtype Response: Decodable & Sendable
    static var method: String { get }
    /// Seconds to wait for an answer.
    static var timeout: TimeInterval { get }
}

extension CoreRequest {
    public static var timeout: TimeInterval { 30 }
}

/// An event from monolith-core. The value is the `params` object.
public protocol CoreEvent: Decodable, Sendable {
    static var name: String { get }
}

/// The result `{}`.
public struct Empty: Codable, Sendable, Equatable {
    public init() {}
}
