import AppKit
import MonolithKit

/// The numbers of docs/PERFORMANCE.md that need a Mac, as rows of a Markdown table. They never fail the test.
extension SnapshotRun {
    var now: Double { ProcessInfo.processInfo.systemUptime }
    func row(_ what: String, _ found: String, _ target: String = "") { say("| \(what) | \(found) | \(target) |") }
    func ms(_ seconds: Double) -> String { String(format: "%.1f ms", seconds * 1000) }

    /// Everything that was drawn up to here has been handed to the window server.
    func show() {
        main.displayIfNeeded()
        CATransaction.flush()
    }

    func measure() async {
        model.settings.autosave = 0 // saving is measured by itself
        if let startTime { row("Start of the process to first window, second start", ms(startTime), "400 ms") }
        controller.open([URL(fileURLWithPath: sample)])
        await wait("a folder opens") { model.rootPath != nil }
        await openFile((model.rootPath ?? sample) + "/app/orders.py")
        await wait("the code gets its colours") { isColoured }
        await pause(8) // the core reads the shell's environment, which may take 5 s
        await memory("sample open", coreTarget: "20 MB resident")
        await pinching()
        await sliding()
        await longDay()
        await work()
        await idle()
        await largeFile()
        await memory("5 MB file open")
        await terminalSpeed()
    }

    func memory(_ when: String, coreTarget: String = "", core: Bool = true) async {
        for (name, pid, target) in [("Monolith", getpid(), "100 MB footprint"), ("monolith-core", model.client.processID ?? 0, coreTarget)].prefix(core ? 2 : 1) {
            let resident = await usage(pid).resident
            row("Memory of \(name), \(when)", String(format: "%.0f MB footprint, %.0f MB resident", footprint(pid), resident), target)
        }
    }

    private func idle() async {
        let core = model.client.processID ?? 0
        // Asking `ps` costs the app some time itself, so the app is looked at last before the pause, and first after it.
        let coreBefore = await usage(core).cpu, appBefore = await usage(getpid()).cpu
        await pause(10)
        let appAfter = await usage(getpid()).cpu, coreAfter = await usage(core).cpu
        // `ps` counts in hundredths of a second, so 0.1 % is the least it can tell.
        row("CPU while idle for 10 s: Monolith", String(format: "%.1f %%", (appAfter - appBefore) * 10), "0 %")
        row("CPU while idle for 10 s: monolith-core", String(format: "%.1f %%", (coreAfter - coreBefore) * 10), "0 %")
    }

    /// Resident memory in MB and CPU seconds so far.
    private func usage(_ pid: Int32) async -> (resident: Double, cpu: Double) {
        let words = await tool("/bin/ps", ["-o", "rss=,time=", "-p", String(pid)]).split(whereSeparator: \.isWhitespace)
        guard words.count == 2 else { return (0, 0) }
        let cpu = words[1].split(separator: ":").reduce(0.0) { $0 * 60 + (Double($1) ?? 0) } // 0:01.23
        return ((Double(words[0]) ?? 0) / 1024, cpu)
    }
}

/// What Activity Monitor calls Memory, in MB.
func footprint(_ pid: Int32) -> Double {
    var info = rusage_info_v4()
    let result = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
    }
    return result == 0 ? Double(info.ri_phys_footprint) / 1_048_576 : 0
}
