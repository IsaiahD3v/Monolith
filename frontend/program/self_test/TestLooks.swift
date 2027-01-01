import AppKit
import MonolithKit

/// The page, zoom, fonts, colours, light and dark.
extension SnapshotRun {
    /// The page in the middle, larger and smaller, and the two switches for it.
    func page() async {
        controller.perform(.toggleTree)
        controller.perform(.toggleAgent)
        await pause(0.6)
        guard let pane = editor.pane, let scroll = pane.textView.enclosingScrollView, let container = pane.textView.textContainer else {
            return check("there is a page", false)
        }
        func place() -> NSRect { pane.convert(pane.textView.bounds.insetBy(dx: Sheet.gap, dy: 0), from: pane.textView) }
        func isInTheMiddle() -> Bool { abs(place().midX - scroll.contentView.frame.midX) < 1 } // a scroller of the old kind takes room
        let lines = container.size.width, normal = place()
        check("the page is in the middle", isInTheMiddle() && normal.width < pane.bounds.width - 40, "\(normal) in \(pane.bounds)")
        check("the numbers are on it", abs(pane.numbers.frame.minX - normal.minX) < 1, "\(pane.numbers.frame)")
        await picture("page")

        let middle = pane.convert(NSPoint(x: pane.bounds.midX, y: pane.bounds.midY), to: nil)
        pane.startPinch(at: middle)
        let real = ink(of: pane), pinched = ink(of: pane.pinch?.picture.surface)
        check("the picture of a pinch has the colours of the code", real.count == 3 && zip(real, pinched).allSatisfy { abs($0 - $1) < 5 } && pinched.count == 3, "\(real), \(pinched)")
        pane.changePinch(by: -0.3)
        check("while pinching a picture is shown", pane.pinch?.scale == 0.7 && scroll.contentView.alphaValue == 0 && scroll.magnification == 1)
        await picture("pinching")
        pane.endPinch()
        check("smaller, it stays in the middle", isInTheMiddle() && abs(place().width - normal.width * 0.7) < 2, "\(place())")
        pane.startPinch(at: middle)
        for _ in 0..<7 { pane.changePinch(by: 0.104) } // 0.7 to 1.4
        let end = Double(pane.pinch?.scale ?? 0)
        pane.endPinch()
        await pause(0.2)
        check("the code is back", scroll.contentView.alphaValue == 1 && pane.numbers.alphaValue == 1 && pane.pinch == nil)
        check("pinching makes the page larger", abs(place().width - normal.width * end) < 2 && model.settings.zoom == end && end > 1.3, "\(place()), \(model.settings.zoom)")
        check("and leaves the lines as they were", container.size.width == lines, "\(scroll.contentView.bounds)")
        await picture("page-larger")
        controller.perform(.normalText)
        await pause(0.2)
        check("and back to the real size", abs(place().width - normal.width) < 1 && isInTheMiddle(), "\(place())")

        func letters() -> CGFloat { container.size.width / ("0" as NSString).size(withAttributes: [.font: Theme.codeFont(model.settings)]).width }
        check("the button of the looks has its picture", NSImage(systemSymbolName: "accessibility", accessibilityDescription: nil) != nil)
        let atNormal = letters()
        model.settings.textSize = 26
        await pause(0.3)
        check("the page grows with the text", place().width > normal.width * 1.8 && letters() > atNormal - 2, "\(place()), \(letters()) and \(atNormal) letters")
        check("and shows from its left edge", abs(scroll.contentView.bounds.minX) < 1, "\(scroll.contentView.bounds)")
        await picture("page-large-text")
        scroll.contentView.scroll(to: NSPoint(x: 200, y: 0))
        pane.textView.scrollRangeToVisible(NSRange(location: 0, length: 0))
        check("the start of a line brings the numbers back", abs(scroll.contentView.bounds.minX) < 1, "\(scroll.contentView.bounds)")
        controller.perform(.normalText)
        await pause(0.3)
        check("with the normal text it is as it was", abs(place().width - normal.width) < 1 && isInTheMiddle(), "\(place())")

        let height = pane.textView.layoutManager?.usedRect(for: container).height ?? 0
        main.setContentSize(NSSize(width: 760, height: 780))
        await pause(0.3)
        let wrapped = pane.textView.layoutManager?.usedRect(for: container).height ?? 0
        check("in a narrow window long lines go on in the next row", wrapped > height && !scroll.contentView.bounds.isEmpty, "\(wrapped), \(height)")
        await picture("page-wrapped")
        model.settings.looks.wrapsLines = false
        await pause(0.2)
        let single = pane.textView.layoutManager?.usedRect(for: container).height ?? 0
        check("without wrapping they run on", single < wrapped && place().width > pane.bounds.width, "\(single), \(place())")
        model.settings.looks.wrapsLines = true
        main.setContentSize(NSSize(width: 1200, height: 780))
        model.settings.looks.hasPage = false
        await pause(0.3)
        check("without a page the code fills the window", pane.textView.sheet == nil && pane.numbers.frame.minX == 0
              && abs(pane.textView.frame.width - scroll.contentView.bounds.width) < 1.5, "\(pane.textView.frame) in \(scroll.contentView.bounds)")
        await picture("edge-to-edge")
        model.settings.looks.hasPage = true
        controller.perform(.toggleTree)
        controller.perform(.toggleAgent)
        await pause(0.6)
    }

    func looks() async {
        controller.perform(.settings)
        await pause(0.3)
        if let settings = NSApplication.shared.windows.first(where: { $0.title == "Settings" && $0.isVisible }) {
            await picture("settings", of: settings)
            settings.close()
        } else {
            check("the settings open", false)
        }
        controller.perform(.formatting)
        await pause(0.3)
        if let window = NSApplication.shared.windows.first(where: { $0.title == "Formatting" && $0.isVisible }) {
            await picture("formatting", of: window)
            window.close()
        } else {
            check("the window for formatting opens", false)
        }
        controller.perform(.shortcuts)
        let edit = NSApplication.shared.mainMenu?.item(withTitle: "Edit")?.submenu
        check("commands that belong together have a menu of their own", edit?.item(withTitle: "Find")?.submenu?.items.count == 5 && edit?.item(withTitle: "Lines") != nil,
              edit?.items.map(\.title).joined(separator: "; ") ?? "")
        if let view = NSApplication.shared.mainMenu?.item(withTitle: "View")?.submenu {
            func item(_ command: Command) -> NSMenuItem? { view.items.first { $0.representedObject as? Command == command } }
            func choose(_ command: Command) { if let item = item(command) { controller.menuCommand(item) } }
            let wasOpen = split.isVisible(.tree)
            choose(.toggleTree)
            choose(.toggleTree)
            view.update()
            check("what shows the tree doesn't hide it", split.isVisible(.tree) && item(.toggleTree)?.isHidden == true && item(.hideTree)?.isHidden == false)
            choose(.hideTree)
            choose(.hideTree)
            view.update()
            check("the same with Shift hides it", !split.isVisible(.tree) && item(.toggleTree)?.isHidden == false && item(.hideTree)?.isHidden == true)
            if wasOpen { choose(.toggleTree) }
            await pause(0.6)
        } else {
            check("there is a View menu", false)
        }
        check("Help has a menu of its own", NSApplication.shared.helpMenu?.items.contains { $0.title == Command.shortcuts.title } == true)
        if let window = controller.shortcutsWindow.window {
            await pause(0.4)
            await picture("shortcuts", of: window)
            window.performClose(nil)
            check("the list of shortcuts is gone once it is closed", controller.shortcutsWindow.window == nil)
        } else {
            check("the list of shortcuts opens", false)
        }

        await openFile("app/orders.py")
        controller.perform(.toggleTerminal)
        await page()
        controller.perform(.toggleLooks)
        await wait("its button opens the looks") { split.isVisible(.looks) && !controller.looks.view.isHidden && agent.view.isHidden }
        await picture("looks")
        model.settings.looks.lightMode = false
        await picture("dark")
        model.settings.looks.advanced = true
        model.settings.looks.setColor(0x10202B, .page, dark: true)
        model.settings.looks.setColor(0x7FE0C0, .keyword, dark: true)
        await picture("looks-advanced")
        var blue = -1 // the colour depends on light and dark, so it is asked for as the window has it
        main.effectiveAppearance.performAsCurrentDrawingAppearance {
            blue = editor.pane?.textView.backgroundColor.usingColorSpace(.sRGB).map { Int(($0.blueComponent * 255).rounded()) } ?? -2
        }
        check("a colour of one's own is used", blue == 0x2B, "\(blue)")
        model.settings.looks.resetChoices()
        model.settings.looks.advanced = false
        model.settings.looks.lightMode = true
        model.settings.looks.dyslexicFont = true
        model.settings.looks.reducedTransparency = true
        check("the dyslexic font is there", editor.pane?.textView.font?.fontName == "OpenDyslexicMono-Regular", editor.pane?.textView.font?.fontName ?? "none")
        await pause(0.2)
        check("without transparency the page is solid", all(NSVisualEffectView.self, in: editor.view).isEmpty)
        await picture("dyslexic")
        controller.perform(.quickOpen)
        await search("inv", "quick open still finds files")
        await picture("solid-quick-open")
        editor.picker?.dismiss()
        model.settings.looks.dyslexicFont = false
        model.settings.looks.reducedTransparency = false
        controller.perform(.toggleLooks)
        await wait("its button gives the agent its place back") { split.isVisible(.agent) && controller.looks.view.isHidden && !agent.view.isHidden }

        controller.perform(.hideClaude)
        await pause(0.5)
        check("Claude Code can be hidden", !split.isVisible(.agent) && agent.view.isHiddenOrHasHiddenAncestor)
        let hidden = NSApplication.shared.mainMenu?.items.compactMap(\.submenu).flatMap(\.items).filter { $0.title.contains("Coding Agent") } ?? []
        check("and is in no menu then", !hidden.isEmpty && hidden.allSatisfy(\.isHidden), hidden.map(\.title).joined(separator: "; "))
        model.settings.looks.coloredIcons = false
        await picture("without-claude-and-colors")
        model.settings.looks.coloredIcons = true
        controller.perform(.hideClaude)
        await pause(0.5)
        check("and comes back", split.isVisible(.agent) && hidden.contains { !$0.isHidden })

        main.setContentSize(main.contentMinSize)
        await picture("narrow")
        check("the path is still there then", main.toolbar?.visibleItems?.contains { $0.view is PathControl } == true)
        let size = main.contentLayoutRect.size
        say("info  narrowest: window \(main.frame.size), content \(size), code \(editor.view.frame.size)")
        check("the window can be as small as it says", main.frame.width <= main.contentMinSize.width + 1, "\(main.frame.width)")
    }
}

/// The middle of all colours in the code as it is, from 0 to 255: red, green and blue.
@MainActor
private func ink(of pane: CodePane) -> [Double] {
    let part = pane.pinch?.picture.part ?? pane.textView.visibleRect
    guard let rep = pane.textView.bitmapImageRepForCachingDisplay(in: part) else { return [] }
    pane.textView.cacheDisplay(in: part, to: rep)
    // Not `colorAt`: it takes the numbers of a Display P3 picture for those of another colour space.
    let layout = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
    guard let image = rep.cgImage, let colors = CGColorSpace(name: CGColorSpace.displayP3),
          let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: colors, bitmapInfo: layout)
    else { return [] }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return context.data.map { ink($0, image.width, image.height, context.bytesPerRow) } ?? []
}

/// The same in the picture of a pinch.
private func ink(of surface: IOSurface?) -> [Double] {
    guard let surface else { return [] }
    surface.lock(options: .readOnly, seed: nil)
    defer { surface.unlock(options: .readOnly, seed: nil) }
    return ink(surface.baseAddress, surface.width, surface.height, surface.bytesPerRow)
}

/// Blue, green, red and alpha, one byte each.
private func ink(_ data: UnsafeMutableRawPointer, _ width: Int, _ height: Int, _ bytesPerRow: Int) -> [Double] {
    let bytes = data.assumingMemoryBound(to: UInt8.self)
    var sum = [0.0, 0.0, 0.0], count = 0.0
    for y in stride(from: 0, to: height, by: 3) {
        for x in stride(from: 0, to: width, by: 3) {
            let pixel = bytes + y * bytesPerRow + x * 4, alpha = Double(pixel[3]) / 255
            guard alpha > 0.6 else { continue }
            for part in 0..<3 { sum[part] += Double(pixel[2 - part]) / alpha }
            count += 1
        }
    }
    return count > 50 ? sum.map { ($0 / count).rounded() } : []
}
