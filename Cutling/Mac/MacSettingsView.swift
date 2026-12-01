//
//  MacSettingsView.swift
//  Cutling: macOS Settings (Cmd+,): four panes, General, Clipboard, iCloud, Storage, each as tall as its content.
//
//  Cards, rows and the tile follow docs/plans/mac-windows/mocks/spec.json (`pane`, `card`, `sbar`, `meter`).
//

#if os(macOS)
import SwiftUI
import AppKit
import TipKit
import UniformTypeIdentifiers

enum MacSettingsTab: Hashable {
    case general, clipboard, icloud, storage
}

private enum Pane {
    static let w: CGFloat = 500, padX: CGFloat = 20, padTop: CGFloat = 18, padBottom: CGFloat = 22, gap: CGFloat = 12, maxH: CGFloat = 640
    static let cardRadius: CGFloat = 14, rowH: CGFloat = 40, rowPadX: CGFloat = 14, rowPadY: CGFloat = 9, rowGap: CGFloat = 12
    static let title: CGFloat = 13, desc: CGFloat = 11.5, descGap: CGFloat = 2
}

/// What a pane's content wants to be tall, up to 640 pt: the Settings window animates to it when the tab changes.
private struct PaneHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

private extension EnvironmentValues {
    /// The height the Settings window is showing now, which follows the tab's wish through an animation.
    @Entry var settingsShownHeight: CGFloat = 400
}

/// A pane: its cards stacked 12 pt apart, 500 pt wide, as tall as the content up to 640 pt, then it scrolls.
private struct SettingsPane<Content: View>: View {
    @ViewBuilder var content: Content
    @State private var height: CGFloat = 0
    @Environment(\.settingsShownHeight) private var shown

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Pane.gap) { content }
                .padding(.horizontal, Pane.padX)
                .padding(.top, Pane.padTop)
                .padding(.bottom, Pane.padBottom)
                .frame(width: Pane.w, alignment: .topLeading)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: Pane.w, height: shown)
        .preference(key: PaneHeightKey.self, value: min(height, Pane.maxH))
    }
}

/// A rounded card whose rows are separated by hairlines.
struct SettingsCard<Content: View>: View {
    var header: LocalizedStringKey?
    var headerValue: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let header {
                HStack {
                    Text(header).font(.system(size: 13, weight: .semibold))
                    Spacer()
                    if let headerValue { Text(verbatim: headerValue).font(.system(size: 13)).foregroundStyle(MacPickerStyle.Palette.secondary) }
                }
                .padding(.horizontal, 4)
                .padding(.top, 6)
            }
            _VariadicView.Tree(CardLayout()) { content }
                .background(MacDesign.Palette.formCard, in: RoundedRectangle(cornerRadius: Pane.cardRadius, style: .continuous))
        }
    }

    private struct CardLayout: _VariadicView_UnaryViewRoot {
        func body(children: _VariadicView.Children) -> some View {
            VStack(spacing: 0) {
                ForEach(Array(children.enumerated()), id: \.offset) { index, child in
                    if index > 0 { Rectangle().fill(MacPickerStyle.Palette.separator).frame(height: MacPickerStyle.hairline).padding(.horizontal, Pane.rowPadX) }
                    child
                }
            }
        }
    }
}

/// One row: an optional 28 pt tile, the name with its sentence under it, and the control at the end.
struct SettingsRow<Trailing: View>: View {
    var tile: (symbol: String, tint: Color)?
    var title: LocalizedStringKey?
    var desc: Text?
    @ViewBuilder var trailing: Trailing

    init(tile: (symbol: String, tint: Color)? = nil, title: LocalizedStringKey? = nil, desc: Text? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.tile = tile
        self.title = title
        self.desc = desc
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: Pane.rowGap) {
            if let tile { MacTile(symbol: tile.symbol, tint: tile.tint, size: .card) }
            VStack(alignment: .leading, spacing: Pane.descGap) {
                // Lines are the spec's: 17 pt for the name, 15 pt for the sentence.
                if let title { Text(title).font(.system(size: Pane.title)).frame(minHeight: 17, alignment: .leading) }
                if let desc {
                    desc.font(.system(size: Pane.desc)).foregroundStyle(MacPickerStyle.Palette.secondary)
                        .lineSpacing(1).frame(minHeight: 15, alignment: .topLeading).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            trailing.fixedSize()
        }
        .padding(.horizontal, Pane.rowPadX)
        .padding(.vertical, Pane.rowPadY)
        .frame(minHeight: Pane.rowH)
    }
}

extension SettingsRow where Trailing == EmptyView {
    init(tile: (symbol: String, tint: Color)? = nil, title: LocalizedStringKey? = nil, desc: Text? = nil) {
        self.init(tile: tile, title: title, desc: desc) { EmptyView() }
    }
}

struct MacSettingsView: View {
    @AppStorage("pasteDirectly") private var pasteDirectly = false
    @State private var tab: MacSettingsTab = {
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "SNAPSHOT_SETTINGS_TAB") {
        case "clipboard", "paste": return .clipboard
        case "icloud", "sync": return .icloud
        case "storage": return .storage
        default: break
        }
        #endif
        return .general
    }()
    @State private var isTrusted: Bool = PasteService.shared.isTrusted
    @State private var trustTimer: Timer?
    @State private var shown: CGFloat = 400
    @State private var didSettle = false

    var body: some View {
        tabs
        #if DEBUG
            .task {
                // `-SNAPSHOT_STEPS "storage icloud clipboard general"`: a film take steps through the panes.
                await SnapshotSteps.run { token in
                    switch token {
                    case "general": tab = .general
                    case "clipboard": tab = .clipboard
                    case "icloud": tab = .icloud
                    case "storage": tab = .storage
                    default: break
                    }
                }
            }
        #endif
    }

    private var tabs: some View {
        TabView(selection: $tab) {
            GeneralSettingsPane()
                .tabItem { Label("General", systemImage: "gearshape") }
                .tag(MacSettingsTab.general)

            ClipboardSettingsPane(isTrusted: isTrusted)
                .tabItem { Label("Clipboard", systemImage: "doc.on.clipboard") }
                .tag(MacSettingsTab.clipboard)
                .badge((pasteDirectly && !isTrusted) ? Text("!") : nil)

            SyncSettingsPane()
                .tabItem { Label("iCloud", systemImage: "icloud") }
                .tag(MacSettingsTab.icloud)

            StorageSettingsPane()
                .tabItem { Label("Storage", systemImage: "internaldrive") }
                .tag(MacSettingsTab.storage)
        }
        .environment(\.settingsShownHeight, shown)
        // Apple's Settings windows (Safari, Finder, Calendar, Preview) resize to the tab and animate it, the top edge fixed,
        // over about 150 ms plus 0.4 ms for every point of change; docs/plans/mac-windows/settings-height.md has the traces.
        .onPreferenceChange(PaneHeightKey.self) { wanted in
            guard wanted > 0, wanted != shown else { return }
            if shown == 400 && !didSettle { shown = wanted; didSettle = true; return }
            withAnimation(.easeInOut(duration: 0.15 + 0.0004 * abs(wanted - shown))) { shown = wanted }
        }
        .onAppear {
            isTrusted = PasteService.shared.isTrusted
            trustTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { _ in
                Task { @MainActor in isTrusted = PasteService.shared.isTrusted }
            }
        }
        .onDisappear {
            trustTimer?.invalidate()
            trustTimer = nil
        }
    }
}

/// The person's own shortcut as keycaps inside a sentence.
@MainActor
private func shortcutKeycaps(_ scheme: ColorScheme, _ combo: HotkeyCombo? = nil) -> Text {
    macKeycapsText((combo ?? GlobalHotkey.shared.combo).keys, scheme: scheme)
}

// MARK: General

private struct GeneralSettingsPane: View {
    @AppStorage("autoDetectInputTypes") private var autoDetectInputTypes = true
    @AppStorage("showMenuBarIcon") private var showMenuBarIcon = true
    @Environment(\.openWindow) private var openWindow
    @Environment(\.colorScheme) private var scheme
    @State private var launchAtLogin = LaunchAtLoginService.shared.isEnabled
    @State private var loginWaiting = LaunchAtLoginService.shared.requiresApproval
    @State private var recorder = HotkeyRecorderModel()
    #if canImport(Sparkle)
    @State private var autoUpdate: Bool = UpdaterController.shared.automaticallyChecksForUpdates
    #endif

    private var loginSentence: Text {
        if loginWaiting { return Text("Waiting for you to allow Cutling in Login Items.") }
        var link = AttributedString(String(localized: "Login Items…"))
        link.link = URL(string: "cutling-settings://login-items")
        return Text("macOS may ask you to allow this.") + Text(verbatim: " ") + Text(link)
    }

    private var shortcutSentence: Text {
        if let kept = recorder.refusedKept {
            let keys = shortcutKeycaps(scheme, kept)
            return Text("Another app uses that shortcut. Cutling kept \(keys).")
                .foregroundStyle(MacDesign.Palette.warnText)
        }
        return Text("Opens Cutling beside the pointer, from any app.")
    }

    private var menuBarKeys: Text { shortcutKeycaps(scheme) }

    var body: some View {
        SettingsPane {
            // The direct-download build is never gated, so it has no unlock card.
            #if !canImport(Sparkle)
            MacUnlockSettingsSection()
            #endif

            SettingsCard {
                SettingsRow(title: "Show Cutling", desc: shortcutSentence) { HotkeyRecorderView(model: recorder) }
                    .help("If it doesn't fire, check System Settings → Keyboard → Keyboard Shortcuts for a collision.")
            }

            SettingsCard {
                SettingsRow(title: "Launch Cutling at login", desc: loginSentence) {
                    Toggle("", isOn: $launchAtLogin).labelsHidden().toggleStyle(.switch)
                }
                .environment(\.openURL, OpenURLAction { _ in
                    LaunchAtLoginService.shared.openLoginItemsSettings()
                    return .handled
                })
                .onChange(of: launchAtLogin) { _, newValue in
                    _ = LaunchAtLoginService.shared.setEnabled(newValue)
                    // Read back the live state in case the system denied the change, so the switch tells the truth.
                    launchAtLogin = LaunchAtLoginService.shared.isEnabled
                    loginWaiting = LaunchAtLoginService.shared.requiresApproval
                }
                SettingsRow(title: "Show menu bar icon", desc: Text("When off, Cutling keeps running and opens with \(menuBarKeys).")) {
                    Toggle("", isOn: $showMenuBarIcon).labelsHidden().toggleStyle(.switch)
                }
            }

            SettingsCard {
                SettingsRow(title: "Auto-detect input types",
                            desc: Text("Suggest input type categories (email, URL, phone, name, address) when editing text cutlings.")) {
                    Toggle("", isOn: $autoDetectInputTypes).labelsHidden().toggleStyle(.switch)
                }
            }

            // Auto-update, direct-download (Developer ID) build only.
            #if canImport(Sparkle)
            SettingsCard(header: "Updates") {
                SettingsRow(title: "Check for updates automatically") {
                    Toggle("", isOn: $autoUpdate).labelsHidden().toggleStyle(.switch)
                }
                .onChange(of: autoUpdate) { _, newValue in UpdaterController.shared.automaticallyChecksForUpdates = newValue }
                SettingsRow(title: "Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")") { CheckForUpdatesView() }
            }
            #endif

            SettingsCard(header: "Help & Tips") {
                SettingsRow(title: "Welcome to Cutling") {
                    Button("Show Again") {
                        AppActivationManager.shared.showWindow { openWindow(id: WelcomeWindow.id) }
                    }
                }
                SettingsRow(title: "Tips", desc: Text("Show the picker's tips once more.")) {
                    Button("Reset") {
                        try? Tips.resetDatastore()
                        try? Tips.configure()
                    }
                }
            }
        }
    }
}

// MARK: Clipboard

private struct ClipboardSettingsPane: View {
    let isTrusted: Bool
    @Environment(\.colorScheme) private var scheme
    @AppStorage("pasteDirectly") private var pasteDirectly = false
    @AppStorage("captureClipboardHistory") private var captureClipboardHistory = true
    /// Follows History until the person sets it (FillInSuggestSettings).
    @State private var suggestCopied = FillInSuggestSettings.copied
    #if DIRECT_BUILD
    @AppStorage(FrontWindowReader.enabledKey, store: FillInDefaults.store) private var suggestFront = false
    #endif
    @AppStorage(WindowPictureReader.enabledKey, store: FillInDefaults.store) private var suggestPicture = false
    @State private var neverRead = FillInNeverRead.list
    @AppStorage(FillInNameModel.enabledKey) private var findNames = true
    @AppStorage(CutlingWords.enabledKey, store: UserDefaults(suiteName: "group.com.matsuokengo.Cutling")) private var suggestByWords = true
    @AppStorage("imageSaveBehavior") private var imageSaveBehaviorRaw = ImageSaveService.Behavior.ask.rawValue
    @AppStorage(CutlingPasteboard.alwaysPlainKey, store: UserDefaults(suiteName: "group.com.matsuokengo.Cutling"))
    private var alwaysPastePlainText = false
    @State private var folderName: String? = ImageSaveService.shared.savedFolderURL?.lastPathComponent

    private var isDebugBuild: Bool { Bundle.main.bundlePath.contains("DerivedData") }
    private var pasteKeys: Text { shortcutKeycaps(scheme) }

    /// The pop-up's choices: ask, the folder, and a command that opens the chooser.
    private enum Choice: String { case ask, folder, change }

    private var choice: Binding<Choice> {
        Binding {
            imageSaveBehaviorRaw == ImageSaveService.Behavior.autoFolder.rawValue && ImageSaveService.shared.savedFolderURL != nil ? .folder : .ask
        } set: { picked in
            switch picked {
            case .ask:
                imageSaveBehaviorRaw = ImageSaveService.Behavior.ask.rawValue
            case .folder:
                imageSaveBehaviorRaw = ImageSaveService.Behavior.autoFolder.rawValue
            case .change:
                // Cancelling the chooser leaves what was chosen before; with no folder that is Ask each time.
                if ImageSaveService.shared.chooseFolder() != nil {
                    imageSaveBehaviorRaw = ImageSaveService.Behavior.autoFolder.rawValue
                } else if ImageSaveService.shared.savedFolderURL == nil {
                    imageSaveBehaviorRaw = ImageSaveService.Behavior.ask.rawValue
                }
            }
            folderName = ImageSaveService.shared.savedFolderURL?.lastPathComponent
        }
    }

    /// The direct download reads the window too, so its sentence says so; the App Store build's stays true there (README, W8).
    private var accessibilityNote: Text {
        #if DIRECT_BUILD
        Text("Accessibility lets Cutling paste into the app you were using and, with Fill from Other Windows on, read that window.")
        #else
        Text("Cutling uses Accessibility access only to send the ⌘V keystroke to the previously focused app after you pick a cutling. It does not read other apps' UI or control your computer.")
        #endif
    }

    private var neverNote: Text? {
        #if DIRECT_BUILD
        Text("Fields marked as passwords are never read.")
        #else
        nil
        #endif
    }

    /// Add App…: pick an app; its bundle ID joins the list.
    private func addNeverReadApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK, let url = panel.url, let id = Bundle(url: url)?.bundleIdentifier, !neverRead.contains(id) else { return }
        neverRead.append(id)
        FillInNeverRead.list = neverRead
    }

    private var pictureTitle: LocalizedStringKey {
        #if DIRECT_BUILD
        "Use a Screenshot When an App Shares No Text"
        #else
        "Fill from a Screenshot of the Window"
        #endif
    }

    private var pictureNote: Text {
        #if DIRECT_BUILD
        Text("Takes one screenshot of that window when you open a reply with blanks to fill and reads it on this Mac. The screenshot isn’t saved. Needs Screen & System Audio Recording.")
        #else
        Text("Takes one screenshot of the window you were typing in when you open a reply with blanks to fill and reads it on this Mac. The screenshot isn’t saved or sent. Needs Screen & System Audio Recording.")
        #endif
    }

    var body: some View {
        SettingsPane {
            SettingsCard {
                SettingsRow(tile: ("doc.on.clipboard", Color.brandGreen), title: "Paste directly into other apps",
                            desc: Text("Picking a cutling with \(pasteKeys) pastes it where you were typing. When off, Cutling copies it and you paste with ⌘V.")) {
                    Toggle("", isOn: $pasteDirectly).labelsHidden().toggleStyle(.switch)
                }
                .onChange(of: pasteDirectly) { _, newValue in
                    // Only ask for Accessibility when the person opts in: without that consent Cutling never asks.
                    if newValue && !isTrusted { PasteService.shared.requestTrustIfNeeded() }
                }
                if pasteDirectly {
                    SettingsRow(title: "Accessibility access",
                                desc: accessibilityNote) {
                        HStack(spacing: 5) {
                            Image(systemName: isTrusted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(isTrusted ? MacDesign.Palette.ok : MacDesign.Palette.warn)
                            Text(isTrusted ? "Granted" : "Not granted").foregroundStyle(MacPickerStyle.Palette.secondary)
                        }
                        .font(.system(size: 13))
                    }
                    if !isTrusted {
                        SettingsRow {
                            Button("Show Cutling.app in Finder") {
                                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: Bundle.main.bundlePath)])
                            }
                            Button("Grant Access…") {
                                PasteService.shared.requestTrustIfNeeded()
                                // The system prompt may already have been used; offer the System Settings link as well.
                                PasteService.shared.openAccessibilitySettings()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        if isDebugBuild {
                            SettingsRow(desc: Text("Debug build detected. macOS treats each rebuild as a different app, so Device Control and Data Access has to be granted to *this* .app bundle. Click \u{201C}Show Cutling.app in Finder\u{201D}, then drag it into System Settings → Privacy & Security → Device Control and Data Access and tick the box. For a permanent setup, run the Release build (⌘R → Product › Scheme › Edit Scheme → Run → Release)."))
                        }
                    }
                }
            }

            SettingsCard {
                SettingsRow(title: "Always paste plain text",
                            desc: Text("Formatted text keeps bold, italic and links when pasted. ⌥-click to paste plain text instead.")) {
                    Toggle("", isOn: $alwaysPastePlainText).labelsHidden().toggleStyle(.switch)
                }
            }

            SettingsCard {
                SettingsRow(title: "Capture clipboard history",
                            desc: Text("Automatically save everything you copy to the History tab. Items flagged as concealed by password managers are ignored.")) {
                    Toggle("", isOn: $captureClipboardHistory).labelsHidden().toggleStyle(.switch)
                }
            }

            #if DIRECT_BUILD
            SettingsCard {
                SettingsRow(title: "Fill from Other Windows",
                            desc: Text("Reads the window you were typing in when you open a reply with blanks to fill. Read on this Mac, not saved or sent.")) {
                    Toggle("", isOn: $suggestFront).labelsHidden().toggleStyle(.switch).disabled(FillInManaged.blocked)
                }
                if suggestFront && !isTrusted {
                    SettingsRow(desc: Text("Needs permission to read windows")) {
                        Button("Open System Settings") { PasteService.shared.openAccessibilitySettings() }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            SettingsCard {
                SettingsRow(title: pictureTitle, desc: pictureNote) {
                    Toggle("", isOn: $suggestPicture).labelsHidden().toggleStyle(.switch).disabled(FillInManaged.blocked || !suggestFront)
                }
                .onChange(of: suggestPicture) { _, on in
                    // Turning it on here is the yes; macOS's own prompt follows at the first read.
                    if on { FillInDefaults.store.set(true, forKey: MacPickerModel.pictureAskedKey) }
                }
                if suggestPicture && !WindowPictureReader.allowed {
                    SettingsRow(desc: Text("Needs permission to see the window")) {
                        Button("Open System Settings") { WindowPictureReader.openSettings() }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            #else
            SettingsCard {
                SettingsRow(title: pictureTitle, desc: pictureNote) {
                    Toggle("", isOn: $suggestPicture).labelsHidden().toggleStyle(.switch).disabled(FillInManaged.blocked)
                }
                if suggestPicture && !WindowPictureReader.allowed {
                    SettingsRow(desc: Text("Needs permission to see the window")) {
                        Button("Open System Settings") { WindowPictureReader.openSettings() }
                            .buttonStyle(.borderedProminent)
                    }
                }
            }
            #endif

            SettingsCard {
                SettingsRow(title: "Suggest by Keywords", desc: Text("A cutling comes first when you type words it is about. The words stay on this device.")) {
                    Toggle("", isOn: $suggestByWords).labelsHidden().toggleStyle(.switch)
                }
            }

            if FillInNameModel.available {
                SettingsCard {
                    SettingsRow(title: "Find Names with Apple Intelligence", desc: Text("Runs on this Mac. Nothing is sent to Apple or used to train a model.")) {
                        Toggle("", isOn: $findNames).labelsHidden().toggleStyle(.switch)
                    }
                }
            }

            SettingsCard {
                SettingsRow(title: "Never Read", desc: neverNote) {
                    Button("Add App…") { addNeverReadApp() }
                }
                ForEach(FillInNeverRead.managed, id: \.self) { bundleID in
                    SettingsRow(title: LocalizedStringKey(FillInNeverRead.name(bundleID))) { Image(systemName: "lock.fill").foregroundStyle(.secondary) }
                }
                ForEach(neverRead, id: \.self) { bundleID in
                    SettingsRow(title: LocalizedStringKey(FillInNeverRead.name(bundleID))) {
                        Button { neverRead.removeAll { $0 == bundleID }; FillInNeverRead.list = neverRead } label: { Image(systemName: "minus.circle") }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remove \(FillInNeverRead.name(bundleID))")
                    }
                }
            }

            SettingsCard {
                SettingsRow(title: "Fill from Copied Text") {
                    Toggle("", isOn: Binding(get: { suggestCopied }, set: {
                        suggestCopied = $0
                        FillInDefaults.store.set($0, forKey: FillInSuggestSettings.copiedKey)
                    })).labelsHidden().toggleStyle(.switch)
                }
                .onChange(of: captureClipboardHistory) { _, _ in suggestCopied = FillInSuggestSettings.copied }
            }

            SettingsCard {
                SettingsRow(title: "When saving images", desc: Text("Where Save as File puts an image cutling.")) {
                    Picker("", selection: choice) {
                        Text("Ask each time").tag(Choice.ask)
                        if let folderName {
                            Label(folderName, systemImage: "folder").tag(Choice.folder)
                        }
                        Divider()
                        Text("Change Folder…").tag(Choice.change)
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .help(ImageSaveService.shared.savedFolderURL?.path ?? "")
                }
            }
        }
    }
}

// MARK: iCloud

private struct SyncSettingsPane: View {
    @EnvironmentObject private var store: CutlingStore
    @AppStorage("iCloudSyncEnabled") private var iCloudSyncEnabled = false

    var body: some View {
        SettingsPane {
            SettingsCard {
                SettingsRow(tile: ("icloud.fill", Color(nsColor: .systemBlue)), title: "iCloud Sync",
                            desc: Text("Saved cutlings sync across your devices. Clipboard history stays on this Mac.")) {
                    Toggle("", isOn: $iCloudSyncEnabled).labelsHidden().toggleStyle(.switch)
                }
                .onChange(of: iCloudSyncEnabled) { _, enabled in
                    if enabled { store.startCloudSyncIfNeeded() } else { store.stopCloudSync() }
                }
                if iCloudSyncEnabled {
                    SettingsRow(title: "Status") {
                        HStack(spacing: 6) {
                            if store.isSyncing {
                                ProgressView().controlSize(.small)
                                Text("Syncing…")
                            } else {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(MacDesign.Palette.ok)
                                Text("Up to date")
                            }
                        }
                        .font(.system(size: 13)).foregroundStyle(MacPickerStyle.Palette.secondary)
                    }
                }
            }
        }
    }
}

// MARK: Storage

private struct DiskUsageBreakdown: Sendable {
    var saved: Int64 = 0
    var history: Int64 = 0
    var deleted: Int64 = 0
    var orphaned: Int64 = 0
    var total: Int64 { saved + history + deleted + orphaned }
    nonisolated init() {}
}

private struct StorageSettingsPane: View {
    @EnvironmentObject private var store: CutlingStore
    @Environment(\.openWindow) private var openWindow
    @State private var usage = DiskUsageBreakdown()
    @State private var clearArmed = false
    @State private var disarm: Task<Void, Never>?

    private typealias Seg = (name: LocalizedStringKey, bytes: Int64, color: Color)
    private var segments: [Seg] {
        [("Saved cutlings", usage.saved, MacPickerStyle.Palette.accent), ("Clipboard history", usage.history, MacDesign.Palette.segHistory),
         ("Recently deleted", usage.deleted, MacDesign.Palette.segDeleted), ("Orphaned files", usage.orphaned, MacDesign.Palette.segOther)]
    }

    var body: some View {
        SettingsPane {
            SettingsCard(header: "Saved Cutlings") {
                SettingsRow(title: "Text") { value("\(store.textCutlingsCount) / \(CutlingStore.maxTextCutlings)") }
                SettingsRow(title: "Images") { value("\(store.imageCutlingsCount) / \(CutlingStore.maxImageCutlings)") }
                SettingsRow(title: "Total") { value("\(store.cutlings.count) / \(CutlingStore.maxTotalCutlings)") }
            }

            SettingsCard(header: "Clipboard History") {
                SettingsRow(title: "Entries") {
                    HStack(spacing: 10) {
                        value("\(store.historyCutlings.count) / \(CutlingStore.maxHistoryCutlings)")
                        // The first click arms it: the system's red default button asks once more.
                        Group {
                            if clearArmed {
                                Button("Clear History?", role: .destructive) { clear() }.buttonStyle(.borderedProminent).tint(.red)
                            } else {
                                Button("Clear History", role: .destructive) { clear() }
                            }
                        }
                        .disabled(store.historyCutlings.isEmpty)
                    }
                }
            }

            SettingsCard(header: "Image Storage on Disk", headerValue: usage.total > 0 ? format(usage.total) : nil) {
                VStack(alignment: .leading, spacing: 10) {
                    bar
                    if usage.total == 0 {
                        Text("No images stored").font(.system(size: 11.5)).foregroundStyle(MacPickerStyle.Palette.secondary)
                    } else {
                        legend
                    }
                    Text("Recently deleted images are kept until they leave Recently Deleted.")
                        .font(.system(size: 11.5)).foregroundStyle(MacPickerStyle.Palette.secondary)
                }
                .padding(.horizontal, Pane.rowPadX).padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                if usage.orphaned > 0 {
                    SettingsRow(title: "Orphaned files") {
                        HStack(spacing: 10) {
                            value(format(usage.orphaned))
                            Button("Clean Up Orphaned Files") { Task { await cleanOrphans(); await refresh() } }
                        }
                    }
                }
            }

            SettingsCard {
                SettingsRow(tile: ("trash.fill", Color(nsColor: .systemRed)), title: "Recently Deleted") {
                    HStack(spacing: 10) {
                        value("\(store.recentlyDeleted.count)")
                        Button("Open") {
                            AppActivationManager.shared.showWindow { openWindow(id: RecentlyDeletedWindow.id) }
                        }
                    }
                }
            }
        }
        .task { await refresh() }
        .onDisappear { disarm?.cancel(); clearArmed = false }
    }

    private func value(_ text: String) -> some View {
        Text(verbatim: text).font(.system(size: 13).monospacedDigit()).foregroundStyle(MacPickerStyle.Palette.secondary)
    }

    /// The first click arms Clear History, the second clears; it disarms after four seconds.
    private func clear() {
        if clearArmed {
            disarm?.cancel()
            clearArmed = false
            store.clearHistory()
            Task { await refresh() }
        } else {
            clearArmed = true
            disarm = Task {
                try? await Task.sleep(for: .seconds(4))
                if !Task.isCancelled { clearArmed = false }
            }
        }
    }

    private var bar: some View {
        let visible = segments.filter { $0.bytes > 0 }
        return GeometryReader { proxy in
            let gaps = CGFloat(max(visible.count - 1, 0)) * 2
            HStack(spacing: 2) {
                ForEach(Array(visible.enumerated()), id: \.offset) { _, seg in
                    RoundedRectangle(cornerRadius: 2, style: .continuous).fill(seg.color)
                        .frame(width: max(6, (proxy.size.width - gaps) * CGFloat(seg.bytes) / CGFloat(max(usage.total, 1))))
                }
                if visible.isEmpty { Spacer(minLength: 0) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 18)
        .background(MacDesign.Palette.well, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }

    private var legend: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 170), spacing: 14, alignment: .leading)], alignment: .leading, spacing: 4) {
            ForEach(Array(segments.filter { $0.bytes > 0 }.enumerated()), id: \.offset) { _, seg in
                HStack(spacing: 5) {
                    Circle().fill(seg.color).frame(width: 8, height: 8)
                    Text(seg.name).lineLimit(1)
                    Text(verbatim: format(seg.bytes)).foregroundStyle(MacPickerStyle.Palette.secondary).lineLimit(1)
                }
                .font(.system(size: 11.5))
            }
        }
    }

    private func format(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    private func refresh() async {
        let savedIDs = Set(store.cutlings.compactMap { $0.kind == .image ? $0.id : nil })
        let historyIDs = Set(store.historyCutlings.compactMap { $0.kind == .image ? $0.id : nil })
        let deletedIDs = Set(store.recentlyDeleted.compactMap { $0.cutling.kind == .image ? $0.cutling.id : nil })
        usage = await Self.measure(directory: store.imagesDirectory, savedIDs: savedIDs, historyIDs: historyIDs, deletedIDs: deletedIDs)
    }

    private func cleanOrphans() async {
        let savedIDs = Set(store.cutlings.compactMap { $0.kind == .image ? $0.id : nil })
        let historyIDs = Set(store.historyCutlings.compactMap { $0.kind == .image ? $0.id : nil })
        let deletedIDs = Set(store.recentlyDeleted.compactMap { $0.cutling.kind == .image ? $0.cutling.id : nil })
        let dir = store.imagesDirectory
        await Task.detached {
            let fm = FileManager.default
            guard let enumerator = fm.enumerator(at: dir,
                                                includingPropertiesForKeys: nil,
                                                options: [.skipsHiddenFiles]) else { return }
            while let obj = enumerator.nextObject() {
                guard let url = obj as? URL else { continue }
                let stem = url.deletingPathExtension().lastPathComponent
                guard let uuid = UUID(uuidString: stem) else {
                    try? fm.removeItem(at: url)
                    continue
                }
                if !savedIDs.contains(uuid) && !historyIDs.contains(uuid) && !deletedIDs.contains(uuid) {
                    try? fm.removeItem(at: url)
                }
            }
        }.value
    }

    nonisolated private static func measure(
        directory: URL,
        savedIDs: Set<UUID>,
        historyIDs: Set<UUID>,
        deletedIDs: Set<UUID>
    ) async -> DiskUsageBreakdown {
        await Task.detached {
            let fm = FileManager.default
            guard let enumerator = fm.enumerator(at: directory,
                                                includingPropertiesForKeys: [.fileSizeKey],
                                                options: [.skipsHiddenFiles]) else { return DiskUsageBreakdown() }
            var result = DiskUsageBreakdown()
            while let obj = enumerator.nextObject() {
                guard let url = obj as? URL else { continue }
                let size = Int64((try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
                let stem = url.deletingPathExtension().lastPathComponent
                guard let uuid = UUID(uuidString: stem) else {
                    result.orphaned += size
                    continue
                }
                if savedIDs.contains(uuid) {
                    result.saved += size
                } else if historyIDs.contains(uuid) {
                    result.history += size
                } else if deletedIDs.contains(uuid) {
                    result.deleted += size
                } else {
                    result.orphaned += size
                }
            }
            return result
        }.value
    }
}
#endif
