// The first and the last request to the core, and what the app tells itself when the core is lost.

import Foundation

public struct CoreHello: CoreRequest {
    public static let method = "core.hello"
    public static let timeout: TimeInterval = 10
    public var client: String
    public var `protocol`: Int
    public init(client: String = "Monolith", protocol version: Int = MonolithKit.protocolVersion) {
        self.client = client
        self.protocol = version
    }
    public struct Response: Codable, Sendable, Equatable {
        public let name: String
        public let version: String
        public let `protocol`: Int
        public let pid: Int
    }
}

public struct CoreShutdown: CoreRequest {
    public static let method = "core.shutdown"
    public typealias Response = Empty
    public init() {}
}

/// Sent by the app itself, not the core: the core crashed. Every terminal is gone.
public struct CoreLost: CoreEvent, Equatable {
    public static let name = "app.core_lost"
    public init() {}
}

/// Sent by the app itself, not the core: a new core is ready and has the open folder again.
/// Reload what you show.
public struct CoreRestarted: CoreEvent, Equatable {
    public static let name = "app.core_restarted"
    public init() {}
}
