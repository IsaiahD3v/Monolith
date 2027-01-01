import AppKit
import MonolithKit

/// The first window and its two choices.
extension SnapshotRun {
    /// Nothing was open the last time.
    func welcomes() async {
        main.orderOut(nil)
        controller.welcome()
        guard let first = controller.welcomeWindow?.window else { return check("the first window is there", false) }
        await pause(0.4)
        check("the first window comes alone", first.isVisible && !main.isVisible)
        await picture("welcome", of: first)
        first.performClose(nil)
        await wait("going on shows the main window") { main.isVisible && !first.isVisible && controller.welcomeWindow == nil }
    }

    /// With a folder whose name the user would have typed.
    func newProject() async {
        let before = root, folder = Paths.folder(before) + "/Brand New"
        controller.welcome()
        let first = controller.welcomeWindow?.window
        controller.welcomeWindow?.onNewProject?(URL(fileURLWithPath: folder))
        await wait("a new project is a new folder, and open", found: { root }) { Paths.name(root) == "Brand New" && first?.isVisible == false && main.isVisible }
        try? "kept\n".write(toFile: folder + "/kept.txt", atomically: true, encoding: .utf8)
        controller.startProject(in: URL(fileURLWithPath: before))
        await wait("a folder that is there already is only opened", found: { root }) { root == before }
        controller.startProject(in: URL(fileURLWithPath: folder))
        await wait("and keeps what is in it") { Paths.name(root) == "Brand New" && FileManager.default.fileExists(atPath: folder + "/kept.txt") }
        controller.open([URL(fileURLWithPath: before)])
        await wait("back in the folder before", found: { root }) { root == before }
    }
}
