//
//  ScreenFillSetup.swift
//  Cutling
//
//  Fill from the Screen, set up once (iphone-context picture 08): an app cannot take a screenshot of another app or put a
//  shortcut on a button, so this page names the three steps and adds Cutling's shared shortcut, "Cutling Fill" (Take
//  Screenshot, then Fill from Screenshot). Adding it is the yes to keeping what it finds in the keyboard for 10 minutes;
//  the page says so once, and the Offer Shared Values switch turns it off. Where the link cannot open (no link yet, or
//  iOS before 26, whose action is another one) the page names the two actions to add by hand.
//  Full account: docs/plans/iphone-context/README.md (IC5)
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI

struct ScreenFillSetup: View {
    /// The shortcut the owner publishes from Shortcuts (Share, Copy iCloud Link). nil until then: the page names the actions.
    static let shortcutLink: URL? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var byHand = false
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    /// The Action button came with iPhone 15 Pro (iPhone16,1) and every iPhone since; an iPhone 15, 14 or SE has only Back
    /// Tap. iOS offers no way to ask, so the model identifier says (the simulator names the device it stands for).
    static let hasActionButton: Bool = {
        var id = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? ""
        if id.isEmpty {
            var info = utsname()
            uname(&info)
            id = withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        }
        guard id.hasPrefix("iPhone"), let major = Int(id.dropFirst(6).prefix { $0.isNumber }) else { return false }
        return major >= 16
    }()

    var body: some View {
        AppleSheetPage(title: "Fill from the Screen", subtitle: "One press reads the chat you’re in.", topPadding: 8,
                       buttonTitle: "Add Shortcut", buttonID: "addShortcutButton", action: add) {
            VStack(alignment: .leading, spacing: 16) {
                SetupStepLine(number: 1, text: "Add the shortcut.")
                // An iPad has no Action button or Back Tap: its one press is a Control Center control.
                SetupStepLine(number: 2, text: isPad ? "In Control Center, add it as a control."
                              : Self.hasActionButton ? "In Settings, choose it for the Action button or Back Tap."
                              : "In Settings, choose it for Back Tap.")
                SetupStepLine(number: 3, text: "In a chat, press. Then tap a cutling in the keyboard.")
                if byHand {
                    Text("In Shortcuts, add Take Screenshot, then Fill from Screenshot.")
                        .font(.subheadline.weight(.semibold))
                        .accessibilityIdentifier("screenFillByHand")
                }
                Text(isPad ? LocalizedStringKey("The screenshot is read on this iPad and isn’t saved. What’s found stays in the keyboard for 10 minutes.")
                           : LocalizedStringKey("The screenshot is read on this iPhone and isn’t saved. What’s found stays in the keyboard for 10 minutes."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 8)
            }
        } footer: {
            Button("Not Now") { dismiss() }
                .font(.subheadline)
                .accessibilityIdentifier("screenFillNotNow")
        }
    }

    private func add() {
        // The person's yes to keeping values for 10 minutes.
        FillInShared.setEnabled(true)
        if #available(iOS 26.0, *), let link = Self.shortcutLink {
            openURL(link) { opened in if !opened { showByHand() } }
        } else {
            showByHand()
        }
    }

    private func showByHand() {
        withAnimation { byHand = true }
        if let shortcuts = URL(string: "shortcuts://create-shortcut") { openURL(shortcuts) }
    }
}
#endif
