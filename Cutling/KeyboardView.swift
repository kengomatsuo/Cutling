//
//  KeyboardView.swift
//  Cutling
//
//  Created by Kenneth Johannes Fang on 18/02/26.
//
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//


import AppIntents
import SwiftUI
import TipKit

#if !os(macOS)

private let websiteBaseURL = "https://cutling.matsuokengo.com"

struct KeyboardView: View {
    /// Read through a box: on iOS 17 a pushed page changes the dismiss action and a body that read it never settled.
    @State private var dismiss = StableDismiss()
    @EnvironmentObject var store: CutlingStore
    @AppStorage("iCloudSyncEnabled") private var iCloudSyncEnabled = false
    /// Sticky dismissal for the Siri phrase tip — AppIntents doesn't remember
    /// that its close button was tapped.
    @AppStorage("hasDismissedSiriTip") private var hasDismissedSiriTip = false
    #if os(iOS)
    @State private var isKeyboardAdded = false
    @State private var hasFullAccess = false
    @State private var showSetupGuide = false
    @State private var pendingReplacementCount = 0
    /// The replacements the free limit stopped, waiting for the unlock sheet (they stay cached until saved).
    @State private var unlockWaiting: UnlockWaiting?
    @AppStorage(CutlingPasteboard.alwaysPlainKey, store: UserDefaults(suiteName: "group.com.matsuokengo.Cutling"))
    private var alwaysPastePlainText = false
    @State private var hasCachedReplacements = false
    @ObservedObject private var purchases = PurchaseManager.shared
    /// The unlock sheet, opened from Settings with nothing waiting.
    @State private var showUnlock = false

    private func refreshTextReplacements() {
        pendingReplacementCount = store.pendingTextReplacements.count
        let cached = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.array(forKey: TextReplacementImport.defaultsKey)
        hasCachedReplacements = !(cached ?? []).isEmpty
    }

    private var isKeyboardEnabled: Bool {
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        let keyboards = UserDefaults.standard.stringArray(forKey: "AppleKeyboards") ?? []
        return keyboards.contains(where: { $0.hasPrefix(bundleID) })
    }

    private var fullAccessEnabled: Bool {
        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.bool(forKey: "hasFullAccess") ?? false
    }

    private let inputTypeMatchTip = InputTypeMatchTip()
    #endif

    #if os(iOS)
    /// Marks the tip eligible once the user owns at least one cutling that
    /// the input-type detector has tagged. Until then the tip would have
    /// no concrete snippet to point at and the explanation lands flat.
    private func syncInputTypeTipParameter() {
        let anyTagged = store.cutlings.contains {
            $0.inputTypeTriggers?.isEmpty == false
        }
        InputTypeMatchTip.hasTaggedCutling = anyTagged
    }
    #endif

    #if os(iOS)
    /// The purchase, as the Mac's General settings carry it (MacUnlockSettingsSection): how many free cutlings are used,
    /// Unlock and Restore Purchases for anyone at any count, or the thanks once unlocked.
    @ViewBuilder private var unlockSection: some View {
        Section {
            if purchases.isUnlocked {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Cutling Unlocked")
                        Text(purchases.boughtEarly
                             ? "You bought Cutling before it went free, so it stays unlocked. Thank you."
                             : "Unlocked on iPhone, iPad and Mac with this Apple Account.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(Color.brandGreen)
                }
            } else {
                LabeledContent {
                    Text("\(min(store.countedCount, Unlock.freeLimit)) of \(Unlock.freeLimit)").monospacedDigit()
                } label: {
                    Label("Free Cutlings", systemImage: "square.stack.3d.up")
                }
                Button {
                    showUnlock = true
                } label: {
                    Label("Unlock Cutling", systemImage: "lock.open")
                }
                .accessibilityIdentifier("settingsUnlock")
                Button {
                    Task { await purchases.restore() }
                } label: {
                    HStack {
                        Label(purchases.isRestoring ? "Restoring…" : "Restore Purchases", systemImage: "arrow.clockwise")
                        if purchases.isRestoring {
                            Spacer()
                            ProgressView()
                        }
                    }
                }
                .disabled(purchases.isRestoring || purchases.isPurchasing)
                .accessibilityIdentifier("settingsRestore")
            }
        } footer: {
            if !purchases.isUnlocked {
                Text("One purchase unlocks Cutling on iPhone, iPad and Mac.")
            }
        }
    }
    #endif

    private static func localizedWebURL(path: String) -> URL {
        var code = Locale.preferredLanguages.first?.lowercased() ?? "en-us"
        if code.hasPrefix("nb") { code = "no" }
        let prefix = (code == "en-us" || code == "en") ? "" : "/\(code)"
        return URL(string: "\(websiteBaseURL)\(prefix)/\(path)/")!
    }

    var body: some View { page.readsDismiss(into: dismiss) }

    @ViewBuilder private var page: some View {
        NavigationStack {
            Form {
                #if os(iOS)
                #if DEBUG
                Section("Keyboard Setup") {
                    HStack {
                        Label("Keyboard Added", systemImage: "keyboard")
                        Spacer()
                        Image(systemName: isKeyboardAdded ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(isKeyboardAdded ? .green : .secondary)
                    }
                    HStack {
                        Label("Full Access", systemImage: "lock.open")
                        Spacer()
                        Image(systemName: hasFullAccess ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(hasFullAccess ? .green : .secondary)
                    }

                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Label("Open Settings to Enable", systemImage: "arrow.up.forward.square")
                    }

                    Button {
                        showSetupGuide = true
                    } label: {
                        Label("Keyboard Setup Guide", systemImage: "book.pages")
                    }
                    .accessibilityIdentifier("keyboardSetupGuide")
                }
                #else
                if !isKeyboardAdded || !hasFullAccess {
                    Section("Keyboard Setup") {
                        HStack {
                            Label("Keyboard Added", systemImage: "keyboard")
                            Spacer()
                            Image(systemName: isKeyboardAdded ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundStyle(isKeyboardAdded ? .green : .secondary)
                        }
                        HStack {
                            Label("Full Access", systemImage: "lock.open")
                            Spacer()
                            Image(systemName: hasFullAccess ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundStyle(hasFullAccess ? .green : .secondary)
                        }

                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Label("Open Settings to Enable", systemImage: "arrow.up.forward.square")
                        }

                        Button {
                            showSetupGuide = true
                        } label: {
                            Label("Keyboard Setup Guide", systemImage: "book.pages")
                        }
                        .accessibilityIdentifier("keyboardSetupGuide")
                    }
                }
                #endif
                #endif

                #if os(iOS)
                unlockSection

                TipView(inputTypeMatchTip)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                #endif

                Section {
                    ForEach(InputTypeCategory.allCases) { category in
                        NavigationLink {
                            InputTypeCutlingPicker(category: category)
                                .environmentObject(store)
                        } label: {
                            HStack {
                                Label(category.displayName, systemImage: category.icon)
                                Spacer()
                                let count = store.cutlings.filter { cutling in
                                    guard let triggers = cutling.inputTypeTriggers else { return false }
                                    return !Set(triggers).isDisjoint(with: category.triggerKeys)
                                }.count
                                if count > 0 {
                                    Text("\(count)")
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                } header: {
                    Text("Input Type Suggestions")
                } footer: {
                    Text("Assign cutlings to input types so they appear at the top of the keyboard when you focus a matching text field.")
                }

                #if os(iOS)
                Section {
                    NavigationLink {
                        FillInSuggestionsSettings()
                    } label: {
                        Label("Fill-In Suggestions", systemImage: "text.badge.plus")
                    }
                    .accessibilityIdentifier("fillInSuggestionsLink")
                }

                Section {
                    Button {
                        store.importTextReplacements()
                        refreshTextReplacements()
                        // What did not fit stays cached; the unlock sheet imports it.
                        if store.needsUnlock, pendingReplacementCount > 0 {
                            unlockWaiting = UnlockWaiting(icon: "character.cursor.ibeam", onUnlocked: {
                                store.importTextReplacements()
                                refreshTextReplacements()
                            })
                        }
                    } label: {
                        LabeledContent {
                            Text("\(pendingReplacementCount)")
                        } label: {
                            Label("Import", systemImage: "square.and.arrow.down")
                        }
                    }
                    .disabled(pendingReplacementCount == 0)
                } header: {
                    Text("Text Replacement")
                } footer: {
                    if !hasCachedReplacements {
                        Text("Switch to the Cutling keyboard once to find yours.")
                    }
                }
                .onAppear(perform: refreshTextReplacements)

                Section {
                    Toggle(isOn: $alwaysPastePlainText) {
                        Label("Always Paste Plain Text", systemImage: "textformat")
                    }
                } footer: {
                    Text("Formatted text keeps bold, italic and links when copied.")
                }
                #endif

                Section {
                    LabeledContent("Text Cutlings", value: "\(store.textCutlingsCount) / \(CutlingStore.maxTextCutlings)")
                    LabeledContent("Image Cutlings", value: "\(store.imageCutlingsCount) / \(CutlingStore.maxImageCutlings)")
                    LabeledContent("Max Text Length", value: String(localized: "\(CutlingStore.maxTextLength) chars"))
                } header: {
                    Text("Storage")
                }

                #if os(iOS)
                // Just the spoken-phrase suggestion, the way Apple's own
                // examples place it: one inline tip, no heading, no framing
                // section, no Shortcuts button competing with it.
                //
                // `isVisible` was `.constant(true)`, so the tip's own close
                // button set a binding that could never change and the tip
                // never went away. AppIntents doesn't persist the dismissal
                // for us, so it's backed by AppStorage here.
                if !hasDismissedSiriTip {
                    Section {
                        SiriTipView(
                            intent: AddFromClipboardIntent(),
                            isVisible: Binding(
                                get: { !hasDismissedSiriTip },
                                set: { hasDismissedSiriTip = !$0 }
                            )
                        )
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    }
                }
                #endif

                #if MAIN_APP
                #if os(iOS)
                Section {
                    if iCloudSyncEnabled {
                        HStack {
                            Label("iCloud Sync", systemImage: "icloud")
                            Spacer()
                            if store.isSyncing {
                                ProgressView()
                                    .controlSize(.small)
                                Text("Syncing…")
                                    .foregroundStyle(.secondary)
                            } else if store.syncProblem == .iCloudFull {
                                Image(systemName: "exclamationmark.icloud.fill")
                                    .foregroundStyle(.orange)
                                Text("iCloud Storage Full")
                                    .foregroundStyle(.secondary)
                            } else {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                Text("Up to date")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Button {
                            Task {
                                await store.syncManager?.fetchChanges()
                            }
                        } label: {
                            Label("Sync Now", systemImage: "arrow.clockwise")
                        }
                        .disabled(store.isSyncing)
                    } else {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Label("Turn On iCloud Sync", systemImage: "icloud")
                        }
                    }
                } header: {
                    Text("iCloud")
                } footer: {
                    if iCloudSyncEnabled, store.syncProblem == .iCloudFull {
                        // The sync engine holds the changes iCloud refused (HeldSaves.json) and offers them again.
                        Text("Your changes are kept on this device and sync once there’s room in iCloud.")
                    } else {
                        Text("Sync your cutlings across all your devices using iCloud.")
                    }
                }
                #endif
                #endif

                Section("About") {
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown")

                    #if os(iOS)
                    Button {
                        // Close this sheet, then run the walkthrough on the grid.
                        dismiss()
                        Task { @MainActor in
                            try? await Task.sleep(for: .seconds(0.45))
                            TutorialCoordinator.shared.start()
                        }
                    } label: {
                        Label("How to Use Cutling", systemImage: "questionmark.circle")
                    }
                    #endif

                    Link(destination: URL(string: "mailto:kenneth@matsuokengo.com")!) {
                        Label("Contact Support", systemImage: "envelope")
                    }

                    Link(destination: Self.localizedWebURL(path: "privacy")) {
                        Label("Privacy Policy", systemImage: "hand.raised")
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Keyboard")
            .accessibilityIdentifier("keyboardView")
            #if os(iOS)
            .unlockSheet($unlockWaiting)
            .sheet(isPresented: $showUnlock) { UnlockView() }
            // The unlock sheet speaks for itself while it is up.
            .purchaseNoticeAlert(purchases, enabled: !showUnlock && unlockWaiting == nil)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            #if os(iOS)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        if #available(iOS 26, *) {
                            Image(systemName: "xmark")
                        } else {
                            Text("Done")
                        }
                    }
                }
            }
            #endif
            #if os(iOS)
            .onAppear {
                isKeyboardAdded = isKeyboardEnabled
                hasFullAccess = fullAccessEnabled
                syncInputTypeTipParameter()
            }
            .onChange(of: store.cutlings.count) { _, _ in
                syncInputTypeTipParameter()
            }
            .sheet(isPresented: $showSetupGuide) {
                KeyboardSetupView()
            }
            #endif
        }
        #if os(macOS)
        .frame(minWidth: 360, idealWidth: 400, maxWidth: 400, minHeight: 250, idealHeight: 300)
        #endif
    }
}

struct StorageUsageRow: View {
    let title: LocalizedStringKey
    let icon: String
    let used: Int
    let limit: Int

    private var fraction: Double {
        guard limit > 0 else { return 0 }
        return min(1.0, Double(used) / Double(limit))
    }

    private var tint: Color {
        switch fraction {
        case ..<0.75: return .accentColor
        case ..<0.9: return .orange
        default: return .red
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(title, systemImage: icon)
                Spacer()
                Text("\(used) / \(limit)")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            ProgressView(value: fraction)
                .tint(tint)
        }
        .padding(.vertical, 2)
    }

    /// Sum sizes of regular files in the given directory. Returns 0 on error.
    static func diskUsage(in directory: URL) async -> Int64 {
        await Task.detached(priority: .utility) {
            computeDirectorySize(directory)
        }.value
    }

    nonisolated private static func computeDirectorySize(_ directory: URL) -> Int64 {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }
        var total: Int64 = 0
        for case let url as URL in enumerator {
            guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                  values.isRegularFile == true,
                  let size = values.fileSize else { continue }
            total += Int64(size)
        }
        return total
    }
}

#Preview {
    KeyboardView()
        .environmentObject(CutlingStore.shared)
    #if os(macOS)
    .frame(width: 400, height: 500)
    #endif
}

#endif

