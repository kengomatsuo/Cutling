//
//  MacApp.swift
//  Cutling: macOS entry point
//
//  The Mac build of Cutling is a menu-bar-resident utility. The iOS app's
//  CutlingApp scene tree is gated out via `#if !os(macOS)`; on macOS only
//  this scene tree is compiled.
//

#if os(macOS)
import SwiftUI
import TipKit

/// Routes the edit window to the right detail view based on cutling kind.
/// Both TextDetailView and ImageDetailView are cross-platform; we just
/// pick which one to embed at runtime.
/// An edit window whose cutling is gone: an empty state with one more line and Close.
struct MacCutlingNotFound: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ContentUnavailableView {
            Label("Cutling not found", systemImage: "questionmark.square.dashed")
        } description: {
            Text("It may have been deleted on another device.")
        } actions: {
            Button("Close") { dismiss() }.macButton()
        }
        .frame(width: 360, height: 240)
    }
}

struct DetailWindowView: View {
    let cutling: Cutling

    var body: some View {
        switch cutling.kind {
        case .text:
            TextDetailView(item: cutling)
        case .image:
            ImageDetailView(item: cutling)
        }
    }
}

/// Wraps a singleton `Window`'s content and forces SwiftUI to rebuild it
/// every time the window closes. Without this, the underlying view's
/// `@State` persists across close→reopen (because `Window` keeps the
/// same scene alive), so opening "New Text Cutling" a second time would
/// show last session's name/value still typed in. By bumping `.id()` on
/// `NSWindow.willClose`, the next open instantiates a fresh view with
/// fresh state.
struct ResetOnWindowCloseHost<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var sessionID = UUID()

    var body: some View {
        content()
            .id(sessionID)
            .background(WindowCloseObserver { sessionID = UUID() })
    }
}

private struct WindowCloseObserver: NSViewRepresentable {
    let onClose: () -> Void

    func makeNSView(context: Context) -> NSView {
        let view = CloseTrackingView()
        view.onClose = onClose
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        (nsView as? CloseTrackingView)?.onClose = onClose
    }
}

private final class CloseTrackingView: NSView {
    var onClose: (() -> Void)?
    private var observer: NSObjectProtocol?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        guard let window = unsafe window else { return }
        observer = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            self?.onClose?()
        }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }
}

/// Runs the launch-time bootstrap. Previously this lived in
/// MacPickerView.onAppear, which only fires when the menu-bar popover
/// opens. With the menu-bar icon now hide-able, the popover may never
/// open in a given session, so we run the bootstrap from
/// `applicationDidFinishLaunching` instead. App struct init() can't
/// touch mutating SwiftUI state from an escaping closure, hence the
/// NSApplicationDelegate.
/// Only one copy of Cutling runs at a time, whichever build it is (App Store, direct download, a development build):
/// two copies mean two menu bar icons, two hotkey owners and two writers of one store.
/// A release build that finds a copy already running hands over to it and quits; a debug build, which is always the
/// newer code, asks the copies already running to quit and takes over.
enum SingleInstance {
    /// Posted by a debug build as it starts; every older copy quits itself. A sandboxed app cannot quit another app
    /// (`NSRunningApplication.terminate()` returns false), but a distributed notification reaches it.
    private static let takeOver = Notification.Name("com.matsuokengo.Cutling.takeOver")

    @MainActor
    static func yieldsToRunningCopy() -> Bool {
        let me = String(ProcessInfo.processInfo.processIdentifier)
        // Any copy that starts after this one asks it to step aside.
        DistributedNotificationCenter.default().addObserver(forName: takeOver, object: nil, queue: .main) { note in
            guard let sender = note.object as? String, sender != me else { return }
            MainActor.assumeIsolated { NSApp.terminate(nil) }
        }
        guard let id = Bundle.main.bundleIdentifier else { return false }
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: id)
            .filter { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }
        guard !others.isEmpty else { return false }
        #if DEBUG
        DistributedNotificationCenter.default().postNotificationName(takeOver, object: me, deliverImmediately: true)
        return false
        #else
        others.first?.activate()
        NSApp.terminate(nil)
        return true
        #endif
    }
}

final class CutlingAppDelegate: NSObject, NSApplicationDelegate {
    @MainActor
    func applicationDidFinishLaunching(_ notification: Notification) {
        // One Cutling at a time, so the menu bar never holds two icons.
        if SingleInstance.yieldsToRunningCopy() { return }
        // The menu bar icon and its popover, in every run including screenshot runs.
        MenuBarPopoverController.shared.start()
        let store = CutlingStore.shared
        store.load()
        // Pictures stored before thumbnails were made at storing get theirs, in the background.
        store.makeMissingThumbnails()
        store.backfillPreviewsIfNeeded()
        CutlingSenseRunner.shared.start(store: store)
        PurchaseManager.shared.start()
        // Choose Icon's symbols, asked of this macOS once per version, made before anyone opens it; the picture icons no
        // cutling wears any more go.
        Task(priority: .utility) { await ShortcutsSymbolCatalog.prepare() }
        CutlingIcon.removeUnusedPictures(from: store)

        #if DEBUG
        // Screenshot runs: throwaway store, no sync, hotkey or clipboard capture
        if CutlingStore.isMacSnapshotMode {
            SnapshotActiveWindows.install()
            store.removeAllFolders()
            store.seedForSnapshots()
            store.seedHistoryForSnapshots()
            // Promo sync shot: the cutling just saved on iPhone, at the top.
            if ProcessInfo.processInfo.arguments.contains("-PROMO_SYNC") {
                store.cutlings.insert(Cutling(name: "Office door", value: "Code 4815, then push twice", icon: "key.fill", sortOrder: -1, color: "orange"), at: 0)
                store.save()
            }
            // Fill-in walks: the test cutlings in place of the snapshot set.
            if ProcessInfo.processInfo.arguments.contains("-FILLIN_TEST") {
                store.seedForFillInTests()
            }
            // `-SNAPSHOT_HIGH_CONTRAST` draws the app as Increase Contrast does (per app: the system setting is the owner's).
            let dark = UserDefaults.standard.bool(forKey: "SNAPSHOT_DARK")
            if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_HIGH_CONTRAST") {
                NSApp.appearance = NSAppearance(named: dark ? .accessibilityHighContrastDarkAqua : .accessibilityHighContrastAqua)
            } else if dark {
                NSApp.appearance = NSAppearance(named: .darkAqua)
            }
            // `-SNAPSHOT_BACKDROP <image>`: a picture behind the panel or popover, so the glass has something to show.
            SnapshotBackdrop.showIfAsked()
            // Unlock screenshots: `-UnlockMacCutlings <n>` keeps n of the seeded cutlings, `-UnlockMacWindow` opens the window,
            // `-UnlockMacBuy` buys in it (with `-UnlockDemoStore`); Settings opens with `-SNAPSHOT_SCREEN settings`.
            let args = ProcessInfo.processInfo.arguments
            if let at = args.firstIndex(of: "-UnlockMacCutlings"), args.indices.contains(at + 1), let n = Int(args[at + 1]) {
                store.cutlings = Array(store.cutlings.prefix(n))
            }
            // `-SNAPSHOT_PINNED <n>` pins the first n seeded cutlings, for shots of the Pinned group.
            if let at = args.firstIndex(of: "-SNAPSHOT_PINNED"), args.indices.contains(at + 1), let n = Int(args[at + 1]) {
                let order = store.cutlings.sorted { $0.sortOrder < $1.sortOrder }
                store.setPinned(true, for: Set(order.prefix(n).map(\.id)))
            }
            store.seedForPickerShots(args)
            // `-SNAPSHOT_STRESS`: the hostile content of StressSeedData.swift in place of the seeded set.
            if args.contains("-SNAPSHOT_STRESS") { store.seedForStress(max: args.contains("-STRESS_MAX")) }
            // `-SNAPSHOT_EMPTY`: nothing saved and no history, for the picker's empty states.
            if args.contains("-SNAPSHOT_EMPTY") {
                store.cutlings = []
                store.historyCutlings = []
            }
            if args.contains("-UnlockMacWindow") {
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1))
                    MacUnlockWindow.shared.show()
                    if args.contains("-UnlockMacBuy") {
                        try? await Task.sleep(for: .seconds(1))
                        await PurchaseManager.shared.purchase()
                    }
                }
            }
            if UserDefaults.standard.string(forKey: "SNAPSHOT_SCREEN") == "popover" {
                // The popover under the icon, opened from code; scripts/mac-picker-press.sh opens it the way a click does.
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.5))
                    MenuBarPopoverController.shared.show()
                }
            } else if UserDefaults.standard.string(forKey: "SNAPSHOT_SCREEN") == "paste" {
                // The shortcut's panel opened the way the hotkey opens it (the app in front is remembered, the app is activated),
                // for a walk of Paste Directly into TextEdit (scripts/mac-picker-paste.sh).
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.5))
                    CutlingPickerController.shared.show()
                }
            } else if UserDefaults.standard.string(forKey: "SNAPSHOT_SCREEN") == "hint" {
                // The first-launch hint under the icon, as it shows after the welcome's Get Started.
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.5))
                    MenuBarHintController.shared.showIfNeeded()
                }
            } else if UserDefaults.standard.string(forKey: "SNAPSHOT_SCREEN") == "statusitem" {
                // Nothing opens: the status item waits for a press from outside.
            } else if UserDefaults.standard.string(forKey: "SNAPSHOT_SCREEN") != nil {
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.5))
                    CutlingPickerController.shared.showForSnapshot()
                }
            }
            // Promo takes film the real hotkey; the store stays throwaway.
            if ProcessInfo.processInfo.arguments.contains("-PROMO_MODE") {
                _ = CutlingPickerController.shared
                // The Every app preview's keys (docs/aso/previews-2.0/directions.md, G).
                let isEveryApp = ProcessInfo.processInfo.arguments.contains("-PROMO_EVERY")
                if isEveryApp { store.seedForEveryApp() }
                if PromoTakeDirector.isDirected {
                    // A running copy of Cutling owns ⌘⇧V: a directed take opens the
                    // picker through the hotkey's own notification instead. The film
                    // is light whatever the Mac's own appearance is.
                    NSApp.appearance = NSAppearance(named: .aqua)
                    if !isEveryApp { store.seedForPromo() }
                    store.seedHistoryForPromo()
                    PromoTakeDirector.shared.start()
                } else {
                    GlobalHotkey.shared.register()
                }
            }
            return
        }
        #endif

        // Restore the iCloud sync preference from iCloud KVS if the local
        // default was wiped (e.g. after a reinstall). Mirrors iOS's
        // configureSyncIfNeeded so a returning user keeps syncing without
        // re-toggling. Must run before the App Group mirror below so the
        // shared default reflects the restored value.
        if !UserDefaults.standard.bool(forKey: "iCloudSyncEnabled") {
            let kvs = NSUbiquitousKeyValueStore.default
            kvs.synchronize()
            if kvs.bool(forKey: "iCloudSyncEnabled") {
                UserDefaults.standard.set(true, forKey: "iCloudSyncEnabled")
            }
        }

        // Mirror UserDefaults into the App Group so the keyboard ext
        // and any other shared consumers see the same values.
        if let groupDefaults = UserDefaults(suiteName: appGroupID) {
            groupDefaults.set(
                UserDefaults.standard.bool(forKey: "iCloudSyncEnabled"),
                forKey: "iCloudSyncEnabled"
            )
            let autoDetect = UserDefaults.standard.object(forKey: "autoDetectInputTypes") as? Bool ?? true
            groupDefaults.set(autoDetect, forKey: "autoDetectInputTypes")
        }

        // iCloud
        if UserDefaults.standard.bool(forKey: "iCloudSyncEnabled") {
            store.startCloudSyncIfNeeded()
        }

        // Pasteboard monitor (persisted in MacApp via @State, but the
        // monitor itself is fine as a one-off since we never need to
        // tear it down at runtime; auto-start respects the toggle).
        if UserDefaults.standard.bool(forKey: "captureClipboardHistory") {
            let monitor = PasteboardMonitor(store: store)
            monitor.start()
            CutlingAppDelegate.pasteboardMonitor = monitor
        }

        // Global hotkey + click-outside controller.
        CutlingPickerController.shared.prewarm()
        GlobalHotkey.shared.register()

        // Activation policy watcher.
        _ = AppActivationManager.shared

        // Sparkle auto-update (direct-download build only; the file is inert
        // until the Sparkle package is linked). Instantiating the controller
        // starts the background update-check schedule.
        #if canImport(Sparkle)
        _ = UpdaterController.shared
        #endif

        // Menu-bar hint only when the icon is visible and the user has
        // cleared the welcome wizard. Fresh installs get the hint from
        // WelcomeView.finish() instead.
        let hasOnboarded = UserDefaults.standard.bool(forKey: "hasOnboarded")
        let showMenuBarIcon = UserDefaults.standard.bool(forKey: "showMenuBarIcon")
        if hasOnboarded && showMenuBarIcon {
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(1.5))
                MenuBarHintController.shared.showIfNeeded()
            }
        }
    }

    /// Held here so it stays alive for the lifetime of the app even
    /// after the bootstrap function returns.
    @MainActor static var pasteboardMonitor: PasteboardMonitor?
}

@main
struct MacApp: App {
    @NSApplicationDelegateAdaptor(CutlingAppDelegate.self) private var appDelegate
    @StateObject private var store = CutlingStore.shared
    @AppStorage("hasOnboarded") private var hasOnboarded = false

    init() {
        #if DIRECT_BUILD
        LegacyPrefsMigration.runIfNeeded()
        #endif
        UserDefaults.standard.register(defaults: [
            "autoDetectInputTypes": true,
            "captureClipboardHistory": true,
            "showMenuBarIcon": true,
            "pasteDirectly": false,
            "imageSaveBehavior": ImageSaveService.Behavior.ask.rawValue,
        ])
        // Configure TipKit before any TipView attempts to render. Errors
        // here are non-fatal (the worst case is no tips appear). The
        // datastore is persisted across launches so users only see each
        // tip once; Settings → "Reset to Fresh Install" wipes it on demand.
        #if DEBUG
        // `-SNAPSHOT_TIPS` runs the real tour from the start, on a throwaway TipKit datastore (the app's own, which a Debug
        // build shares with the installed app, is never read or reset).
        if CutlingStore.isMacSnapshotMode {
            if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_TIPS") {
                let folder = FileManager.default.temporaryDirectory.appendingPathComponent("CutlingSnapshotTips-\(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)
                try? Tips.configure([.datastoreLocation(.url(folder))])
                return
            }
            Tips.hideAllTipsForTesting()
        }
        #endif
        try? Tips.configure()
    }

    var body: some Scene {
        // Persistence anchor. An app with no window scene can terminate once nothing is
        // left on screen. This invisible 1×1 window scene is suppressed at launch and
        // never shown, but its registration is enough to keep the process alive so the
        // global hotkey + LaunchAtLogin still work when the user hides the menu bar icon.
        Window("", id: "_persistenceAnchor") {
            Color.clear.frame(width: 1, height: 1)
        }
        .restorationBehavior(.disabled)
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)
        .commandsRemoved()

        Settings {
            MacSettingsView()
                .environmentObject(store)
        }

        // New Text Cutling window. Opened by the picker's + menu and
        // by the "New Text Cutling" command in the app menu bar.
        // Singleton `Window` (not WindowGroup): per Apple's openWindow
        // docs, reopening an already-open Window brings it forward, but a
        // WindowGroup spawns a duplicate. The latter is brutal in an agent
        // app where stray windows are hard to fish back out.
        //
        // `ResetOnWindowCloseHost` wipes the embedded view's @State each
        // time the window closes — otherwise the singleton would keep
        // last session's draft and pre-fill it on the next "New".
        Window("New Text Cutling", id: "addText") {
            ResetOnWindowCloseHost {
                TextDetailView(item: nil)
                    .environmentObject(store)
            }
        }
        .restorationBehavior(.disabled)
        .defaultSize(width: 460, height: 596)

        // New Image Cutling window. Same singleton rationale as addText.
        Window("New Image Cutling", id: "addImage") {
            ResetOnWindowCloseHost {
                ImageDetailView(item: nil)
                    .environmentObject(store)
            }
        }
        .restorationBehavior(.disabled)
        .defaultSize(width: 460, height: 596)

        // Edit existing cutling, opened with the cutling's UUID.
        WindowGroup("Edit Cutling", id: "editCutling", for: Cutling.ID.self) { $cutlingID in
            if let cutlingID, let cutling = store.cutlings.first(where: { $0.id == cutlingID }) {
                DetailWindowView(cutling: cutling)
                    .environmentObject(store)
            } else {
                MacCutlingNotFound()
            }
        }
        .restorationBehavior(.disabled)
        .defaultSize(width: 460, height: 596)

        // Recently Deleted: a window of its own, as wide as the picker. One window: opening it again brings it forward.
        Window("Recently Deleted", id: RecentlyDeletedWindow.id) {
            RecentlyDeletedView()
                .environmentObject(store)
        }
        .restorationBehavior(.disabled)
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: RecentlyDeletedWindow.width, height: RecentlyDeletedWindow.height)

        // First-launch welcome window. .defaultLaunchBehavior reads
        // hasOnboarded from @AppStorage: presented on first run, suppressed
        // thereafter. Manual reopen from Settings → General is supported
        // via openWindow(id:).
        Window("Welcome to Cutling", id: WelcomeWindow.id) {
            WelcomeView()
        }
        .restorationBehavior(.disabled)
        .windowResizability(.contentSize)
        .windowStyle(.hiddenTitleBar)
        .defaultWindowPlacement { content, context in
            let size = content.sizeThatFits(.unspecified)
            let visible = context.defaultDisplay.visibleRect
            // Centre horizontally; nudge a bit toward the top so the
            // arrow on the menu-bar step lines up closer to the real bar.
            let x = visible.midX - size.width / 2
            let y = visible.midY - size.height / 2 + 60
            return WindowPlacement(CGPoint(x: x, y: y), size: size)
        }
        .defaultLaunchBehavior(hasOnboarded ? .suppressed : .presented)
    }
}
#endif

#if DEBUG && os(macOS)
import ObjectiveC

/// Screenshot runs: every window draws as the active, key window (coloured traffic
/// lights, accent toggles, tabs and selection) while the app stays in the background,
/// so fastlane/capture_mac_windows.py can shoot it with screencapture -l without ever
/// taking the owner's keyboard focus. Debug builds in -SNAPSHOT_MODE only.
enum SnapshotActiveWindows {
    static func install() {
        always(NSWindow.self, ["isKeyWindow", "isMainWindow", "hasKeyAppearance", "_hasKeyAppearance",
                               "_hasActiveAppearance", "_hasActiveAppearanceIgnoringKeyFocus", "_hasActiveControls"])
        always(NSApplication.self, ["isActive", "_isActiveApp"])
    }

    private static func always(_ cls: AnyClass, _ names: [String]) {
        for name in names {
            guard let method = class_getInstanceMethod(cls, Selector(name)) else { continue }
            let yes: @convention(block) (AnyObject) -> Bool = { _ in true }
            method_setImplementation(method, imp_implementationWithBlock(yes))
        }
    }
}
#endif
