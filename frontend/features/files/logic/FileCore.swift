// What a document needs from the core. The tests have a stand-in.

import Foundation

/// What a document needs from the core. `CoreClient` is the real one; tests bring their own.
public protocol FileCore: Sendable {
    func read(_ path: String) async throws -> FileRead.Response
    func write(_ request: FileWrite) async throws -> FileWrite.Response
    /// Makes an empty file. Throws `exists` if there is one.
    func create(_ path: String) async throws
    /// The version of the file on disk.
    func version(of path: String) async throws -> String
}

extension CoreClient: FileCore {
    public func read(_ path: String) async throws -> FileRead.Response { try await send(FileRead(path: path, reading)) }
    public func write(_ request: FileWrite) async throws -> FileWrite.Response { try await send(request) }
    public func create(_ path: String) async throws { _ = try await send(FileCreate(path: path)) }
    public func version(of path: String) async throws -> String { try await send(FileStat(path: path)).version }
}
