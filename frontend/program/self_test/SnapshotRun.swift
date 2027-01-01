import AppKit
import MonolithKit

/// The app testing itself, for tests/mac/run.sh: it goes through the main steps in the real window, takes a
/// picture after each, checks what happened, and quits with exit code 1 if something was wrong.
///
/// Only `--snapshots FOLDER --sample FOLDER` starts it, and only in the copy of the app that run.sh makes. That
/// copy has an identifier of its own, so nobody's settings, open folder or files are ever touched.
@MainActor
final class SnapshotRun {
    let controller: MainWindowController
    let model: AppModel
    let main: NSWindow
    let editor: EditorViewController
    let terminal: TerminalPanelViewController
    let agent: AgentPaneViewController
    let tree: FileTreeViewController
    let split: SplitLayout
    let sample: String

    /// Seconds from the start of the process to the window on screen, if run.sh said when it started.
    let startTime: Double?

    let folder: String
    var pictures = 0
    private var failures = 0

    /// Nil in every normal launch.
    init?(controller: MainWindowController, model: AppModel) {
        guard CommandLine.arguments.contains("--snapshots") else { return nil }
        guard Bundle.main.bundleIdentifier == "local.monolith.Monolith.snapshots",
              let folder = Self.argument("--snapshots"), let sample = Self.argument("--sample"),
              let window = controller.window
        else {
            print("--snapshots is only for tests/mac/run.sh")
            exit(2)
        }
        (self.controller, self.model, self.main, self.folder, self.sample) = (controller, model, window, folder, sample)
        (editor, terminal, agent, tree, split) = (controller.editor, controller.terminal, controller.agent, controller.tree, controller.split)
        window.displayIfNeeded()
        CATransaction.flush()
        startTime = Self.argument("--started").flatMap(Double.init).map { Date().timeIntervalSince1970 - $0 }
    }

    private static func argument(_ name: String) -> String? {
        guard let index = CommandLine.arguments.firstIndex(of: name) else { return nil }
        return CommandLine.arguments.dropFirst(index + 1).first
    }

    func start() {
        Attention.shared.fixed = .using // nobody touches the test's app
        Task {
            await comeToFront()
            if CommandLine.arguments.contains("--measure") { await measure() } else if CommandLine.arguments.contains("--heavy") { await heavyUse() } else if CommandLine.arguments.contains("--real") { await realDay() } else { await steps() }
            await quit()
        }
    }

    /// Started from a shell, the app may stay in the background. `open` brings the running copy to the front.
    private func comeToFront() async {
        await pause(0.5)
        if !NSApplication.shared.isActive { _ = await tool("/usr/bin/open", [Bundle.main.bundlePath]) }
        await wait("Monolith comes to the front") { NSApplication.shared.isActive && main.isKeyWindow }
    }

    private func quit() async {
        // run.sh looks for these once the app has gone.
        let terminals = (try? await model.client.send(TermList()).terms.map(\.pid)) ?? []
        let processes = terminals + [Int(model.client.processID ?? 0)]
        try? processes.map(String.init).joined(separator: "\n").write(toFile: folder + "/pids", atomically: true, encoding: .utf8)

        check("quitting has nothing to ask", !controller.needsToAskBeforeQuitting, "unsaved: \(editor.editedPaths), busy: \(terminal.busyTitles + agent.busyTitles)")
        say("done")
        exitCode = failures == 0 ? 0 : 1
        atexit { _exit(exitCode) } // the normal way of quitting always ends with 0
        if controller.needsToAskBeforeQuitting { _exit(1) } // the question would wait for an answer until run.sh gives up
        NSApplication.shared.terminate(nil)
    }

    /// At once and unbuffered, so that the last line shows where it stopped after a crash.
    func say(_ line: String) { FileHandle.standardOutput.write(Data((line + "\n").utf8)) }

    func check(_ what: String, _ isRight: Bool, _ found: String = "") {
        if !isRight { failures += 1 }
        say((isRight ? "ok    " : "FAIL  ") + what + (isRight || found.isEmpty ? "" : " (\(found))"))
    }
}

/// For `atexit`, which takes no context.
nonisolated(unsafe) private var exitCode: Int32 = 0
