//
//  MenuBarPopover.swift
//  Cutling: the menu bar icon and the picker popover under it.
//
//  An NSStatusItem with an NSPopover, in place of SwiftUI's window-style MenuBarExtra: on macOS 27 the MenuBarExtra's
//  button has no action, so neither a press from the accessibility API nor (on the Mac this was built on) any click
//  opened its window, and SwiftUI gives no call to open it. A status item whose button has a target and action opens the
//  same popover from a click, from the accessibility press, and from code (`show()`), on macOS 15 and on 27.
//

#if os(macOS)
import AppKit
import SwiftUI

@MainActor
final class MenuBarPopoverController: NSObject, NSPopoverDelegate {
    static let shared = MenuBarPopoverController()

    /// The popover's own picker state, apart from the shortcut panel's.
    let model = MacPickerModel(surface: .popover)
    private let popover = NSPopover()
    private var item: NSStatusItem?
    private var started = false

    var isShown: Bool { popover.isShown }

    /// Called once from `applicationDidFinishLaunching`. The icon follows Settings → General's "Show Cutling's icon" (`showMenuBarIcon`).
    func start() {
        guard !started else { return }
        started = true
        popover.behavior = .transient
        popover.delegate = self
        let host = NSHostingController(
            rootView: MacPickerView(model: model)
                .environmentObject(CutlingStore.shared)
                .environment(\.macWindowSurface, .popover)
        )
        host.sizingOptions = []
        popover.contentViewController = host
        popover.contentSize = NSSize(width: MacPickerStyle.Panel.w, height: MacPickerStyle.Panel.h)
        syncIcon()
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.syncIcon() }
        }
    }

    /// The status item's frame on screen, nil while the icon is hidden.
    var statusItemFrame: NSRect? { item?.button?.window?.frame }

    private func syncIcon() {
        let wanted = UserDefaults.standard.bool(forKey: "showMenuBarIcon")
        if wanted, item == nil {
            let made = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            // Cutling's own symbol, drawn at the size and weight the bar gives its neighbours (14 pt Medium, as its own Control Centre glyph) and layered
            // the way they are (AppKit's NSImage.h:585: hierarchical, tinted by the bar).
            let glyph = NSImage(named: "cutling.fill")?.withSymbolConfiguration(
                NSImage.SymbolConfiguration(pointSize: 14, weight: .medium).applying(.preferringHierarchical()))
            glyph?.accessibilityDescription = "Cutling"
            made.button?.image = glyph
            #if DEBUG
            if CutlingStore.isMacSnapshotMode, let dir = UserDefaults.standard.string(forKey: "SNAPSHOT_SYMBOL_DUMP") {
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.5))
                    dumpSymbol(glyph, button: made.button, to: dir)
                }
            }
            #endif
            made.button?.toolTip = "Cutling"
            made.button?.target = self
            made.button?.action = #selector(toggle)
            item = made
        } else if !wanted, let item {
            close()
            NSStatusBar.system.removeStatusItem(item)
            self.item = nil
        }
    }

    @objc private func toggle() {
        if popover.isShown { close() } else { show() }
    }

    /// Opens the popover under the icon. False when the icon is hidden, so the caller can open the shortcut's panel instead.
    @discardableResult
    func show() -> Bool {
        guard let button = item?.button, button.window != nil else { return false }
        // Every open reloads the store, so changes from the keyboard and share extensions show at once, and finding the
        // icon proves the first-launch hint is no longer needed.
        CutlingStore.shared.load()
        MenuBarHintController.shared.dismissPermanently()
        // The popover follows the menu bar's appearance; a screenshot run that sets the app's own appearance gets that one.
        #if DEBUG
        popover.appearance = NSApp.appearance
        #endif
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
        return true
    }

    func close() {
        if popover.isShown { popover.close() }
    }

    func popoverDidClose(_ notification: Notification) {
        model.closed()
    }
}

#if DEBUG
/// `-SNAPSHOT_SYMBOL_DUMP <dir>`: the status item's symbol as AppKit draws it, at 3x, in both appearances: the alpha layers
/// (white on clear, for measuring the levels), the glyph tinted on a bar-coloured ground, and the real status button drawn
/// offscreen by AppKit in each appearance.
@MainActor
private func dumpSymbol(_ image: NSImage?, button: NSStatusBarButton?, to dir: String) {
    guard let image else { return }
    // The app is sandboxed: the files go to its own temporary folder, whose path is logged.
    let dir = NSTemporaryDirectory() + (dir as NSString).lastPathComponent
    try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    NSLog("SYMBOLDUMP %@", dir)
    let scale = 3
    func rep(_ size: NSSize) -> NSBitmapImageRep {
        let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(ceil(size.width)) * scale, pixelsHigh: Int(ceil(size.height)) * scale,
                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        r.size = NSSize(width: ceil(size.width), height: ceil(size.height))
        return r
    }
    // The sandbox hides its folders from the shell, so each picture is also logged as base64 (`SYMBOLPNG <name> <data>`).
    func write(_ r: NSBitmapImageRep, _ name: String) {
        guard let data = r.representation(using: .png, properties: [:]) else { return }
        try? data.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
        print("SYMBOLPNG \(name) \(data.base64EncodedString())")
        fflush(stdout)
    }
    // The alpha layers: the image drawn, then every pixel made white with its alpha kept.
    let alpha = rep(image.size)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: alpha)
    image.draw(in: NSRect(origin: .zero, size: alpha.size))
    NSColor.white.set(); NSRect(origin: .zero, size: alpha.size).fill(using: .sourceIn)
    NSGraphicsContext.restoreGraphicsState()
    write(alpha, "alpha-3x")
    for (name, appearance, bar) in [("light", NSAppearance.Name.aqua, NSColor(white: 0.93, alpha: 1)), ("dark", .darkAqua, NSColor(white: 0.16, alpha: 1))] {
        guard let look = NSAppearance(named: appearance) else { continue }
        // The glyph tinted as the bar tints a template image, on a bar-coloured ground.
        let tinted = rep(NSSize(width: image.size.width + 8, height: 24))
        look.performAsCurrentDrawingAppearance {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: tinted)
            bar.setFill(); NSRect(origin: .zero, size: tinted.size).fill()
            let box = NSRect(x: 4, y: (24 - image.size.height) / 2, width: image.size.width, height: image.size.height)
            let layer = rep(image.size)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: layer)
            image.draw(in: NSRect(origin: .zero, size: layer.size))
            NSColor.labelColor.withAlphaComponent(0.9).set(); NSRect(origin: .zero, size: layer.size).fill(using: .sourceIn)
            NSGraphicsContext.restoreGraphicsState()
            NSImage(size: layer.size).addRepresentation(layer)
            let tint = NSImage(size: layer.size); tint.addRepresentation(layer)
            tint.draw(in: box)
            NSGraphicsContext.restoreGraphicsState()
        }
        write(tinted, "glyph-\(name)-3x")
        // The real status button, drawn offscreen by AppKit under this appearance.
        if let button {
            let previous = button.appearance
            button.appearance = look
            if let r = button.bitmapImageRepForCachingDisplay(in: button.bounds) {
                r.size = button.bounds.size
                button.cacheDisplay(in: button.bounds, to: r)
                write(r, "button-\(name)")
            }
            button.appearance = previous
        }
    }
}
#endif
#endif
