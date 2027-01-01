import Foundation
#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

/// One run of the core: the process and its two pipes.
final class Connection: @unchecked Sendable {
    let process = Process()
    var onLine: ((Data) -> Void)?
    var onEnd: (() -> Void)?

    private let input = Pipe()
    private let output = Pipe()
    private let writer = DispatchQueue(label: "monolith.core.writer", qos: .userInitiated)
    private let exited = DispatchSemaphore(value: 0)
    private let endLock = NSLock()
    private var didEnd = false
    private var inputOpen = true // only touched on `writer`

    init(executable: URL, arguments: [String]) {
        process.executableURL = executable
        process.arguments = arguments
        process.qualityOfService = .userInitiated // terminals and runs inherit it
        process.standardInput = input
        process.standardOutput = output // stderr goes where the app's goes
    }

    func start() throws {
        // Writing to a core that has died must give an error, not end the app.
        #if canImport(Darwin)
        _ = fcntl(input.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1)
        #else
        signal(SIGPIPE, SIG_IGN)
        #endif
        process.terminationHandler = { [self] _ in
            exited.signal()
            // Normally the reader sees the end of the output first. Don't depend on it: a program
            // that the core started could still hold the pipe open.
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.3) { self.end() }
        }
        do {
            try process.run()
        } catch {
            process.terminationHandler = nil
            throw error
        }
        let reader = Thread { [self] in read() }
        reader.name = "monolith.core.reader"
        reader.qualityOfService = .userInitiated
        reader.start()
    }

    func write(_ line: Data) {
        writer.async { [self] in
            guard inputOpen else { return }
            let fd = input.fileHandleForWriting.fileDescriptor
            let ok = line.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) -> Bool in
                var sent = 0
                while sent < bytes.count {
                    #if canImport(Darwin)
                    let n = Darwin.write(fd, bytes.baseAddress! + sent, bytes.count - sent)
                    #else
                    let n = Glibc.write(fd, bytes.baseAddress! + sent, bytes.count - sent)
                    #endif
                    if n > 0 { sent += n } else if errno != EINTR { return false }
                }
                return true
            }
            if !ok { closeNow() }
        }
    }

    /// Closes the core's stdin once everything before it is written.
    func closeInput() { writer.async { [self] in closeNow() } }

    private func closeNow() {
        guard inputOpen else { return }
        inputOpen = false
        try? input.fileHandleForWriting.close()
    }

    func waitForExit(_ seconds: TimeInterval) -> Bool {
        guard exited.wait(timeout: .now() + seconds) == .success else { return false }
        exited.signal() // stays signalled for the next caller
        return true
    }

    func kill() {
        if process.isRunning { _ = Foundation.kill(process.processIdentifier, SIGKILL) }
    }

    private func read() {
        let fd = output.fileHandleForReading.fileDescriptor
        var buffer = [UInt8](repeating: 0, count: 64 * 1024)
        var line = Data()
        while true {
            #if canImport(Darwin)
            let n = Darwin.read(fd, &buffer, buffer.count)
            #else
            let n = Glibc.read(fd, &buffer, buffer.count)
            #endif
            if n < 0 && errno == EINTR { continue }
            if n <= 0 { break }
            var rest = buffer[0..<n]
            while let newline = rest.firstIndex(of: 10) {
                line.append(contentsOf: rest[rest.startIndex..<newline])
                if !line.isEmpty { onLine?(line) }
                line = Data()
                rest = rest[(newline + 1)...]
            }
            line.append(contentsOf: rest)
        }
        try? output.fileHandleForReading.close()
        kill() // a core that closed its output is of no use
        end()
    }

    private func end() {
        endLock.lock()
        let first = !didEnd
        didEnd = true
        endLock.unlock()
        if first {
            closeInput()
            onEnd?()
        }
    }
}
