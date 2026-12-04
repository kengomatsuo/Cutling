//
//  ShortcutsPage.swift
//  Cutling
//
//  The Shortcuts page (REL-66), pushed from Keyboard settings: Add from Clipboard taught first with the phrase Siri
//  accepts, the ways to run it, the other nine shortcuts, and Apple's own link to the Shortcuts app. The Action Button
//  guide opens from it. Built from AppleSheetPage; the words and numbers are docs/plans/release-2.0/shortcuts-teaching.md.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import AppIntents
import SwiftUI
import UIKit

/// An SF Symbol that exists on the running iOS, else the fallback (the Siri mark is newer than iOS 17.0).
private func availableSymbol(_ name: String, fallback: String) -> String {
    UIImage(systemName: name) == nil ? fallback : name
}

enum ShortcutsDebug {
    #if DEBUG
    static var mock: String? { UserDefaults.standard.string(forKey: "SHORTCUTS_MOCK") }
    static var actionButton: Bool? {
        UserDefaults.standard.string(forKey: "ACTION_BUTTON").map { $0 == "yes" }
    }
    #else
    static var mock: String? { nil }
    static var actionButton: Bool? { nil }
    #endif
}

struct ShortcutsPage: View {
    @State private var dismiss = StableDismiss()
    @Environment(\.scenePhase) private var scenePhase
    /// What the page shows is decided when it appears and does not change while it is open.
    @State private var firstCutlingName: String?
    @State private var showsActionButton = ShortcutsDebug.actionButton ?? ScreenFillSetup.hasActionButton
    @State private var shortcutsInstalled = ShortcutsDebug.mock == "missing" ? false
        : UIApplication.shared.canOpenURL(URL(string: "shortcuts://")!)
    @State private var runCount = ShortcutsDebug.mock == "ran" ? 1 : ShortcutTeaching.addFromClipboardRunCount()

    init(firstCutlingName: String?) {
        _firstCutlingName = State(initialValue: firstCutlingName)
    }

    private var heroPhrase: String { ShortcutTeaching.phrase(ShortcutTeaching.hero, cutlingName: nil) }

    var body: some View {
        AppleSheetPage(title: "Shortcuts", subtitle: "Nothing to set up.", topPadding: setupPageTopPadding,
                       buttonTitle: "Done", buttonID: "shortcutsDone", scrollID: "shortcutsPage", action: { dismiss() }) {
            VStack(alignment: .leading, spacing: 0) {
                ShortcutHeroCard(phrase: heroPhrase, ran: ShortcutTeaching.heroRan(runCount: runCount))
                waysToRun
                moreShortcuts
                linkBlock
            }
        }
        .readsDismiss(into: dismiss)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, ShortcutsDebug.mock == nil { runCount = ShortcutTeaching.addFromClipboardRunCount() }
        }
    }

    private func header(_ title: LocalizedStringKey, top: CGFloat = 28, bottom: CGFloat = 14) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.top, top)
            .padding(.bottom, bottom)
            .accessibilityAddTraits(.isHeader)
    }

    private var waysToRun: some View {
        VStack(alignment: .leading, spacing: 0) {
            header("Ways to run it")
            VStack(alignment: .leading, spacing: 22) {
                AppleSheetRowView(row: AppleSheetRow(symbol: availableSymbol("siri", fallback: "mic.fill"),
                                                     title: "Ask Siri", detail: "Say the words above."))
                AppleSheetRowView(row: AppleSheetRow(
                    symbol: "magnifyingglass", title: "Search",
                    detail: "Swipe down on the Home Screen, type Cutling, then tap Add from Clipboard."))
                if showsActionButton {
                    VStack(alignment: .leading, spacing: 0) {
                        AppleSheetRowView(row: AppleSheetRow(
                            symbol: availableSymbol("button.programmable", fallback: "circle.circle.fill"),
                            title: "Action Button", detail: "Press and hold it to save what you copied."))
                        NavigationLink {
                            ActionButtonGuidePage()
                        } label: {
                            Text("Set It Up")
                                .font(.subheadline)
                                .foregroundStyle(.tint)
                                .frame(minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        .padding(.leading, 59)
                        .padding(.top, 6)
                        .accessibilityIdentifier("actionButtonSetUp")
                    }
                }
            }
        }
    }

    private var moreShortcuts: some View {
        VStack(alignment: .leading, spacing: 0) {
            header("More shortcuts")
            ForEach(ShortcutTeaching.groups, id: \.header) { group in
                let rows = group.entries.filter { !$0.needsCutling || firstCutlingName != nil }
                if !rows.isEmpty {
                    Text(LocalizedStringKey(group.header))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.top, 18)
                        .padding(.bottom, 4)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(Array(rows.enumerated()), id: \.element.id) { index, entry in
                        ShortcutListRow(entry: entry, phrase: ShortcutTeaching.phrase(entry, cutlingName: firstCutlingName))
                        if index < rows.count - 1 {
                            Divider().padding(.leading, 40)
                        }
                    }
                }
            }
        }
    }

    private var linkBlock: some View {
        VStack(alignment: .leading, spacing: 12) {
            if shortcutsInstalled {
                Text("In the Shortcuts app, each of these is a tile to run, add to your Home Screen or build on.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ShortcutsLink().shortcutsLinkStyle(.automatic)
            } else {
                Text("Apple’s Shortcuts app isn’t installed.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Link("Get Shortcuts", destination: URL(string: "https://apps.apple.com/app/shortcuts/id915249334")!)
                    .font(.body)
                    .foregroundStyle(.tint)
            }
        }
        .padding(.top, 28)
    }
}

/// Add from Clipboard, taught first: its name, the phrase set large, what it does, and whether it has been run.
struct ShortcutHeroCard: View {
    let phrase: String
    let ran: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "doc.on.clipboard.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.brandGreen, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Add from Clipboard").font(.headline)
                    Text("Start with this one").font(.footnote).foregroundStyle(.secondary)
                }
            }
            Text(verbatim: phrase)
                .font(.title2.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 16)
            Text("Copy something, then say this to Siri. Cutling opens with it, ready to save.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
            Rectangle().fill(Color(.separator)).frame(height: 0.5).padding(.top, 16)
            HStack(spacing: 6) {
                Image(systemName: ran ? "checkmark.circle.fill" : "circle").font(.system(size: 17))
                Text(ran ? "You ran it. You’re set." : "Not tried yet")
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(ran ? Color(.systemGreen) : Color.secondary)
            .padding(.top, 12)
            .accessibilityIdentifier("shortcutHeroState")
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// One of the other nine: the shortcut's symbol and `shortTitle`, then the first phrase Siri accepts.
struct ShortcutListRow: View {
    let entry: ShortcutTeaching.Entry
    let phrase: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: entry.symbol)
                .font(.system(size: 20))
                .foregroundStyle(.tint)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(LocalizedStringKey(entry.shortTitle)).font(.body)
                Text(verbatim: phrase).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}

/// Three steps to put Add from Clipboard on the Action button, and a line that notices it ran.
struct ActionButtonGuidePage: View {
    @State private var dismiss = StableDismiss()
    @Environment(\.scenePhase) private var scenePhase
    @State private var appearedAt = Date()
    @State private var ran = ShortcutsDebug.mock == "ran"

    var body: some View {
        AppleSheetPage(title: "Action Button", subtitle: "One press saves what you copied.",
                       topPadding: setupPageTopPadding, buttonTitle: "Done", buttonID: "actionButtonGuideDone",
                       scrollID: "actionButtonGuide", action: { dismiss() }) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    SetupStepLine(number: 1, text: "Open **Settings** and tap **Action Button**.")
                    SetupStepLine(number: 2, text: "Swipe to **Shortcut**.")
                    SetupStepLine(number: 3, text: "Tap **Choose a Shortcut**, search for **Cutling**, then tap **Add from Clipboard**.")
                }
                .padding(.top, 16)
                // Two lines of height in both states, so nothing below moves when the line changes.
                HStack(alignment: .top, spacing: 6) {
                    if ran { Image(systemName: "checkmark.circle.fill").font(.system(size: 17)) }
                    Text(ran ? "It ran. You’re set." : "Then copy some text and press and hold the Action button.")
                }
                .font(.subheadline.weight(ran ? .semibold : .regular))
                .foregroundStyle(ran ? Color(.systemGreen) : Color.secondary)
                .lineLimit(2, reservesSpace: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 16)
                .accessibilityIdentifier("actionButtonTryState")
            }
        }
        .readsDismiss(into: dismiss)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("actionButtonGuide")
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, ShortcutsDebug.mock == nil {
                ran = ShortcutTeaching.guideRan(lastRun: ShortcutTeaching.addFromClipboardLastRun(), appearedAt: appearedAt)
            }
        }
    }
}
#endif
