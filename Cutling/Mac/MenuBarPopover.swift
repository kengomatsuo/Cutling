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
            // Cutling's own symbol, drawn at the size and weight the bar gives its neighbours (13 pt Medium) and layered
            // the way they are (AppKit's NSImage.h:585: hierarchical, tinted by the bar).
            let glyph = NSImage(named: "cutling")?.withSymbolConfiguration(
                NSImage.SymbolConfiguration(pointSize: 13, weight: .medium).applying(.preferringHierarchical()))
            glyph?.accessibilityDescription = "Cutling"
            made.button?.image = glyph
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
#endif
