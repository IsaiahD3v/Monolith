import AppKit
import MonolithKit

/// Runs, terminals and the offer to install.
extension SnapshotRun {
    /// Opens a file and presses the Run button.
    func run(_ name: String) async {
        await openFile(name)
        await wait("\(name) can be run", found: { runButton?.toolTip ?? "" }) { runButton?.isEnabled == true && runButton?.title == "Run" }
        runButton?.performClick(nil)
        await wait("running it shows the terminal", found: { tabs.joined(separator: "; ") }) { isTerminalVisible && terminal.hasFocus }
    }

    private func clickCode() async {
        if let text = editor.pane?.textView { click(text) }
        await pause(0.5)
    }

    func runs() async {
        func found() -> String { tabs.joined(separator: "; ") }
        await run("app/orders.py")
        await wait("its end shows exit 0", found: found) { tabs.contains("orders.py, exit 0") }
        await picture("run")
        await clickCode()
        check("clicking the code hides the terminal", !isTerminalVisible)
        check("and gives the code the focus", main.firstResponder === editor.pane?.textView)
        await picture("code-clicked")

        await run("scripts/fail.sh")
        await wait("a failed run shows its exit code", found: found) { tabs.contains("fail.sh, exit 3") }

        await run("scripts/wait.sh")
        await wait("a program that keeps running", found: found) { terminal.isRunActive && tabs.contains("wait.sh") }
        await clickCode()
        check("hiding the terminal doesn't stop it", !isTerminalVisible && terminal.isRunActive)
        controller.perform(.toggleTerminal)
        await wait("the terminal key shows it again") { isTerminalVisible && terminal.hasFocus }
        runButton?.performClick(nil)
        await wait("Stop ends it", found: found) { !terminal.isRunActive && tabs.contains { $0.hasPrefix("wait.sh, ") } }

        let pin = all(NSButton.self, in: terminal.view).first { $0.toolTip == "Keep the terminal open" }
        pin?.performClick(nil)
        await clickCode()
        check("a pinned terminal stays when the code is clicked", terminal.isPinned && isTerminalVisible)
        await picture("pinned")
        pin?.performClick(nil)
        await clickCode()
        check("without the pin it hides again", !terminal.isPinned && !isTerminalVisible)

        controller.perform(.newTerminal)
        controller.perform(.newTerminal)
        await wait("two shells open beside the runs", found: found) { tabs.count == 5 && areShellsReady }
        await pause(1.5) // for their prompts
        check("and have numbers", tabs.contains("Terminal 1") && tabs.contains("Terminal 2"), found())
        await picture("terminals")
        await tabNames()
    }

    /// A tab is called after what runs in it, until the user gives it a name.
    private func tabNames() async {
        func found() -> String { tabs.joined(separator: "; ") }
        func enter(_ text: String) {
            let termID = terminal.panel.selectedID.flatMap { terminal.sessions[$0]?.termID }
            if let termID { model.client.post(TermInput(termID: termID, data: Data(text.utf8))) }
        }
        enter("sleep 60\r")
        await wait("a tab is called after its program", found: found) { tabs.contains("sleep") }
        enter("\u{03}")
        await wait("and gets its own name back", found: found) { tabs.contains("Terminal 2") && !tabs.contains("sleep") }
        guard let tab = all(TerminalTabView.self, in: terminal.view).first(where: { $0.accessibilityLabel() == "Terminal 2" }) else { return }
        check("it says how to rename it", tab.toolTip == "Double-click to edit")
        doubleClick(tab)
        await wait("a double click lets it be renamed") { tab.isTyping && main.firstResponder is NSTextView }
        (main.firstResponder as? NSTextView)?.insertText("server", replacementRange: NSRange(location: NSNotFound, length: 0))
        await picture("rename-tab")
        (main.firstResponder as? NSTextView)?.doCommand(by: #selector(NSResponder.insertNewline(_:)))
        await wait("Return keeps the name, and the terminal has the keyboard", found: found) { tabs.contains("server") && terminal.hasFocus }
        enter("sleep 60\r")
        await pause(0.8)
        check("it stays while something runs", tabs.contains("server") && !tabs.contains("sleep"), found())
        enter("\u{03}")
        await pause(0.5)
    }

    /// Installs a language for real, so only on a machine that is thrown away afterwards.
    func installs() async {
        let path = root + "/scripts/hello.fish"
        try? "echo hello from fish\n".write(toFile: path, atomically: true, encoding: .utf8)
        await openFile(path)
        await wait("the pop-up offers the missing language") { controller.installPopover.isShown }
        await picture("install")
        guard let offer = controller.run.offer else { return check("there is something to install", false) }
        controller.installPopover.close()
        controller.install(offer)
        await wait("Homebrew installs it", seconds: 150, found: { tabs.joined(separator: "; ") }) { tabs.contains("Install fish, exit 0") }
        await picture("installed")
        await run("scripts/hello.fish")
        await wait("and it runs", found: { tabs.joined(separator: "; ") }) { tabs.contains("hello.fish, exit 0") }
        check("it isn't on the PATH", !FileManager.default.fileExists(atPath: "/opt/homebrew/bin/fish"))
        await clickCode()
    }
}
