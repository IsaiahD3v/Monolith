import MonolithKit
import SwiftUI

/// No folder, no Git, or a folder that Git doesn't know yet.
struct NoRepository: View {
    @ObservedObject var store: SourceStore
    let onMove: (() -> Void)?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            if !store.hasFolder {
                Message(symbol: "folder", title: "No folder open", text: "Source control keeps every version of the folder you work in") {
                    Button("Open Folder…") { store.onOpenFolder?() }.buttonBorderShape(.capsule)
                    Button("Open from GitHub…") { store.open(.open) }.buttonBorderShape(.capsule)
                }
            } else if let status = store.status {
                if !status.git {
                    Message(symbol: "shippingbox", title: "Git isn’t installed", text: "Source control needs Git. Apple’s command line tools have it, and macOS installs them for you.") {
                        Button("Install…") { store.install() }.disabled(store.isBusy)
                    }
                } else {
                    Message(symbol: "arrow.triangle.branch", title: "Keep every version",
                            text: "Once it is started, you can save a version of this folder whenever something works, see what changed since, and go back") {
                        MainButton(title: "Start Source Control") { store.start() }.disabled(store.isBusy)
                        Button("Open from GitHub…") { store.open(.open) }.buttonBorderShape(.capsule).disabled(store.isBusy)
                    }
                }
            } else {
                Color.clear
            }
            if let onMove { MoveButton(toPane: true, action: onMove).padding(12) }
        }
    }
}

/// Everything is committed. What is left to do is with the server.
struct NothingToCommit: View {
    @ObservedObject var store: SourceStore
    let status: GitStatus.Response

    var body: some View {
        if status.head == nil, let step = store.step {
            Message(symbol: step.symbol, title: "GitHub has files for this folder", text: step.explanation) {
                Button(step.title) { store.sync(step.action) }.disabled(store.isBusy)
            }
        } else if status.head == nil {
            Message(symbol: "doc", title: "No files yet", text: "Write something, then commit it here") { EmptyView() }
        } else if !status.remote {
            Message(symbol: "checkmark.circle", title: "Everything is committed",
                    text: "Only this Mac has it so far") {
                MainButton(title: "Publish to GitHub…") { store.open(.publish) }.disabled(store.isBusy)
            }
        } else if let step = store.step, step != .fetch {
            Message(symbol: step.symbol, title: "Everything is committed", text: step.explanation) {
                Button(step.title) { store.sync(step.action) }.disabled(store.isBusy)
            }
        } else {
            Message(symbol: "checkmark.circle", title: "Everything is committed", text: "The server has all of it") { EmptyView() }
        }
    }
}
