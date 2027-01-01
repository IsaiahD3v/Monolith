// The card in the middle, with one thing to do.

import MonolithKit
import SwiftUI

/// While nothing runs: one agent, and the one thing to do next.
struct AgentCard: View {
    @ObservedObject var state: AgentPaneState

    var body: some View {
        if state.agent.phase == .idle {
            VStack(spacing: 12) {
                Spacer()
                Text(state.agent.name).font(.system(size: 17, weight: .semibold))
                next
                if let problem = state.problem {
                    Text(problem).font(.system(size: 11)).foregroundStyle(.red).textSelection(.enabled)
                }
                Spacer()
                Spacer()
                Text("Other agents are in the Window menu")
                    .font(.system(size: 11)).foregroundStyle(.quiet)
            }
            .multilineTextAlignment(.center)
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            Color.clear
        }
    }

    @ViewBuilder private var next: some View {
        switch state.agent.card {
        case .looking:
            text("One moment…")
        case .install(let name, let command):
            text("\(name) isn’t installed yet. Monolith can run its installer for you:")
            Text(command).font(.system(size: 11, design: .monospaced)).foregroundStyle(.quiet).textSelection(.enabled)
            MainButton(title: "Install \(name)") { state.onSetUp(.install) }
        case .website(let name, let url):
            text("\(name) isn’t installed yet. Its website says how.")
            MainButton(title: "Open Website") { state.onWebsite(url) }
        case .signIn:
            text("Sign in with your Claude account. Your browser opens for it, and Monolith never sees your password.")
            MainButton(title: "Sign In") { state.onSetUp(.signIn) }
        case .start(let name):
            if state.hasFolder {
                text("Works in the open folder")
                MainButton(title: "Start \(name)", action: state.onStart)
            } else {
                text("Open a folder first. \(name) works in it.")
                MainButton(title: "Open Folder…", action: state.onOpenFolder)
            }
        }
    }

    private func text(_ text: String) -> some View {
        Text(text).font(.system(size: 12)).foregroundStyle(.quiet).fixedSize(horizontal: false, vertical: true)
    }
}
