import MonolithKit
import SwiftUI

/// The title of the pane and, once something runs, a box with its name,
/// like the paragraph style at the top of the Pages inspector.
struct AgentHeader: View {
    @ObservedObject var state: AgentPaneState

    var body: some View {
        VStack(spacing: 8) {
            PaneTitle(title: "Coding Agent")
            Group { program }.padding(.horizontal, 12)
        }
        .padding(.bottom, 8)
    }

    @ViewBuilder private var program: some View {
        switch state.agent.phase {
        case .idle: EmptyView()
        case .running: box(nil) { button("Stop", state.onClose); button("Restart", state.onStart) }
        case .ended(let end): box(end.label) { button("Close", state.onClose); main("Restart", state.onStart) }
        case .settingUp(.install): box("Installing") { button("Cancel", state.onClose) }
        case .settingUp(.signIn): box("Signing in") { button("Cancel", state.onClose) }
        case .setUpFailed(let step, let end):
            box("\(step == .install ? "Not installed" : "Not signed in"), \(end.label)") {
                button("Close", state.onClose)
                main("Try Again") { state.onSetUp(step) }
            }
        }
    }

    private func box<B: View>(_ detail: String?, @ViewBuilder buttons: () -> B) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(state.agent.name).font(.system(size: 13, weight: .medium)).lineLimit(1)
                if let detail { Text(detail).font(.system(size: 11)).foregroundStyle(.quiet).lineLimit(1) }
            }
            Spacer(minLength: 4)
            buttons()
        }
        .controlSize(.small)
        .padding(12)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
    }

    private func button(_ title: String, _ action: @escaping () -> Void) -> some View {
        Button(title, action: action).buttonBorderShape(.capsule)
    }

    private func main(_ title: String, _ action: @escaping () -> Void) -> some View {
        MainButton(title: title, action: action)
    }
}
