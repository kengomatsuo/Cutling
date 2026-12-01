//
//  PickerPanel.swift
//  Cutling: cursor-anchored floating panel summoned by the global hotkey.
//
//  Distinct from the MenuBarExtra popover: this is a true HUD-style panel that
//  appears wherever the cursor is, so the user doesn't have to fly to the
//  menu bar. Uses NSPanel with .nonactivatingPanel + .floating level so it can
//  appear over any app without stealing global focus.
//

#if os(macOS)
import AppKit
import SwiftUI
import TipKit

extension Notification.Name {
    /// Posted by MacPickerView after the user copies an item. The picker panel
    /// listens for this to dismiss itself (and, in Phase 5, to trigger paste).
    static let cutlingDidPickFromPicker = Notification.Name("com.matsuokengo.Cutling.didPickFromPicker")
}

final class CutlingPickerPanel: NSPanel {
    init() {
        // Borderless: no titlebar reserves space, and there is no chrome to
        // hide. The previous `.titled + .fullSizeContentView` combination
        // still reserved a 28pt invisible band at the top.
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: MacPickerStyle.Panel.w, height: MacPickerStyle.Panel.h),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        isMovableByWindowBackground = true
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = false
        isReleasedWhenClosed = false
        // The picker fades in itself (`CutlingPickerController.show`); the system's window animation would run beside it.
        animationBehavior = .none
        hasShadow = true
        backgroundColor = .clear
        isOpaque = false
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        // ⎋ dismisses the panel.
        orderOut(nil)
        NotificationCenter.default.post(name: .cutlingPickerWillHide, object: nil)
    }
}

extension Notification.Name {
    /// Internal signal that the panel hid itself (cancelOperation / outside click).
    static let cutlingPickerWillHide = Notification.Name("com.matsuokengo.Cutling.pickerWillHide")
}

@MainActor
final class CutlingPickerController {
    static let shared = CutlingPickerController()

    private var panel: CutlingPickerPanel?
    let model = MacPickerModel(surface: .pickerPanel)
    private var clickMonitor: Any?
    private(set) var previousFrontmostBundleID: String?

    private init() {
        NotificationCenter.default.addObserver(
            forName: .cutlingHotkeyPressed,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.toggle()
            }
        }
        NotificationCenter.default.addObserver(
            forName: .cutlingDidPickFromPicker,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let cursorBack = note.userInfo?["cursorBack"] as? Int ?? 0
            Task { @MainActor [weak self] in self?.handleDidPick(cursorBack: cursorBack) }
        }
        NotificationCenter.default.addObserver(
            forName: .cutlingPickerWillHide,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.removeClickOutsideMonitor()
                self?.model.closed()
            }
        }
    }

    /// When the user picks an item: if the panel was the source AND the user
    /// has opted in to "Paste directly" AND Accessibility is granted AND
    /// we know the previous frontmost app, restore that app and post ⌘V into
    /// it. Otherwise: copy-only. The feature is opt-in via Settings → Paste,
    /// so Accessibility is never used unless the user explicitly asked for it.
    private func handleDidPick(cursorBack: Int = 0) {
        let cameFromPanel = panel?.isVisible == true
        hide()
        guard cameFromPanel else { return }
        guard UserDefaults.standard.bool(forKey: "pasteDirectly") else {
            return
        }
        guard PasteService.shared.isTrusted else {
            print("⚠️ Cutling: direct-paste skipped, Accessibility access not granted. Open Settings → Paste.")
            return
        }
        guard let bid = previousFrontmostBundleID,
              bid != Bundle.main.bundleIdentifier,
              let app = NSRunningApplication.runningApplications(withBundleIdentifier: bid).first
        else {
            print("⚠️ Cutling: direct-paste skipped, could not resolve previous frontmost app (was \(previousFrontmostBundleID ?? "nil")).")
            return
        }
        // Resign key + hide the panel, then reactivate the previous app.
        // The 150ms delay gives the system time to actually transfer
        // frontmost status before the synthetic ⌘V arrives.
        app.activate(options: [.activateAllWindows])
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            PasteService.shared.performPaste(cursorBack: cursorBack)
        }
    }

    func toggle() {
        if let panel, panel.isVisible, !warming {
            hide()
        } else {
            show()
        }
    }

    private var warming = false

    /// Draws the picker once, invisible, a moment after launch: SwiftUI's first render of the glass and the list stalls the
    /// main thread for several frames, which is where the first ⌘⇧V showed a grey window and then the panel all at once.
    func prewarm() {
        #if DEBUG
        if CutlingStore.isMacSnapshotMode || PromoTakeDirector.isDirected { return }
        #endif
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1))
            guard panel == nil else { return }
            let panel = makePanel()
            self.panel = panel
            warming = true
            panel.alphaValue = 0
            panel.ignoresMouseEvents = true
            positionNearCursor(panel)
            panel.orderFrontRegardless()
            try? await Task.sleep(for: .seconds(0.5))
            guard warming else { return }
            warming = false
            panel.orderOut(nil)
            panel.ignoresMouseEvents = false
            model.closed()
        }
    }

    func show() {
        warming = false
        panel?.ignoresMouseEvents = false
        #if DEBUG
        if PromoTakeDirector.isDirected {
            showForPromoTake()
            return
        }
        #endif
        // If the menu-bar popover is open, dismiss it first so the user
        // never sees two pickers at the same time. SwiftUI MenuBarExtra
        // exposes no dismiss API; AppActivationManager does it via the
        // NSWindow captured in MacPickerView.
        AppActivationManager.shared.dismissMenuBarPopover()
        previousFrontmostBundleID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        model.noteFront(NSWorkspace.shared.frontmostApplication)
        let panel = panel ?? makePanel()
        self.panel = panel
        model.opened()
        // A fill-in kept across macOS's prompt, System Settings or a relaunch comes back for the app it was for.
        if let restored = model.restoreSavedFill() { previousFrontmostBundleID = restored }
        positionNearCursor(panel)
        // The panel is non-activating: it takes the keys without making Cutling the front app, so the window under it
        // keeps its colour as Spotlight's does. It is drawn once before it is shown, so it never appears empty or outlined.
        panel.contentView?.layoutSubtreeIfNeeded()
        panel.contentView?.displayIfNeeded()
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        panel.invalidateShadow()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.fadeIn
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
        }
        installClickOutsideMonitor()
    }

    /// Seconds the picker takes to fade in (the mock's open motion is 220 ms of spring; a fade this short never reads as a delay).
    private static let fadeIn: TimeInterval = 0.12

    #if DEBUG
    var isPanelVisible: Bool { panel?.isVisible == true }

    /// A promo take: behind every other window, no activation, no keystrokes, so the
    /// window can be filmed on its own while the owner's screen and focus stay untouched.
    func showForPromoTake() {
        let panel = panel ?? makePanel()
        self.panel = panel
        panel.level = .normal
        panel.center()
        panel.orderBack(nil)
    }

    /// Shows the panel without activating the app or taking keystrokes.
    func showForSnapshot() {
        let panel = panel ?? makePanel()
        self.panel = panel
        panel.center()
        panel.setFrameOrigin(NSPoint(x: panel.frame.origin.x + SnapshotBackdrop.shiftX, y: panel.frame.origin.y))
        if let at = UserDefaults.standard.string(forKey: "SNAPSHOT_PANEL_AT")?.split(separator: ",").compactMap({ Double($0) }), at.count == 2,
           let screen = NSScreen.screens.first {
            panel.setFrameOrigin(NSPoint(x: at[0], y: screen.frame.maxY - at[1] - panel.frame.height))
        }
        panel.orderFrontRegardless()
        panel.invalidateShadow()
    }
    #endif

    func hide() {
        guard let panel, panel.isVisible else { return }
        panel.orderOut(nil)
        removeClickOutsideMonitor()
        model.closed()
    }

    private func makePanel() -> CutlingPickerPanel {
        let panel = CutlingPickerPanel()
        // The surface is the system's glass (AppKit), rounded at 24; the picker draws no background of its own.
        let host = NSHostingView(
            rootView: MacPickerView(model: model)
                .environmentObject(CutlingStore.shared)
                .environment(\.macWindowSurface, .pickerPanel)
        )
        host.sizingOptions = []
        let size = NSSize(width: MacPickerStyle.Panel.w, height: MacPickerStyle.Panel.h)
        host.frame = NSRect(origin: .zero, size: size)
        panel.contentView = PickerPanelSurface.wrap(host)
        panel.setContentSize(size)
        return panel
    }

    private func positionNearCursor(_ panel: NSPanel) {
        #if DEBUG
        // A screenshot run puts the panel at the centre, where its backdrop picture is.
        if CutlingStore.isMacSnapshotMode {
            // `-SNAPSHOT_PANEL_AT x,y` puts the panel's top-left corner there (screen points, from the top-left).
            if let at = UserDefaults.standard.string(forKey: "SNAPSHOT_PANEL_AT")?.split(separator: ",").compactMap({ Double($0) }), at.count == 2,
               let screen = NSScreen.screens.first {
                panel.setFrameOrigin(NSPoint(x: at[0], y: screen.frame.maxY - at[1] - panel.frame.height))
            } else {
                panel.center()
            }
            return
        }
        #endif
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { $0.frame.contains(mouse) }) ?? NSScreen.main
        guard let visible = screen?.visibleFrame else {
            panel.center()
            return
        }
        let size = panel.frame.size
        var origin = NSPoint(x: mouse.x + 12, y: mouse.y - size.height - 12)
        // Clamp inside the active screen.
        origin.x = max(visible.minX + 4, min(origin.x, visible.maxX - size.width - 4))
        origin.y = max(visible.minY + 4, min(origin.y, visible.maxY - size.height - 4))
        panel.setFrameOrigin(origin)
    }

    private func installClickOutsideMonitor() {
        guard clickMonitor == nil else { return }
        clickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            Task { @MainActor [weak self] in self?.hide() }
        }
    }

    private func removeClickOutsideMonitor() {
        if let m = clickMonitor {
            NSEvent.removeMonitor(m)
            clickMonitor = nil
        }
    }
}
#endif
