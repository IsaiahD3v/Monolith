import MonolithKit
import SwiftUI

/// The small title at the top of a side pane, and the line below it. The file tree has the same in AppKit.
struct PaneTitle<Side: View>: View {
    let title: String
    @ViewBuilder let side: () -> Side

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Text(title).font(.system(size: 11, weight: .medium)).foregroundStyle(.quiet)
                HStack {
                    Spacer()
                    side()
                }
            }
            .frame(height: 14)
            Divider()
        }
        .padding(.horizontal, 12).padding(.top, 8)
    }
}

extension PaneTitle where Side == EmptyView {
    init(title: String) { self.init(title: title) { EmptyView() } }
}

extension ShapeStyle where Self == Color {
    /// For titles and notes in the panes.
    static var quiet: Color { Color(nsColor: Theme.quiet) }
}
