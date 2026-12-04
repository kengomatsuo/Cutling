//
//  SetupPages.swift
//  Cutling
//
//  The setup guide's closing pages, What You Can Do, Sync Across Devices and You're All Set, as redesigned in
//  docs/plans/release-2.0/keyboard-setup.md (REL-68): three ways to add a cutling, one honest sync switch, and what is on.
//  They take the guide's one page layout (AppleSheetPage), so they match the pages before them.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI

/// Inside the guide's navigation stack the bar sits above the title, so pages start close to it.
let setupPageTopPadding: CGFloat = 8

// MARK: - What You Can Do

struct SetupWhatYouCanDoPage: View {
    /// Whether the keyboard is on as the page opens; with the try skipped, Switch to Cutling leads the rows.
    @State private var leadsWithSwitch: Bool
    let onContinue: () -> Void

    init(keyboardAdded: Bool, onContinue: @escaping () -> Void) {
        // Decided as the page opens and left alone: a row that appeared later would move the ones under it.
        _leadsWithSwitch = State(initialValue: keyboardAdded && !UserDefaults.standard.bool(forKey: "setupTypedOnce"))
        self.onContinue = onContinue
    }

    var body: some View {
        AppleSheetPage(title: "What You Can Do", topPadding: setupPageTopPadding, buttonTitle: "Continue",
                       buttonID: "continueButton", scrollID: "howToUsePage", action: onContinue) {
            VStack(alignment: .leading, spacing: 22) {
                if leadsWithSwitch {
                    AppleSheetRowView(row: AppleSheetRow(symbol: "globe", title: "Switch to Cutling",
                                                         detail: "Touch and hold the globe key on your keyboard, then choose Cutling."))
                }
                AppleSheetRows(rows: [
                    AppleSheetRow(symbol: "square.and.arrow.up", title: "Save from Anywhere",
                                  detail: "Share text, links or images to Cutling from any app."),
                    AppleSheetRow(symbol: "doc.on.clipboard", title: "Add from Clipboard",
                                  detail: "Copy any text, then in the Cutling keyboard tap the add key next to delete and choose Add from Clipboard to save it as a new cutling"),
                    AppleSheetRow(symbol: UIImage(systemName: "siri") == nil ? "mic.fill" : "siri", title: "Ask Siri",
                                  detail: "Say \(ShortcutTeaching.phrase(ShortcutTeaching.hero, cutlingName: nil)) to save what you copied. For more, tap \(Image(systemName: "keyboard")) in Cutling, then Shortcuts."),
                ])
                // The row shape of the list above, for the warning.
                HStack(alignment: .top, spacing: 11) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.orange)
                        .frame(width: 48)
                        .accessibilityHidden(true)
                    Text("**Not for sensitive data.** Avoid storing passwords, card numbers, private keys or tokens.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

// MARK: - Sync Across Devices

struct SetupICloudPage: View {
    let onContinue: () -> Void
    @AppStorage("iCloudSyncEnabled") private var iCloudSyncEnabled = false
    /// Read as the page opens: a person who signs in to iCloud meanwhile sees the line change on the next appearance.
    @State private var hasICloudAccount = FileManager.default.ubiquityIdentityToken != nil

    var body: some View {
        AppleSheetPage(title: "Sync Across Devices", topPadding: setupPageTopPadding, buttonTitle: "Continue",
                       buttonID: "continueButton", action: onContinue) {
            // AppleSheetRowView's shape, with the switch at the label's trailing edge.
            HStack(alignment: .top, spacing: 11) {
                Image(systemName: "icloud")
                    .font(.system(size: 34))
                    .foregroundStyle(.tint)
                    .frame(width: 48)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Toggle(isOn: $iCloudSyncEnabled) {
                        Text("iCloud Sync").font(.headline)
                    }
                    .padding(.bottom, 2)
                    .onChange(of: iCloudSyncEnabled) { _, enabled in
                        UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.set(enabled, forKey: "iCloudSyncEnabled")
                    }
                    Text("iCloud keeps your cutlings up to date on every device signed in to your Apple Account.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(hasICloudAccount ? "Off: cutlings stay on this device." : "Sign in to iCloud in Settings to sync.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.top, 8)
                }
            }
        }
    }
}

// MARK: - You're All Set

/// What is on, read live from the same facts the keyboard manager shows.
struct SetupStatusList: View {
    let keyboardAdded: Bool
    let fullAccess: Bool
    @AppStorage("iCloudSyncEnabled") private var iCloudSyncEnabled = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if keyboardAdded {
                row(symbol: "keyboard", label: "Keyboard Added") {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 20)).foregroundStyle(.green)
                }
                separator
            }
            row(symbol: "icloud", label: "iCloud Sync") { value(iCloudSyncEnabled) }
            // The keyboard is off after Set Up Later, so there is no Full Access to list.
            if keyboardAdded {
                separator
                row(symbol: "lock.shield", label: "Full Access", note: "Optional") { value(fullAccess) }
            }
        }
    }

    /// On, or Off in the same grey word: Full Access off is no warning.
    private func value(_ on: Bool) -> some View {
        Text(on ? "On" : "Off").foregroundStyle(.secondary)
    }

    private var separator: some View {
        Divider().padding(.leading, 59)
    }

    private func row<Value: View>(symbol: String, label: LocalizedStringKey, note: LocalizedStringKey? = nil,
                                  @ViewBuilder value: () -> Value) -> some View {
        HStack(spacing: 11) {
            Image(systemName: symbol)
                .font(.system(size: 22))
                .foregroundStyle(.tint)
                .frame(width: 48)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                if let note { Text(note).font(.footnote).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 8)
            value()
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }
}

struct SetupDonePage: View {
    var canFinish = true
    /// Read as the page opens and each second after (the guide polls): the keyboard removed in Settings meanwhile shows.
    let status: KeyboardStatus
    let onFinish: () -> Void

    var body: some View {
        AppleSheetPage(title: status.keyboardAdded ? "You're All Set!" : "Ready to Save", topPadding: setupPageTopPadding,
                       buttonTitle: "Get Started", buttonEnabled: canFinish, buttonID: "continueButton", action: onFinish) {
            VStack(alignment: .leading, spacing: 26) {
                if status.keyboardAdded {
                    SetupStatusList(keyboardAdded: true, fullAccess: status.fullAccess)
                    AppleSheetRowView(row: AppleSheetRow(symbol: "globe", title: "Switch to Cutling",
                                                         detail: "Touch and hold the globe key on your keyboard, then choose Cutling."))
                } else {
                    HStack(alignment: .top, spacing: 11) {
                        Image(systemName: "keyboard")
                            .font(.system(size: 34))
                            .foregroundStyle(Color.secondary)
                            .frame(width: 48)
                            .accessibilityHidden(true)
                        Text("Save what you type over and over now. To type it in any app, tap \(Image(systemName: "keyboard")) in Cutling, then Keyboard Setup Guide.")
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    SetupStatusList(keyboardAdded: false, fullAccess: false)
                }
            }
        }
    }
}
#endif
