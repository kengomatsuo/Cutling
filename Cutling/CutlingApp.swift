//
//  CutlingApp.swift
//  Cutling
//
//  Created by Kenneth Johannes Fang on 18/02/26.
//
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//


import CoreSpotlight
import SwiftUI
import TipKit
#if os(iOS)
import BackgroundTasks
#endif

/// Numeric version comparison that handles multi-digit components correctly
/// (e.g. "1.10" > "1.9"). Missing components are treated as 0.
private struct AppVersion: Comparable {
    let components: [Int]

    init(_ string: String) {
        components = string.split(separator: ".").compactMap { Int($0) }
    }

    static func < (lhs: AppVersion, rhs: AppVersion) -> Bool {
        let count = max(lhs.components.count, rhs.components.count)
        for i in 0..<count {
            let l = i < lhs.components.count ? lhs.components[i] : 0
            let r = i < rhs.components.count ? rhs.components[i] : 0
            if l != r { return l < r }
        }
        return false
    }
}

#if os(iOS)
class AppDelegate: NSObject, UIApplicationDelegate {
    var pendingShortcutType: String?

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        if let shortcutItem = options.shortcutItem {
            pendingShortcutType = shortcutItem.type
        }
        let config = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        config.delegateClass = SceneDelegate.self
        return config
    }
}

class SceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(
        _ windowScene: UIWindowScene,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let host: String
        switch shortcutItem.type {
        case "com.matsuokengo.Cutling.addText":
            host = "addText"
        case "com.matsuokengo.Cutling.addImage":
            host = "addImage"
        default:
            completionHandler(false)
            return
        }
        if let url = URL(string: "cutling://\(host)") {
            UIApplication.shared.open(url)
        }
        completionHandler(true)
    }
}
#endif

#if !os(macOS)
#if DEBUG
extension CutlingApp {
    /// UI tests that drive the keyboard start on the grid, with no setup guide or tutorial.
    static var isKeyboardTestRun: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        return arguments.contains("-FORMAT_TEST") || arguments.contains("-MEMORY_TEST")
    }
}
#endif

@main
struct CutlingApp: App {
    #if DEBUG
    /// Launch arguments whose seed replaces the store's cutlings.
    static let storeSeeds: Set<String> = ["-PROMO_SEED", "-MEMORY_TEST", "-STRESS_TEST", "-FORMAT_TEST", "-PICTURES", "-FILLIN_TEST",
                                          "-UNLOCK_TEST", "-PROMO_NAMES", "-PROMO_RELEASE", "-SNAPSHOT_MODE"]
    #endif
    #if os(iOS)
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #endif
    @StateObject private var store = CutlingStore.shared
    @State private var activeSheet: ActiveSheet?
    @State private var showOnboarding = false
    @State private var limitAlertMessage: String?
    @State private var showUnlockFromLink = false
    /// What the keyboard, Share sheet or a Shortcut left in `Pending/`, in the sheet's sixth tile.
    @State private var linkWaiting: UnlockWaiting?
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage("iCloudSyncEnabled") private var iCloudSyncEnabled = false
    @AppStorage("hasCompletedSetup") private var hasCompletedSetup = false
    // The contextual TipKit hints stay dormant until setup has finished (set by the setup guide).
    @AppStorage("hasSeenInteractiveTutorial") private var hasSeenInteractiveTutorial = false

    // Last app version the user opened. Drives migrations and the
    // "What's New" sheet — advanced only after a terminal decision so a
    // deferred launch retries on the next run.
    @AppStorage("lastVersionOpened") private var lastVersionOpened = ""

    @State private var pendingOpenCutlingID: UUID?
    @State private var copiedCutlingName: String?
    @State private var showWhatsNew = false
    #if os(iOS)
    @State private var whatsNewKind: WhatsNewKind = .update
    #endif
    /// The `WhatsNewKind.releaseID` this person last saw a sheet for.
    @AppStorage("lastWhatsNewSeen") private var lastWhatsNewSeen = ""
    /// When the app was last in front, to greet someone back after a long absence.
    @AppStorage("lastActiveDate") private var lastActiveDate: Double = 0

    #if os(iOS)
    private static let bgSyncTaskID = "com.matsuokengo.Cutling.sync"
    private static let bgProcessingTaskID = "com.matsuokengo.Cutling.sync.processing"

    private var keyboardNeedsSetup: Bool {
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        let keyboards = UserDefaults.standard.stringArray(forKey: "AppleKeyboards") ?? []
        let keyboardAdded = keyboards.contains(where: { $0.hasPrefix(bundleID) })
        let fullAccess = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.bool(forKey: "hasFullAccess") ?? false
        return !keyboardAdded || !fullAccess
    }
    #endif

    init() {
        #if DEBUG && os(iOS)
        // `-EMPTY_STORE`: a walk starts from no cutlings and no lesson done, as a new install does (the walk's simulator keeps
        // other tests' cutlings). Before anything reads the store or the lessons' progress.
        if ProcessInfo.processInfo.arguments.contains("-EMPTY_STORE") {
            let store = CutlingStore.shared
            store.cutlings = []
            store.save()
            store.emptyRecentlyDeleted()
            for mark in [LessonMarks.tapped, LessonMarks.filled] {
                try? FileManager.default.removeItem(at: store.listsDirectory.appendingPathComponent(mark))
            }
            for lesson in Lesson.allCases { UserDefaults.standard.removeObject(forKey: lesson.key) }
        }
        #endif
        UserDefaults.standard.register(defaults: [
            "autoDetectInputTypes": true,
        ])
        #if os(iOS)
        KeyboardStatus.listenForLostFullAccess()
        SystemKeyboardRecorder.shared.start()
        #endif
        // Siri learns the cutlings' names for the phrases that name one, also those saved by the keyboard or another device.
        CutlingStore.refreshShortcutNames()
        // A new install syncs through iCloud from the start, as Notes and Reminders do; the setup's Sync page and Settings
        // turn it off. Someone who has used Cutling before keeps the choice they had.
        let defaults = UserDefaults.standard
        // A reinstall clears both keys, so a choice saved in iCloud's key-value store (written where the switch is) wins.
        if defaults.object(forKey: "hasCompletedSetup") == nil, defaults.object(forKey: "iCloudSyncEnabled") == nil {
            NSUbiquitousKeyValueStore.default.synchronize()
            let saved = NSUbiquitousKeyValueStore.default.object(forKey: "iCloudSyncEnabled") as? Bool
            defaults.set(saved ?? true, forKey: "iCloudSyncEnabled")
        }
        #if DEBUG
        // FormattingUITests and KeyboardMemoryUITests start on the grid, not the first-run guide.
        if Self.isKeyboardTestRun {
            UserDefaults.standard.set(true, forKey: "hasCompletedSetup")
            // Each run sees the one-time tips afresh.
            try? Tips.resetDatastore()
        }
        #endif
        #if DEBUG
        // A UI test that looks at a tip's place on a screen shows every tip.
        if ProcessInfo.processInfo.arguments.contains("-SHOW_ALL_TIPS") { Tips.showAllTipsForTesting() }
        // `-RESET_TIPS`: every tip is unseen again, so a journey meets each at the moment a person first would.
        if ProcessInfo.processInfo.arguments.contains("-RESET_TIPS") { try? Tips.resetDatastore() }
        #if os(iOS)
        JourneyTextSize.observe()
        #endif
        #endif
        try? Tips.configure()
        PurchaseManager.shared.start()
        #if os(iOS)
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.bgSyncTaskID,
            using: nil
        ) { task in
            guard let task = task as? BGAppRefreshTask else { return }
            Self.handleBackgroundSync(task)
        }
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.bgProcessingTaskID,
            using: nil
        ) { task in
            guard let task = task as? BGProcessingTask else { return }
            Self.handleBackgroundProcessing(task)
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            MainContentView(
                activeSheet: $activeSheet,
                pendingOpenCutlingID: $pendingOpenCutlingID,
                copiedCutlingName: $copiedCutlingName
            )
                .environmentObject(store)
                .modifier(PreviousAccountQuestion(store: store))
                #if DEBUG
                // Screenshot runs: the dark-mode frame
                .preferredColorScheme(UserDefaults.standard.bool(forKey: "SNAPSHOT_DARK") ? .dark : nil)
                #if os(iOS)
                // `-KEYWORDS_DEMO`: the editor's Keywords card playing its motion once, filmed frame by frame on a simulator.
                .overlay {
                    if ProcessInfo.processInfo.arguments.contains("-KEYWORDS_DEMO") { KeywordsDemo() }
                    if ProcessInfo.processInfo.arguments.contains("-COPY_DEMO") { CopyDemo() }
                    // `-SETTINGS_DEMO_GALLERY`: the setup guide's picture of Settings at Settings' own size, to lay over a shot of Settings.
                    if ProcessInfo.processInfo.arguments.contains("-SETTINGS_DEMO_GALLERY") { SettingsDemoGallery() }
                }
                #endif
                #endif
                #if os(iOS)
                // Compiles the unlock room's shader in the background a while after launch, so the unlock sheet's slide-in
                // and the celebration never share a core with it. Skipped for an unlocked copy, which never plays it.
                .task(priority: .utility) {
                    guard !PurchaseManager.shared.isUnlocked else { return }
                    try? await Task.sleep(for: .seconds(2))
                    await Task.detached(priority: .utility) { _ = UnlockMetal.shared }.value
                }
                #endif
                // Choose Icon's symbols, asked of this iOS once per version, made before anyone opens it; then the picture
                // icons no cutling wears any more go.
                .task(priority: .utility) {
                    await ShortcutsSymbolCatalog.prepare()
                    CutlingIcon.removeUnusedPictures(from: store)
                }
                .onAppear {
                    #if DEBUG
                    #if os(iOS)
                    // `-SlowAnimations`: every Core Animation runs ten times slower (the Simulator's Slow Animations),
                    // so a UI test can screenshot a presentation's in-between frames.
                    if ProcessInfo.processInfo.arguments.contains("-SlowAnimations") {
                        DispatchQueue.main.async {
                            for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
                                scene.windows.forEach { $0.layer.speed = 0.1 }
                            }
                        }
                    }
                    // `-CLIPBOARD_TEXT <text>`: this app puts the text on the clipboard, as a person's copy would, for the keyboard's Add from Clipboard.
                    if let text = UserDefaults.standard.string(forKey: "CLIPBOARD_TEXT") { UIPasteboard.general.string = text }
                    #endif
                    // Only a screenshot run sets the keyboard's language; any other run clears what one left behind,
                    // or a later test finds the keyboard in that run's language (a Traditional Chinese "Next" key).
                    if !ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_MODE") {
                        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.removeObject(forKey: "snapshotLanguage")
                    }
                    if ProcessInfo.processInfo.arguments.contains(where: Self.storeSeeds.contains) { store.removeAllFolders() }
                    if ProcessInfo.processInfo.arguments.contains("-PROMO_SEED"), store.seedFromPromoArgument() {
                        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.set(true, forKey: "hasFullAccess")
                        UserDefaults.standard.removeObject(forKey: "setupWelcomeSeen")
                    } else if ProcessInfo.processInfo.arguments.contains("-MEMORY_TEST") {
                        store.seedForMemoryTest()
                        UserDefaults.standard.removeObject(forKey: "setupWelcomeSeen")
                    } else if ProcessInfo.processInfo.arguments.contains("-STRESS_TEST") {
                        store.seedForStress(max: ProcessInfo.processInfo.arguments.contains("-STRESS_MAX"))
                        UserDefaults.standard.removeObject(forKey: "setupWelcomeSeen")
                    } else if ProcessInfo.processInfo.arguments.contains("-FORMAT_TEST") {
                        store.seedForFormatTests()
                        UserDefaults.standard.removeObject(forKey: "setupWelcomeSeen")
                    } else if ProcessInfo.processInfo.arguments.contains("-PICTURES") {
                        #if os(iOS)
                        store.seedPictures()
                        #endif
                        UserDefaults.standard.removeObject(forKey: "setupWelcomeSeen")
                    } else if ProcessInfo.processInfo.arguments.contains("-FILLIN_TEST") {
                        store.seedForFillInTests()
                        if ProcessInfo.processInfo.arguments.contains("-EDITORS_JOURNEY") { store.addEditorsJourneyCutlings() }
                        UserDefaults.standard.removeObject(forKey: "setupWelcomeSeen")
                    } else if ProcessInfo.processInfo.arguments.contains("-UNLOCK_TEST") {
                        store.seedForUnlockFilm()
                        UserDefaults.standard.removeObject(forKey: "setupWelcomeSeen")
                    } else if ProcessInfo.processInfo.arguments.contains("-PROMO_NAMES") {
                        store.seedForNamesFilm()
                        UserDefaults.standard.removeObject(forKey: "setupWelcomeSeen")
                    } else if ProcessInfo.processInfo.arguments.contains("-PROMO_RELEASE") {
                        store.seedForReleaseFilm()
                        UserDefaults.standard.removeObject(forKey: "setupWelcomeSeen")
                    } else if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_MODE") {
                        if ProcessInfo.processInfo.arguments.contains("-PROMO_EVERY") {
                            store.seedForEveryApp()
                        } else if ProcessInfo.processInfo.arguments.contains("-PROMO_MODE") {
                            store.seedForPromo()
                            if ProcessInfo.processInfo.arguments.contains("-LIBRARY_JOURNEY") { store.addLibraryJourneyCutlings() }
                        } else {
                            store.seedForSnapshots()
                        }
                        // The UI test grants Full Access in Settings before launch
                        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.set(true, forKey: "hasFullAccess")
                        UserDefaults.standard.removeObject(forKey: "setupWelcomeSeen")
                        if let lang = Locale.preferredLanguages.first {
                            UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.set(lang, forKey: "snapshotLanguage")
                        }
                    } else {
                        store.seedIfEmpty()
                        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.removeObject(forKey: "snapshotLanguage")
                    }
                    // A test seed replaces the store; the pictures of the store it replaced are no cutling's now.
                    if ProcessInfo.processInfo.arguments.contains(where: Self.storeSeeds.contains) { store.removeUnusedImageFiles() }
                    #else
                    store.seedIfEmpty()
                    #endif
                    runMigrationsIfNeeded()
                    // Pictures stored before thumbnails were made at storing get theirs, in the background.
                    store.makeMissingThumbnails()
                    store.backfillPreviewsIfNeeded()
                    configureSyncIfNeeded()
                    syncPreferencesToAppGroup()
                    SpotlightIndexer.shared.reindexAll(from: store)
                    CutlingSenseRunner.shared.start(store: store)
                    let previousVersion = lastVersionOpened
                    #if os(macOS)
                    lastVersionOpened = currentAppVersion
                    #endif
                    #if os(iOS)
                    let willShowOnboarding: Bool = {
                        #if DEBUG
                        if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_MODE") { return false }
                        #endif
                        return !hasCompletedSetup
                    }()
                    if willShowOnboarding {
                        showOnboarding = true
                    }
                    evaluateWhatsNew(previousVersion: previousVersion, willShowOnboarding: willShowOnboarding)
                    if !willShowOnboarding { reopenUnsentNewCutling() }
                    syncTipSetupParameters()
                    #endif
                }
                .onChange(of: iCloudSyncEnabled) { _, enabled in
                    if enabled {
                        startSync()
                    } else {
                        stopSync()
                    }
                }
                .onContinueUserActivity(CSSearchableItemActionType) { userActivity in
                    guard let identifier = userActivity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
                          let uuid = UUID(uuidString: identifier) else { return }
                    let actionID = userActivity.userInfo?[CSActionIdentifier] as? String
                    // Edit action (long-press menu) or fallback row tap → open detail.
                    // Plain row tap is normally handled by the Copy OpenIntent, not this handler.
                    if actionID == SpotlightIndexer.editActionID || actionID == nil {
                        pendingOpenCutlingID = uuid
                    }
                }
                .onOpenURL { url in
                    guard url.scheme == "cutling" else { return }
                    #if os(iOS)
                    // Shortcuts coming back with a Shortcut result's value (ShortcutRunner.swift).
                    if ShortcutRunner.shared.handle(url) { return }
                    #endif
                    switch url.host {
                    case "settings":
                        #if os(macOS)
                        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                        #endif
                        #if os(iOS)
                        if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(settingsURL)
                        }
                        #endif
                    case "keyboard":
                        if activeSheet == nil { activeSheet = .keyboardManager }
                    case "addText":
                        requestNewCutling(NewCutlingDraft(kind: .text))
                    case "addImage":
                        requestNewCutling(NewCutlingDraft(kind: .image))
                    case "unlock":
                        // The keyboard and the Share sheet can't run a purchase, so they open this link.
                        openUnlockFromLink()
                    default:
                        break
                    }
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        syncPreferencesToAppGroup()
                        store.load()
                        // Trigger immediate CloudKit fetch on foreground
                        if let sm = store.syncManager {
                            Task { await sm.fetchChanges() }
                        }
                        handlePendingOpenCutling()
                        handlePendingCopyConfirmation()
                        // A Share item the sheet could not hand over waits for the next unlock (and a stale one is dropped).
                        store.savePending(onlyIfRequested: true)
                        #if os(iOS)
                        handlePendingShortcut()
                        handlePendingControlAction()
                        syncTipSetupParameters()
                        #endif
                    }
                    #if os(iOS)
                    if newPhase == .background {
                        // The last time Cutling was used, read on the next launch for Welcome Back.
                        lastActiveDate = Date().timeIntervalSince1970
                        // Push any pending local changes to iCloud before the
                        // process is (likely) suspended or force-quit, so a
                        // just-created cutling isn't stranded on-device.
                        if let sm = store.syncManager {
                            Task { await sm.flushPendingChanges() }
                        }
                        Self.scheduleBackgroundSync()
                        Self.scheduleBackgroundProcessing()
                    }
                    #endif
                }
                #if os(iOS)
                .onChange(of: hasCompletedSetup) { _, _ in
                    syncTipSetupParameters()
                }
                .onChange(of: hasSeenInteractiveTutorial) { _, _ in
                    syncTipSetupParameters()
                }
                // The tips wait while a lesson page or the lesson strip is up.
                .onChange(of: LessonQuiet.shared.isActive) { _, _ in
                    syncTipSetupParameters()
                }
                .onChange(of: showOnboarding) { _, _ in
                    syncTipSetupParameters()
                }
                .onChange(of: showWhatsNew) { _, _ in
                    syncTipSetupParameters()
                }
                .sheet(isPresented: $showOnboarding, onDismiss: reopenUnsentNewCutling) {
                    KeyboardSetupView().environmentObject(store)
                }
                .sheet(isPresented: $showWhatsNew, onDismiss: reopenUnsentNewCutling) {
                    WhatsNewSheet(kind: whatsNewKind)
                }
                #endif
                .limitAlert($limitAlertMessage)
                .sheet(isPresented: $showUnlockFromLink) {
                    UnlockView(waiting: linkWaiting)
                }
        }
        #if os(macOS)
        .defaultSize(width: 700, height: 550)
        .commands {
            CutlingCommands()
        }
        #endif

        #if os(iOS)
        // A card's editor in a window of its own (its menu's Edit in New Window, on iPad and the iPhone Duo).
        WindowGroup("Edit Cutling", id: "editCutling", for: Cutling.ID.self) { $cutlingID in
            if let cutlingID, let cutling = store.cutlings.first(where: { $0.id == cutlingID }) {
                NavigationStack {
                    switch cutling.kind {
                    case .text: TextDetailView(item: cutling, presentedAsSheet: false)
                    case .image: ImageDetailView(item: cutling, presentedAsSheet: false)
                    }
                }
                .environmentObject(store)
            }
        }
        #endif

        #if os(macOS)
        // Edit existing cutling in a separate window
        WindowGroup("Edit Cutling", id: "editCutling", for: Cutling.ID.self) { $cutlingID in
            if let cutlingID, let cutling = store.cutlings.first(where: { $0.id == cutlingID }) {
                DetailWindowView(cutling: cutling)
                    .environmentObject(store)
            }
        }
        .defaultSize(width: 480, height: 500)

        // Add new text cutling
        WindowGroup("New Text Cutling", id: "addText") {
            TextDetailView(item: nil)
                .environmentObject(store)
        }
        .defaultSize(width: 480, height: 500)

        // Add new image cutling
        WindowGroup("New Image Cutling", id: "addImage") {
            ImageDetailView(item: nil)
                .environmentObject(store)
        }
        .defaultSize(width: 480, height: 500)

        Settings {
            PreferencesView()
                .environmentObject(store)
        }
        #endif
    }

    // MARK: - Spotlight Open

    private func handlePendingOpenCutling() {
        let groupDefaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        guard let idString = groupDefaults?.string(forKey: "pendingOpenCutlingID"),
              let uuid = UUID(uuidString: idString) else { return }
        groupDefaults?.removeObject(forKey: "pendingOpenCutlingID")
        pendingOpenCutlingID = uuid
    }

    /// Reads the flag the Spotlight Copy intent leaves behind and renders a "Copied" banner.
    private func handlePendingCopyConfirmation() {
        let groupDefaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        guard let idString = groupDefaults?.string(forKey: "pendingCopiedCutlingID"),
              let uuid = UUID(uuidString: idString) else { return }
        groupDefaults?.removeObject(forKey: "pendingCopiedCutlingID")
        if let cutling = store.cutlings.first(where: { $0.id == uuid }) {
            copiedCutlingName = cutling.name
        }
    }

    // MARK: - Quick Actions

    #if os(iOS)
    private func handlePendingShortcut() {
        guard let type = appDelegate.pendingShortcutType else { return }
        appDelegate.pendingShortcutType = nil
        guard hasCompletedSetup else { return }
        switch type {
        case "com.matsuokengo.Cutling.addText":
            requestNewCutling(NewCutlingDraft(kind: .text))
        case "com.matsuokengo.Cutling.addImage":
            requestNewCutling(NewCutlingDraft(kind: .image))
        default:
            break
        }
    }

    private func handlePendingControlAction() {
        let groupDefaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        guard let action = groupDefaults?.string(forKey: "pendingControlAction") else { return }
        guard hasCompletedSetup else { return }
        switch action {
        case "newText":
            groupDefaults?.removeObject(forKey: "pendingControlAction")
            requestNewCutling(NewCutlingDraft(kind: .text))
        case "newImage":
            groupDefaults?.removeObject(forKey: "pendingControlAction")
            requestNewCutling(NewCutlingDraft(kind: .image))
        default:
            break
        }
    }
    #endif

    // MARK: - Unlock link

    /// `cutling://unlock`, from the keyboard's bar, the Share sheet or a Shortcut: an unlocked copy saves what waits;
    /// otherwise the unlock sheet opens with it in the sixth tile, and closing the sheet drops it.
    private func openUnlockFromLink() {
        if PurchaseManager.shared.isUnlocked {
            store.savePending()
            return
        }
        let first = PendingCutlings.read()?.items.first
        linkWaiting = first.map { item in
            UnlockWaiting(icon: item.icon, onUnlocked: { store.savePending() }, onDismissed: { PendingCutlings.clear() })
        }
        showUnlockFromLink = true
    }

    // MARK: - Sheet Management

    private func requestNewCutling(_ draft: NewCutlingDraft) {
        guard activeSheet == nil else { return }
        let canAdd = store.canAdd(draft.kind)
        if canAdd.allowed {
            activeSheet = .newCutling(draft)
        } else {
            limitAlertMessage = canAdd.reason ?? String(localized: "Cannot add more cutlings.")
        }
    }

    #if os(iOS)
    /// A new cutling iOS ended Cutling over while it was in the background opens again as it was, once no other sheet
    /// (the setup guide, What's New) is up: at launch, and again when either of those closes.
    private func reopenUnsentNewCutling() {
        guard !showOnboarding, !showWhatsNew, activeSheet == nil, let draft = UnsentNewCutling.take() else { return }
        requestNewCutling(draft)
    }
    #endif

    // MARK: - Preferences Sync

    /// Copies preferences from standard UserDefaults (where Settings.bundle writes)
    /// to the app group so the keyboard extension can read them.
    private func syncPreferencesToAppGroup() {
        guard let groupDefaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling") else { return }
        groupDefaults.set(
            UserDefaults.standard.bool(forKey: "iCloudSyncEnabled"),
            forKey: "iCloudSyncEnabled"
        )
        let autoDetect = UserDefaults.standard.object(forKey: "autoDetectInputTypes") as? Bool ?? true
        groupDefaults.set(autoDetect, forKey: "autoDetectInputTypes")
    }

    // MARK: - iCloud Sync

    private func configureSyncIfNeeded() {
        // Restore from iCloud KVS if local UserDefaults was reset (e.g. after reinstall)
        if !iCloudSyncEnabled {
            let kvs = NSUbiquitousKeyValueStore.default
            kvs.synchronize()
            if kvs.bool(forKey: "iCloudSyncEnabled") {
                iCloudSyncEnabled = true
                return
            }
        }
        if iCloudSyncEnabled {
            startSync()
        }
    }

    private func startSync() {
        let manager = CloudKitSyncManager(store: store)
        store.syncManager = manager
        Task { await manager.start() }
        // Mirror to app group so the keyboard extension can read it
        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.set(true, forKey: "iCloudSyncEnabled")
        NSUbiquitousKeyValueStore.default.set(true, forKey: "iCloudSyncEnabled")
    }

    private func stopSync() {
        if let manager = store.syncManager {
            Task { await manager.stop() }
        }
        store.syncManager = nil
        store.isSyncing = false
        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.set(false, forKey: "iCloudSyncEnabled")
        NSUbiquitousKeyValueStore.default.set(false, forKey: "iCloudSyncEnabled")
    }

    private var currentAppVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }

    // MARK: - Migrations

    private func runMigrationsIfNeeded() {
        let previous = AppVersion(lastVersionOpened)

        // v1.2: auto-detect input type triggers for existing text cutlings
        if previous < AppVersion("1.2") {
            store.migrateInputTypeTriggers()
        }
        // 2.0: saved icons draw filled, as Shortcuts draws its icons. A flag of its own, not the version: testers had opened
        // 2.0 builds before this migration existed. Its second run catches outline icons that sync brought in after the
        // first, before a fetch filled icons itself; its third, the outline icons picked from Shortcuts' own symbols (its
        // ID card) before Choose Icon held every symbol filled.
        if !UserDefaults.standard.bool(forKey: "iconsFilledMigrated3") {
            store.migrateIconsToFilled()
            UserDefaults.standard.set(true, forKey: "iconsFilledMigrated3")
        }
    }

    // MARK: - What's New

    #if os(iOS)
    /// Decides whether this launch shows What's New or Welcome Back.
    ///
    /// Existing users see What's New once per `WhatsNewKind.releaseID`; anyone away 30 days or
    /// more sees Welcome Back instead (Duolingo counts a user as returning after 30 days away,
    /// docs/research/onboarding/README.md). A fresh install sees neither: its release counts
    /// as seen. While the setup guide has the sheet slot, nothing is marked seen, so the next
    /// launch tries again.
    private func evaluateWhatsNew(previousVersion: String, willShowOnboarding: Bool) {
        let lastActive = lastActiveDate
        lastActiveDate = Date().timeIntervalSince1970
        lastVersionOpened = currentAppVersion
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_MODE") {
            lastWhatsNewSeen = WhatsNewKind.releaseID
            return
        }
        if let kind = SetupMock.whatsNew {
            whatsNewKind = kind
            showWhatsNew = true
            return
        }
        // UI test seeds start on the grid with no sheet over it, whatever the release ID.
        let testSeeds: Set<String> = ["-PROMO_SEED", "-FILLIN_TEST", "-FILLIN_MOCK", "-FORMAT_TEST", "-MEMORY_TEST", "-PROMO_MODE", "-PROMO_RELEASE", "-PROMO_NAMES", "-UNLOCK_TEST", "-UITEST", "-PICTURES"]
        if ProcessInfo.processInfo.arguments.contains(where: testSeeds.contains) {
            lastWhatsNewSeen = WhatsNewKind.releaseID
            return
        }
        #endif
        let isNewInstall = previousVersion.isEmpty && lastWhatsNewSeen.isEmpty
        if isNewInstall {
            lastWhatsNewSeen = WhatsNewKind.releaseID
            return
        }
        if willShowOnboarding { return }
        let away = lastActive > 0 && Date().timeIntervalSince1970 - lastActive >= 30 * 24 * 60 * 60
        if away {
            whatsNewKind = .welcomeBack
        } else if lastWhatsNewSeen != WhatsNewKind.releaseID {
            whatsNewKind = .update
        } else {
            return
        }
        lastWhatsNewSeen = WhatsNewKind.releaseID
        showWhatsNew = true
    }

    private func syncTipSetupParameters() {
        let complete = hasCompletedSetup
            && hasSeenInteractiveTutorial
            && !LessonQuiet.shared.isActive
            && !keyboardNeedsSetup
            && !showOnboarding
            && !showWhatsNew
        MoreMenuTip.setupComplete = complete
        DragToSelectTip.setupComplete = complete
        InputTypeMatchTip.setupComplete = complete
    }
    #endif

    // MARK: - Background App Refresh (iOS)

    #if os(iOS)
    private static func scheduleBackgroundSync() {
        let request = BGAppRefreshTaskRequest(identifier: bgSyncTaskID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 15 min
        do {
            try BGTaskScheduler.shared.submit(request)
            print("⏰ Scheduled background refresh")
        } catch {
            print("⏰ Failed to schedule background refresh: \(error)")
        }
    }

    private static func scheduleBackgroundProcessing() {
        let request = BGProcessingTaskRequest(identifier: bgProcessingTaskID)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 5 * 60) // 5 min
        request.requiresNetworkConnectivity = true
        request.requiresExternalPower = false
        do {
            try BGTaskScheduler.shared.submit(request)
            print("⏰ Scheduled background processing")
        } catch {
            print("⏰ Failed to schedule background processing: \(error)")
        }
    }

    private static func handleBackgroundSync(_ task: BGAppRefreshTask) {
        scheduleBackgroundSync()
        runBackgroundSync { success in task.setTaskCompleted(success: success) }
        task.expirationHandler = { task.setTaskCompleted(success: false) }
    }

    /// BGProcessingTask — gets several minutes, ideal for image uploads.
    private static func handleBackgroundProcessing(_ task: BGProcessingTask) {
        scheduleBackgroundProcessing()
        runBackgroundSync { success in task.setTaskCompleted(success: success) }
        task.expirationHandler = { task.setTaskCompleted(success: false) }
    }

    private static func runBackgroundSync(completion: @escaping (Bool) -> Void) {
        let iCloudEnabled = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.bool(forKey: "iCloudSyncEnabled") ?? false

        Task { @MainActor in
            let store = CutlingStore.shared
            // Always run housekeeping on a BG wakeup, even with iCloud off.
            store.purgeExpired()

            guard iCloudEnabled else {
                completion(true)
                return
            }

            if store.syncManager == nil {
                let manager = CloudKitSyncManager(store: store)
                store.syncManager = manager
                await manager.start()
            }
            if let sm = store.syncManager {
                await sm.performBackgroundSync()
            }
            completion(true)
        }
    }
    #endif
}
#endif


/// When an iCloud account signs out or is switched away from, its cutlings stay on this device unsynced until the person
/// answers once, as iOS asks about Contacts and Calendars when an account leaves: keep them here (they go up to the account
/// in use now) or delete them from this device (the account they came from keeps them).
private struct PreviousAccountQuestion: ViewModifier {
    @ObservedObject var store: CutlingStore
    @State private var answered = false

    func body(content: Content) -> some View {
        content.alert("Keep Cutlings from Your Previous iCloud Account?",
                      isPresented: Binding(get: { store.previousAccountCount > 0 && !answered }, set: { if !$0 { answered = true } })) {
            Button("Keep on This Device") { resolve(keep: true) }
            Button("Delete from This Device", role: .destructive) { resolve(keep: false) }
        } message: {
            Text("Some cutlings on this device came from an iCloud account that is no longer signed in. Kept, they are saved to the iCloud account you use now. Deleted, they leave this device but stay in that account.")
        }
    }

    private func resolve(keep: Bool) {
        answered = true
        guard let sync = store.syncManager else { return }
        Task { await sync.resolvePreviousAccount(keep: keep); answered = false }
    }
}
