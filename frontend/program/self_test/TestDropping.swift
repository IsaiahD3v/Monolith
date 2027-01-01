import AppKit
import MonolithKit

/// Drags files onto the code, as the tree and Finder do.
extension SnapshotRun {
    /// `one` is the only file on show.
    func drops(_ one: String, _ two: String) async {
        func shown() -> [String] { editor.slots.map { $0.path ?? "" } }
        let third = Paths.folder(one) + "/dropped.txt"
        try? "dropped here\n".write(toFile: third, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(atPath: third) }

        let drag = FakeDrag(one, from: controller.tree.outline, to: main)
        check("a file over the code marks the right half", move(drag, to: 0.8) && (editor.dropMark?.frame.minX ?? 0) > editor.view.bounds.midX)
        await pause(0.1)
        await picture("drop")
        _ = move(drag, to: 0.2)
        check("and then the left half", (editor.dropMark?.frame.maxX ?? 9999) < editor.view.bounds.midX)
        drop(drag)
        check("the file on show isn't opened twice", shown() == [one] && editor.dropMark == nil, "\(shown())")

        let second = FakeDrag(two, from: controller.tree.outline, to: main)
        _ = move(second, to: 0.2)
        drop(second)
        await wait("a file dropped on the left stands there", found: { "\(shown())" }) { shown() == [two, one] && editor.currentPath == two }
        check("and neither can be pinched", editor.slots.allSatisfy { $0.pane?.scrollView.allowsMagnification == false })

        let other = FakeDrag(third, from: nil, to: main)
        _ = move(other, to: 0.8)
        drop(other)
        await wait("with two open it replaces the one under it", found: { "\(shown())" }) { shown() == [two, third] && editor.currentPath == third }
        await pause(0.2)
        check("and can't be pinched either", editor.pane?.scrollView.allowsMagnification == false)
        editor.closeCurrent()
        await wait("closing it leaves the other", found: { "\(shown())" }) { shown() == [two] }

        let folder = FakeDrag(Paths.folder(one), from: controller.tree.outline, to: main)
        check("a folder of the tree can't be dropped on the code", !move(folder, to: 0.5) && editor.dropMark == nil)
        editor.open(path: one)
        await wait("the first file is back", found: { "\(shown())" }) { shown() == [one] }
    }

    /// Moves it to a place in the code, 0 at the left and 1 at the right. Says whether it can be dropped there.
    private func move(_ drag: FakeDrag, to part: CGFloat) -> Bool {
        let area = editor.view.bounds
        drag.draggingLocation = editor.view.convert(NSPoint(x: area.width * part, y: area.midY), to: nil)
        return target(drag).draggingUpdated?(drag) == .copy
    }

    private func drop(_ drag: FakeDrag) {
        check("the drop is taken", target(drag).performDragOperation?(drag) == true)
    }

    /// The code under the pointer, or the window.
    private func target(_ drag: FakeDrag) -> any NSDraggingDestination {
        let under = main.contentView?.superview?.hitTest(drag.draggingLocation)
        return under as? CodeTextView ?? controller
    }
}

/// What AppKit tells about a drag.
private final class FakeDrag: NSObject, NSDraggingInfo {
    private static var count = 9000
    var draggingLocation = NSPoint.zero
    let draggingSource: Any?
    let draggingPasteboard = NSPasteboard.withUniqueName()
    let draggingSequenceNumber: Int
    private weak var window: NSWindow?

    init(_ path: String, from source: Any?, to window: NSWindow) {
        Self.count += 1
        (draggingSequenceNumber, draggingSource, self.window) = (Self.count, source, window)
        super.init()
        draggingPasteboard.clearContents()
        draggingPasteboard.writeObjects([NSURL(fileURLWithPath: path)])
    }

    var draggingDestinationWindow: NSWindow? { window }
    var draggingSourceOperationMask: NSDragOperation { [.move, .copy] }
    var draggedImageLocation: NSPoint { draggingLocation }
    var draggedImage: NSImage? { nil }
    var draggingFormation = NSDraggingFormation.default
    var animatesToDestination = false
    var numberOfValidItemsForDrop = 1
    var springLoadingHighlight: NSSpringLoadingHighlight { .none }
    func slideDraggedImage(to screenPoint: NSPoint) {}
    func resetSpringLoading() {}
    func enumerateDraggingItems(options: NSDraggingItemEnumerationOptions, for view: NSView?, classes: [AnyClass],
                                searchOptions: [NSPasteboard.ReadingOptionKey: Any],
                                using block: @escaping (NSDraggingItem, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {}
}
