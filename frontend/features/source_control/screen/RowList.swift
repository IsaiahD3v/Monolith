import AppKit
import SwiftUI

/// A long list that only has the rows on screen, and uses them again for others. SwiftUI's own lists don't: one
/// keeps each row that was ever on screen, the other makes all of them first. 424 files took 239 MB.
struct RowList<Item: Identifiable & Equatable, Row: View>: NSViewRepresentable {
    let items: [Item]
    let height: (Item) -> CGFloat
    /// Stands under the last row.
    var footer: AnyView?
    /// The footer came into sight.
    var onEnd: (() -> Void)?
    @ViewBuilder let row: (Item) -> Row

    func makeCoordinator() -> RowSource<Item, Row> { RowSource(self) }

    func makeNSView(context: Context) -> NSScrollView {
        let table = NSTableView(), scroll = NSScrollView()
        table.addTableColumn(NSTableColumn(identifier: .init("row")))
        table.headerView = nil
        table.style = .plain
        table.backgroundColor = .clear
        table.intercellSpacing = .zero
        table.selectionHighlightStyle = .none
        table.refusesFirstResponder = true
        table.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        table.dataSource = context.coordinator
        table.delegate = context.coordinator
        scroll.documentView = table
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .noBorder
        scroll.drawsBackground = false
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        if let table = scroll.documentView as? NSTableView { context.coordinator.show(self, in: table) }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSScrollView, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions(by: CGSize(width: 250, height: 200))
    }
}

/// Gives the table its rows.
@MainActor
final class RowSource<Item: Identifiable & Equatable, Row: View>: NSObject, NSTableViewDataSource, NSTableViewDelegate {
    private var list: RowList<Item, Row>

    init(_ list: RowList<Item, Row>) { self.list = list }

    func show(_ new: RowList<Item, Row>, in table: NSTableView) {
        let isSame = new.items == list.items && (new.footer == nil) == (list.footer == nil)
        list = new
        guard isSame else { return table.reloadData() }
        // What is selected or ticked may be different.
        table.enumerateAvailableRowViews { view, index in
            guard new.items.indices.contains(index) else { return }
            (view.view(atColumn: 0) as? NSHostingView<PlacedRow<Row>>)?.rootView = PlacedRow(row: new.row(new.items[index]))
        }
    }

    func numberOfRows(in tableView: NSTableView) -> Int { list.items.count + (list.footer == nil ? 0 : 1) }

    func tableView(_ tableView: NSTableView, heightOfRow index: Int) -> CGFloat {
        list.items.indices.contains(index) ? list.height(list.items[index]) : 36
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row index: Int) -> NSView? {
        guard list.items.indices.contains(index) else {
            if let onEnd = list.onEnd { Task { onEnd() } }
            return list.footer.map { Self.host($0, "footer") }
        }
        let content = PlacedRow(row: list.row(list.items[index]))
        if let old = tableView.makeView(withIdentifier: .init("row"), owner: nil) as? NSHostingView<PlacedRow<Row>> {
            old.rootView = content
            return old
        }
        return Self.host(content, "row")
    }

    private static func host<Content: View>(_ content: Content, _ name: String) -> NSView {
        let view = NSHostingView(rootView: content)
        // The table says how large it is.
        view.sizingOptions = []
        view.identifier = .init(name)
        return view
    }
}

/// A row as wide as the list.
struct PlacedRow<Row: View>: View {
    let row: Row

    var body: some View { row.padding(.horizontal, 4).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading) }
}
