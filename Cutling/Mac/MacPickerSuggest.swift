//
//  MacPickerSuggest.swift
//  Cutling: the Mac picker's smart fill-ins: the line under the text, a suggestion's row, and what reads when a fill-in opens.
//
//  Only the clock's dates and the copied text are read here; reading another app's window is SF4 and SF5.
//  Full account: docs/plans/smart-fill-ins/README.md
//

#if os(macOS)
import SwiftUI
import os
import AppKit

private typealias Style = MacPickerStyle

/// What was read, as the one line under the text. Every state is data (which app, which window), a state the person could not
/// otherwise see, or the control that fixes it; no state is a sentence.
enum FillInLine: Equatable {
    case from(app: String, detail: String?, glyph: String)
    case fromPicture(app: String)
    case nothingFound(app: String)
    case off
    case needsAccessibility
    case needsRecording
    case reopen
    case warming
    case reading(app: String)
    /// A Shortcut result is running.
    case running(shortcut: String)
    /// A Shortcut result gave no value; its blank waits to be typed.
    case shortcutFailed(shortcut: String, ShortcutRun)

    enum Link: Equatable { case settings, accessibility, screenRecording, reopen, automation, runAgain }

    var link: (title: String, action: Link)? {
        switch self {
        case .off, .from, .fromPicture, .nothingFound: (String(localized: "Cutling Settings…"), .settings)
        case .needsAccessibility: (String(localized: "Open System Settings"), .accessibility)
        case .needsRecording: (String(localized: "Open System Settings"), .screenRecording)
        case .reopen: (String(localized: "Reopen"), .reopen)
        case .shortcutFailed(_, .notAllowed): (String(localized: "Open System Settings"), .automation)
        case .shortcutFailed(_, .missing): nil
        case .shortcutFailed: (String(localized: "Run Again"), .runAgain)
        default: nil
        }
    }

    var symbol: String? {
        switch self {
        case .from(_, _, let glyph): glyph
        case .fromPicture: "viewfinder"
        case .nothingFound, .off: "square.dashed"
        case .needsAccessibility, .needsRecording: "exclamationmark.triangle.fill"
        case .reopen: "arrow.clockwise"
        case .warming, .reading, .running: nil
        case .shortcutFailed(_, .notAllowed): "exclamationmark.triangle.fill"
        case .shortcutFailed: "square.stack.3d.up.slash"
        }
    }

    /// The words, with the app's name in bold as the mock sets it.
    var text: AttributedString {
        let (words, app): (String, String?) = switch self {
        case .from(let app, let detail, _): (String(localized: "From \(app)") + (detail.map { " · \($0)" } ?? ""), app)
        case .fromPicture(let app): (String(localized: "Read from a screenshot of \(app)"), app)
        case .nothingFound(let app): (String(localized: "Nothing found in \(app)"), app)
        case .off: (String(localized: "Filling from other windows is off"), nil)
        case .needsAccessibility: (String(localized: "Needs permission to read windows"), nil)
        case .needsRecording: (String(localized: "Needs permission to see the window"), nil)
        case .reopen: (String(localized: "On after Cutling reopens"), nil)
        case .warming: (String(localized: "Getting Apple’s text reader ready, about 2 minutes"), nil)
        case .reading(let app): (String(localized: "Reading \(app)…"), app)
        case .running(let name): (String(localized: "Running \(name)…"), name)
        case .shortcutFailed(let name, let outcome):
            switch outcome {
            case .timedOut: (String(localized: "\(name) took too long"), name)
            case .nothing: (String(localized: "\(name) returned nothing"), name)
            case .missing: (String(localized: "No shortcut named \(name) on this Mac"), name)
            case .notAllowed: (String(localized: "Needs permission to run shortcuts"), nil)
            default: (String(localized: "\(name) didn’t finish"), name)
            }
        }
        var out = AttributedString(words)
        if let app, let range = out.range(of: app) { out[range].font = .system(size: Style.Cap.font, weight: .semibold) }
        return out
    }
}

/// The line under the text: 26 pt high in every state, so the list under it never moves between them.
struct MacPickerFillInLine: View {
    let line: FillInLine
    let onLink: (FillInLine.Link) -> Void

    var body: some View {
        HStack(spacing: Style.Cap.gap) {
            Group {
                if let symbol = line.symbol {
                    Image(systemName: symbol).font(.system(size: Style.Cap.icon))
                } else {
                    ProgressView().controlSize(.small).scaleEffect(0.6)
                }
            }
            .frame(width: Style.Cap.icon, height: Style.Cap.icon)
            .foregroundStyle(Style.Palette.secondary)
            Text(line.text)
                .font(.system(size: Style.Cap.font))
                .foregroundStyle(Style.Palette.secondary)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 0)
            if let link = line.link {
                Button(link.title) { onLink(link.action) }
                    .buttonStyle(.plain)
                    .font(.system(size: Style.Cap.font, weight: .semibold))
                    .foregroundStyle(Style.Palette.accentText)
                    .fixedSize()
            }
        }
        .padding(.horizontal, Style.Cap.padX)
        .frame(height: Style.Cap.h)
        .padding(.top, Style.Cap.top)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(String(line.text.characters))
        .onChange(of: line) { _, new in
            AccessibilityNotification.Announcement(String(new.text.characters)).post()
        }
        .accessibilityIdentifier("fillInLine")
    }
}

/// A suggested value: its glyph on a disc, the value, and where it was found. Selected, it is the green row with the Return key cap.
struct MacPickerSuggestionRow: View {
    let suggestion: FillInSuggestion
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Style.Sug.gap) {
                Image(systemName: FillInSuggestions.symbol(suggestion))
                    .font(.system(size: Style.Sug.glyphIcon, weight: .semibold))
                    .foregroundStyle(selected ? Color.white : Style.Palette.accentText)
                    .frame(width: Style.Sug.glyph, height: Style.Sug.glyph)
                    .background(selected ? Style.Selection.badge : Style.Palette.pill, in: Circle())
                VStack(alignment: .leading, spacing: Style.Sug.lineGap) {
                    Text(verbatim: suggestion.value)
                        .font(.system(size: Style.Sug.title, weight: selected ? .medium : .regular))
                        .frame(height: Style.Sug.titleLine, alignment: .leading)
                    Text(verbatim: suggestion.detail)
                        .font(.system(size: Style.Sug.sub))
                        .foregroundStyle(selected ? Style.Selection.secondaryInk : Style.Palette.secondary)
                        .frame(height: Style.Sug.subLine, alignment: .leading)
                }
                .lineLimit(1)
                Spacer(minLength: 0)
                if selected {
                    Image(systemName: "return")
                        .font(.system(size: Style.Trailing.keycapGlyph, weight: .semibold))
                        .frame(width: Style.Trailing.keycap, height: Style.Trailing.keycap)
                        .background(Style.Palette.keycapOnAccent, in: RoundedRectangle(cornerRadius: Style.Trailing.keycapRadius, style: .continuous))
                }
            }
            .foregroundStyle(selected ? Color.white : Style.Palette.label)
            .padding(.horizontal, Style.Sug.padX)
            .frame(height: Style.Sug.h)
            .background(selected ? Style.Selection.fill : .clear, in: RoundedRectangle(cornerRadius: Style.Sug.radius, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(suggestion.value), \(suggestion.detail)")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Where the fill-in switches, flags and the saved fill-in live: the app's own defaults, except in a Debug snapshot run, which gets a fresh
/// domain of its own, so a capture or a probe never changes (or reads) the person's real preferences.
enum FillInDefaults {
    static let store: UserDefaults = {
        #if DEBUG
        if CutlingStore.isMacSnapshotMode {
            let name = "com.matsuokengo.Cutling.snapshot-prefs." + (UserDefaults.standard.string(forKey: "SNAPSHOT_STORE") ?? "")
            UserDefaults.standard.removePersistentDomain(forName: name)
            return UserDefaults(suiteName: name) ?? .standard
        }
        #endif
        return .standard
    }()
}

/// Where the copied-text switch stands: on its own once the person has set it, else with History, which already holds the clipboard.
enum FillInSuggestSettings {
    static let copiedKey = "suggestFromCopiedText"
    static var copied: Bool {
        let defaults = FillInDefaults.store
        return defaults.object(forKey: copiedKey) as? Bool ?? defaults.bool(forKey: "captureClipboardHistory")
    }
}

extension MacPickerModel {
    /// A fill-in opened on a cutling with a blank of a known kind: read the text the person copied, when that is on, and
    /// fill the blanks it is sure of. Nothing is read for a cutling without such a blank.
    func beginReading(_ cutling: Cutling) {
        guard fill?.isSmart == true else { return }
        FillInNameModel.prewarm()
        #if DIRECT_BUILD
        beginFrontReading()
        #else
        if let target = frontTarget { beginPictureReading(target, afterNoText: false) }
        #endif
        #if DEBUG
        if CutlingStore.isMacSnapshotMode { return }
        #endif
        guard FillInSuggestSettings.copied, let text = NSPasteboard.general.string(forType: .string), !text.isEmpty else { return }
        let id = cutling.id
        let own = FillInFinder.own(fromCutlingTexts: CutlingStore.shared.cutlings.filter { $0.kind == .text && $0.plainValue.count < 200 }.map(\.plainValue))
        Task { @MainActor in
            let found = await FillInFinder.find(in: text, route: .copied, own: own)
            guard fill?.cutling.id == id, !found.isEmpty else { return }
            applyFound(found, line: .from(app: String(localized: "Copied text"), detail: nil, glyph: "doc.on.clipboard"), prefill: true)
            startNameSearch(in: text, route: .copied, glyph: "doc.on.clipboard")
        }
    }

    /// Found values become rows. With `prefill` (text the app shared, read as the fill-in opens) a blank still empty and
    /// wanting a kind with one sure value takes it; a value that arrives later only adds rows and never touches a field.
    func applyFound(_ candidates: [FillInCandidate], line: FillInLine?, prefill: Bool) {
        guard var session = fill else { return }
        for candidate in candidates where !session.found.contains(candidate) { session.found.append(candidate) }
        for field in session.fields {
            let rows = FillInSuggestions.rows(for: field, candidates: session.found)
            if !rows.isEmpty { session.suggestions[field.key] = rows }
        }
        if prefill {
            for (key, value) in FillInFinder.fill(session.fields, with: session.found) where (session.values[key] ?? "").isEmpty {
                session.values[key] = value
                session.suggested.insert(key)
            }
        }
        if let line { session.line = line }
        fill = session
    }

    /// A Name blank that no recipient line answered asks the on-device model, where there is one. The answer only adds rows, late.
    func startNameSearch(in text: String, route: FillInCandidate.Route, glyph: String?) {
        guard let session = fill, FillInNameModel.enabled, FillInNameModel.available, !text.isEmpty,
              session.fields.contains(where: { $0.valueKind == .name }), !session.found.contains(where: { $0.kind == .name }) else { return }
        let id = session.cutling.id
        update { $0.findingName = true }
        Task { @MainActor in
            let names = await FillInNameModel.names(in: text)
            guard fill?.cutling.id == id else { return }
            update { $0.findingName = false }
            guard let names else { return }
            var rows: [FillInCandidate] = []
            for (value, quote) in [(names.addressed, String(localized: "Named in the text")), (names.sender, String(localized: "Sender"))] where !value.isEmpty && !rows.contains(where: { $0.value == value }) {
                rows.append(FillInCandidate(kind: .name, value: value, quote: quote, route: .structure, glyph: glyph))
            }
            if !rows.isEmpty { applyFound(rows, line: nil, prefill: false) }
        }
    }

    func openLine(_ link: FillInLine.Link) {
        switch link {
        case .settings: doors.openSettings()
        case .accessibility: PasteService.shared.openAccessibilitySettings()
        case .screenRecording: WindowPictureReader.openSettings()
        case .reopen: relaunchForRecording()
        case .automation: ShortcutRunner.openAutomationSettings()
        case .runAgain: runShortcuts(again: true)
        }
    }
}

/// A managed preference lets an administrator switch reading other windows off for a Mac: when `BlockFillFromOtherWindows` is forced
/// true (a configuration profile), no window is read or pictured, no question is asked and the Settings switches are off and disabled.
/// Without it the default is already off until the person says yes.
enum FillInManaged {
    static let key = "BlockFillFromOtherWindows"
    static var blocked: Bool { UserDefaults.standard.objectIsForced(forKey: key) && UserDefaults.standard.bool(forKey: key) }
}

/// The app that was in front, noted when the shortcut was pressed. Nothing of its window is read until a fill-in opens.
struct FrontTarget: Equatable, Sendable {
    let pid: pid_t
    let bundleID: String
    let name: String
}

/// Apps never read and never pictured, by bundle ID: the person's list in Settings, and these.
enum FillInNeverRead {
    /// What the list holds until the person changes it.
    static let defaults = ["com.apple.Passwords", "com.1password.1password", "com.apple.keychainaccess", "com.agilebits.onepassword7"]
    static let key = "fillInNeverRead"
    static var list: [String] {
        get { FillInDefaults.store.stringArray(forKey: key) ?? defaults }
        set { FillInDefaults.store.set(newValue, forKey: key) }
    }
    /// Bundle IDs an administrator forces through a configuration profile (`NeverReadBundleIDs`, an array of strings): always on the list,
    /// shown locked in Settings, and not removable by the person.
    static let managedKey = "NeverReadBundleIDs"
    static var managed: [String] {
        UserDefaults.standard.objectIsForced(forKey: managedKey) ? (UserDefaults.standard.stringArray(forKey: managedKey) ?? []) : []
    }
    static func contains(_ bundleID: String) -> Bool { list.contains(bundleID) || managed.contains(bundleID) }

    /// The app's name for the Settings row; the bundle ID when the app is not installed.
    static func name(_ bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return bundleID }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }
}

/// The cards that stand in the list's place: each question, and what macOS will say before its prompt.
enum FillInCard: Equatable {
    #if DIRECT_BUILD
    case offer, accessibilityNext
    #endif
    case pictureOffer(app: String), storeOffer, recordingNext
    /// Before macOS's question about Shortcuts Events, which closes the picker on a half-written reply.
    case shortcutsNext
}

/// A fill-in in progress, kept across macOS's prompt, System Settings and a relaunch: the system's dialog closes the picker.
/// Typed and accepted values only, and the app it was for; never text that was read. Restored by the next open within 10 minutes.
struct SavedFillIn: Codable {
    var cutlingID: UUID
    var step: Int
    var values: [String: String]
    var bundleID: String
    var pid: Int32
    var name: String
    var savedAt = Date()

    static let key = "savedFillIn"
    static let lifetime: TimeInterval = 10 * 60
    private static var defaults: UserDefaults? {
        #if DEBUG
        if CutlingStore.isMacSnapshotMode { return FillInDefaults.store }
        #endif
        return UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
    }

    static func load(now: Date = Date()) -> SavedFillIn? {
        guard let data = defaults?.data(forKey: key), let saved = try? JSONDecoder().decode(SavedFillIn.self, from: data) else { return nil }
        guard now.timeIntervalSince(saved.savedAt) < lifetime else { clear(); return nil }
        return saved
    }
    func save() { Self.defaults?.set(try? JSONEncoder().encode(self), forKey: Self.key) }
    static func clear() { defaults?.removeObject(forKey: key) }
}

struct MacPickerFillInCard: View {
    let card: FillInCard
    let onNotNow: () -> Void
    let onPrimary: () -> Void
    let onSettings: () -> Void

    private var symbol: String {
        switch card {
        #if DIRECT_BUILD
        case .offer: "text.viewfinder"
        case .accessibilityNext: "gearshape"
        #endif
        case .pictureOffer, .storeOffer: "viewfinder"
        case .recordingNext, .shortcutsNext: "gearshape"
        }
    }

    private var asksQuestion: Bool {
        switch card {
        #if DIRECT_BUILD
        case .offer: true
        case .accessibilityNext: false
        #endif
        case .pictureOffer, .storeOffer: true
        case .recordingNext, .shortcutsNext: false
        }
    }

    @ViewBuilder private var title: some View {
        switch card {
        #if DIRECT_BUILD
        case .offer: Text("Fill this reply from your other window?")
        case .accessibilityNext: Text("Next, macOS will ask you")
        #endif
        case .pictureOffer(let app): Text("Read \(app) from a screenshot?")
        case .storeOffer: Text("Fill this reply from your other window?")
        case .recordingNext, .shortcutsNext: Text("Next, macOS will ask you")
        }
    }

    @ViewBuilder private var body_: some View {
        switch card {
        #if DIRECT_BUILD
        case .offer:
            Text("When you open a reply with blanks to fill, Cutling reads the words in the window you were typing in, **on this Mac**, and puts in the names, dates and numbers it finds. Nothing it reads is saved or sent. Turn it off any time in Cutling Settings, under Fill from Other Windows.")
        case .accessibilityNext:
            Text("macOS will say Cutling wants to “control this computer”. That is macOS’s wording for any app that reads other windows. Cutling uses it only to read the window you were typing in and to paste. Turn Cutling on in Privacy & Security › Accessibility.")
        #endif
        case .pictureOffer(let app):
            Text("\(app) doesn’t let other apps read its words, so Cutling can use one screenshot of its window instead, read **on this Mac**, to list what it finds. The screenshot isn’t saved or sent. Turn it off any time in Cutling Settings, under Fill from Other Windows.")
        case .storeOffer:
            Text("When you open a reply with blanks to fill, Cutling takes one screenshot of the window you were typing in, reads the words in it **on this Mac**, and lists the names, dates and numbers it finds. The screenshot isn’t saved or sent. Turn it off any time in Cutling Settings, under Fill from a Screenshot of the Window.")
        case .recordingNext:
            Text("macOS warns about your whole screen. Cutling takes one screenshot, of the window you were typing in, and records no sound. Turn Cutling on in Privacy & Security › Screen & System Audio Recording. macOS will ask to reopen Cutling, and may ask again each month. The first read takes about 2 minutes while Apple’s on-device text reader gets ready.")
        case .shortcutsNext:
            Text("macOS will say Cutling wants to control “Shortcuts Events”. That is the part of macOS that runs shortcuts. Cutling uses it only to run the shortcuts your cutlings name, **on this Mac**, and type what they return.")
        }
    }

    /// The exception each question owes, and the way to the list it names.
    @ViewBuilder private var foot: some View {
        switch card {
        #if DIRECT_BUILD
        case .offer: footRow("Fields marked as passwords are never read.")
        case .pictureOffer: footRow("When Cutling can see a password field has the cursor, it takes no screenshot. Apps on your Never Read list are never captured.")
        #else
        case .pictureOffer: EmptyView()
        #endif
        case .storeOffer: footRow("Cutling can’t see password fields in a screenshot. Password managers and other apps on your Never Read list are never captured.")
        default: EmptyView()
        }
    }

    private func footRow(_ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Style.Cap.gap) {
            Label(text, systemImage: "lock.fill").labelStyle(.titleAndIcon).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button("Never Read…", action: onSettings)
                .buttonStyle(.plain)
                .foregroundStyle(Style.Palette.accentText)
                .lineLimit(1)
                .fixedSize()
                .layoutPriority(1)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Style.Offer.gap) {
            HStack(spacing: Style.Offer.gap) {
                Image(systemName: symbol)
                    .font(.system(size: Style.Offer.iconGlyph, weight: .semibold))
                    .foregroundStyle(Style.Palette.onAccent)
                    .frame(width: Style.Offer.icon, height: Style.Offer.icon)
                    .background(Style.Palette.accent, in: RoundedRectangle(cornerRadius: Style.Offer.iconRadius, style: .continuous))
                title.font(.system(size: Style.Offer.title, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
            }
            body_
                .font(.system(size: Style.Offer.body))
                .lineSpacing(Style.Offer.bodyLine - Style.Offer.body * 1.19)
                .fixedSize(horizontal: false, vertical: true)
            foot
                .font(.system(size: Style.Offer.foot))
                .foregroundStyle(Style.Palette.secondary)
            HStack(spacing: Style.Offer.buttonGap) {
                Spacer(minLength: 0)
                if asksQuestion {
                    Button(action: onNotNow) {
                        Text("Not Now").foregroundStyle(Style.Palette.label)
                            .padding(.horizontal, Style.Offer.buttonPadX)
                            .frame(height: Style.Offer.button)
                            .background(Style.Palette.control, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("fillInNotNow")
                }
                Button(action: onPrimary) {
                    Text(asksQuestion ? "Turn On" : "Continue").foregroundStyle(Style.Palette.onAccent)
                        .padding(.horizontal, Style.Offer.buttonPadX)
                        .frame(height: Style.Offer.button)
                        .background(Style.Palette.accent, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("fillInTurnOn")
            }
            .font(.system(size: Style.Offer.buttonFont, weight: .semibold))
        }
        .padding(Style.Offer.pad)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Style.Palette.card, in: RoundedRectangle(cornerRadius: Style.Offer.radius, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Style.Offer.radius, style: .continuous).strokeBorder(Style.Palette.separator, lineWidth: Style.hairline))
        .padding(.horizontal, Style.Panel.pad)
        .padding(.top, Style.Offer.top)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("fillInCard")
    }
}

extension MacPickerModel {
    static let askedKey = "fillInQuestionAsked"
    static let pictureAskedKey = "fillInPictureAsked"

    /// The shortcut noted the app in front; nothing of its window is read until a fill-in opens.
    func noteFront(_ app: NSRunningApplication?) {
        guard let app, app.bundleIdentifier != Bundle.main.bundleIdentifier, let bundleID = app.bundleIdentifier else { frontTarget = nil; return }
        frontTarget = FrontTarget(pid: app.processIdentifier, bundleID: bundleID, name: app.localizedName ?? bundleID)
    }

    func update(_ change: (inout FillSession) -> Void) {
        guard var session = fill else { return }
        change(&session)
        fill = session
    }

    /// What a card's two buttons do.
    func cardNotNow(_ card: FillInCard) {
        switch card {
        #if DIRECT_BUILD
        case .offer: declineFrontReading()
        case .accessibilityNext: break
        #endif
        case .pictureOffer(let app):
            FillInDefaults.store.set(true, forKey: Self.pictureAskedKey)
            update { $0.card = nil; $0.line = .nothingFound(app: app) }
        case .storeOffer:
            FillInDefaults.store.set(true, forKey: Self.pictureAskedKey)
            update { $0.card = nil; $0.line = .off }
        case .recordingNext, .shortcutsNext: break
        }
    }

    func cardPrimary(_ card: FillInCard) {
        switch card {
        #if DIRECT_BUILD
        case .offer: acceptFrontReading()
        case .accessibilityNext: continueToAccessibilityPrompt()
        #endif
        case .pictureOffer, .storeOffer:
            FillInDefaults.store.set(true, forKey: Self.pictureAskedKey)
            FillInDefaults.store.set(true, forKey: WindowPictureReader.enabledKey)
            if WindowPictureReader.allowed, let target = frontTarget { update { $0.card = nil }; readPicture(target) } else { update { $0.card = .recordingNext } }
        case .shortcutsNext:
            FillInDefaults.store.set(true, forKey: Self.shortcutsExplainedKey)
            // macOS's question closes the picker: the fill-in is saved first and comes back with the next open.
            saveFillForPrompt()
            update { $0.card = nil }
            runShortcuts(again: true, askPermission: true)
        case .recordingNext:
            // macOS's prompt closes the picker: the fill-in is saved first and comes back with the next open.
            saveFillForPrompt()
            update { $0.card = nil; $0.line = .needsRecording }
            WindowPictureReader.requestAccess()
        }
    }

    /// The App Store build's only route, and the direct build's for an app that shared no text: one picture, listed never filled.
    func beginPictureReading(_ target: FrontTarget, afterNoText: Bool) {
        guard !FillInNeverRead.contains(target.bundleID), !FillInManaged.blocked else { return }
        if !FillInDefaults.store.bool(forKey: Self.pictureAskedKey) {
            #if DIRECT_BUILD
            update { $0.card = .pictureOffer(app: target.name) }
            #else
            update { $0.card = .storeOffer }
            #endif
        } else if WindowPictureReader.enabled {
            readPicture(target)
        } else if afterNoText {
            update { $0.line = .nothingFound(app: target.name) }
        }
    }

    func readPicture(_ target: FrontTarget) {
        guard let id = fill?.cutling.id else { return }
        guard WindowPictureReader.allowed else { update { $0.line = .needsRecording }; return }
        #if DIRECT_BUILD
        // Where Accessibility can see it, a password field with the cursor stops the capture. The sandboxed build cannot tell.
        if FrontWindowReader.passwordFieldFocused(pid: target.pid) { update { $0.line = nil }; return }
        #endif
        update { $0.line = WindowPictureReader.warm ? .reading(app: target.name) : .warming }
        Task { @MainActor in
            do {
                let lines = try await WindowPictureReader.read(pid: target.pid)
                guard fill?.cutling.id == id else { return }
                let glyph = "viewfinder"
                let own = FillInFinder.own(fromCutlingTexts: CutlingStore.shared.cutlings.filter { $0.kind == .text && $0.plainValue.count < 200 }.map(\.plainValue))
                var found = await FillInFinder.find(in: lines.joined(separator: "\n"), route: .picture, own: own).map { var c = $0; c.glyph = glyph; return c }
                // The top lines of a window's picture hold the conversation's header: the person or group it is with.
                if let chat = lines.prefix(3).lazy.compactMap(FillInFinder.chatName).first {
                    for name in [chat.first, chat.full] where !found.contains(where: { $0.value == name }) && !own.contains(FillInFinder.normal(name)) {
                        found.insert(FillInCandidate(kind: .name, value: name, quote: String(localized: "To"), route: .picture, glyph: glyph), at: 0)
                    }
                }
                #if DEBUG
                // `-SNAPSHOT_PROBE`: only counts leave the process (kinds, whether a header name was found, how many lines), never a value.
                if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_PROBE") {
                    let kinds = Dictionary(grouping: found, by: { $0.kind.rawValue }).mapValues(\.count).sorted { $0.key < $1.key }.map { "\($0.key)x\($0.value)" }.joined(separator: ",")
                    Logger(subsystem: "com.matsuokengo.Cutling.probe", category: "picture").notice("picture read: lines=\(lines.count) japanese-lines=\(lines.filter { $0.unicodeScalars.contains { (0x3040...0x30FF).contains($0.value) || (0x4E00...0x9FFF).contains($0.value) } }.count) header-name=\(lines.prefix(3).contains { FillInFinder.chatName($0) != nil }) kinds=[\(kinds, privacy: .public)]")
                }
                #endif
                applyFound(found, line: found.isEmpty ? .nothingFound(app: target.name) : .fromPicture(app: target.name), prefill: false)
            } catch WindowPictureReader.Failure.notYetReopened {
                update { $0.line = .reopen }
            } catch WindowPictureReader.Failure.notAllowed {
                update { $0.line = .needsRecording }
            } catch {
                // No window, a missed deadline or a failed recognition: no rows, the fill-in is unaffected.
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-SNAPSHOT_PROBE") { Logger(subsystem: "com.matsuokengo.Cutling.probe", category: "picture").notice("picture read failed: \(String(describing: error), privacy: .public)") }
                #endif
                update { $0.line = nil }
            }
        }
    }

    func saveFillForPrompt() {
        guard let session = fill, let target = frontTarget else { return }
        let typed = session.values.filter { !session.suggested.contains($0.key) }
        SavedFillIn(cutlingID: session.cutling.id, step: session.step, values: typed, bundleID: target.bundleID, pid: target.pid, name: target.name).save()
    }

    /// Reopen: the fill-in is saved, a new copy of Cutling starts, this one quits; the next open brings the fill-in back.
    func relaunchForRecording() {
        saveFillForPrompt()
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration) { _, _ in
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
    }

    /// The next open within 10 minutes of a save: the same fill-in, the same typed values, for the same app. Returns that app's bundle ID.
    func restoreSavedFill() -> String? {
        guard let saved = SavedFillIn.load() else { return nil }
        SavedFillIn.clear()
        guard let cutling = CutlingStore.shared.cutlings.first(where: { $0.id == saved.cutlingID }), cutling.kind == .text else { return nil }
        // The target is set before the fill-in starts: opening it is what reads.
        if NSRunningApplication(processIdentifier: saved.pid)?.bundleIdentifier == saved.bundleID {
            frontTarget = FrontTarget(pid: saved.pid, bundleID: saved.bundleID, name: saved.name)
        }
        startFill(cutling, plainOnly: false, values: saved.values)
        fillJump(to: saved.step)
        return saved.bundleID
    }
}

#if DIRECT_BUILD
extension MacPickerModel {
    /// A fill-in opened on a cutling with a blank of a known kind, in the direct download: ask once, then read the window.
    func beginFrontReading() {
        guard let target = frontTarget, !FillInNeverRead.contains(target.bundleID), !FillInManaged.blocked, fill?.isSmart == true else { return }
        if !FillInDefaults.store.bool(forKey: Self.askedKey) {
            update { $0.card = .offer }
        } else if FrontWindowReader.enabled {
            readFront(target)
        }
    }

    func readFront(_ target: FrontTarget) {
        guard AXIsProcessTrusted() else { update { $0.line = .needsAccessibility }; return }
        guard let id = fill?.cutling.id else { return }
        // Chrome and apps built like Slack build their accessibility tree only once asked: the first read can take about 3 s, so the line
        // says Reading and the rows arrive late, as rows.
        let slow = FrontWindowReader.buildsTreeOnRequest(pid: target.pid)
        if slow { update { $0.line = .reading(app: target.name) } }
        Task { @MainActor in
            var read = await Task.detached(priority: .userInitiated) { FrontWindowReader.read(target) }.value
            var tries = 0
            while slow, let r = read, r.text.isEmpty, r.recipients.isEmpty, r.selection == nil, tries < 6, fill?.cutling.id == id {
                try? await Task.sleep(for: .milliseconds(500))
                read = await Task.detached(priority: .userInitiated) { FrontWindowReader.read(target) }.value
                tries += 1
            }
            guard fill?.cutling.id == id else { return }
            guard let read else { if slow { update { $0.line = nil } }; return }
            var candidates: [FillInCandidate] = []
            let glyph = FrontWindowReader.glyph(target.bundleID)
            let own = FillInFinder.own(fromCutlingTexts: CutlingStore.shared.cutlings.filter { $0.kind == .text && $0.plainValue.count < 200 }.map(\.plainValue))
            // The person: Mail's To line, else the conversation's header or the window's title, in any app.
            let toLine = read.recipients.compactMap(FillInFinder.recipientName).first
            let chat = (read.header + (read.isWeb ? [] : [read.title].compactMap { $0 })).lazy.compactMap(FillInFinder.chatName).first
            if let to = toLine ?? chat {
                // Mail's To line is sure; a header or a title is a guess, listed and never filled.
                for name in [to.first, to.full] where !candidates.contains(where: { $0.value == name }) && !own.contains(FillInFinder.normal(name)) {
                    candidates.append(FillInCandidate(kind: .name, value: name, quote: String(localized: "To"), rank: toLine == nil ? 2 : 0, route: .structure, glyph: glyph))
                }
            }
            if let selection = read.selection, !selection.isEmpty {
                candidates += await FillInFinder.find(in: selection, route: .selection, own: own).map { var c = $0; c.glyph = glyph; return c }
            }
            candidates += await FillInFinder.find(in: read.text, route: .text, own: own).map { var c = $0; c.glyph = glyph; return c }
            // An app that shared no text at all is read from a picture, if the person allows it.
            if read.text.isEmpty, read.recipients.isEmpty, read.selection == nil {
                beginPictureReading(target, afterNoText: true)
                return
            }
            let detail = read.subject ?? read.title
            let line: FillInLine = candidates.isEmpty ? .nothingFound(app: target.name) : .from(app: target.name, detail: detail, glyph: glyph)
            applyFound(candidates, line: line, prefill: true)
            startNameSearch(in: read.text, route: .text, glyph: glyph)
        }
    }

    /// Not Now: the question never returns; for the rest of this fill-in the line says suggestions are off.
    func declineFrontReading() {
        FillInDefaults.store.set(true, forKey: Self.askedKey)
        update { $0.card = nil; $0.line = .off }
    }

    /// Turn On: Accessibility already on reads at once; otherwise the card that says what macOS will ask comes first.
    func acceptFrontReading() {
        FillInDefaults.store.set(true, forKey: Self.askedKey)
        FillInDefaults.store.set(true, forKey: FrontWindowReader.enabledKey)
        if AXIsProcessTrusted() {
            update { $0.card = nil }
            if let target = frontTarget { readFront(target) }
        } else {
            update { $0.card = .accessibilityNext }
        }
    }

    /// Continue: save the fill-in (macOS's dialog closes the picker), then macOS asks, once.
    func continueToAccessibilityPrompt() {
        saveFillForPrompt()
        update { $0.card = nil; $0.line = .needsAccessibility }
        PasteService.shared.requestTrustIfNeeded()
    }
}
#endif

#if DEBUG
extension MacPickerModel {
    /// `-SNAPSHOT_FILL_CUTLING order|date` makes the cutling; `-SNAPSHOT_FRONT <bundle id>` notes that running app as the one in front (direct download), so the real reader runs.
    /// `-SNAPSHOT_SUGGEST mail|date|none` opens a fill-in on a cutling made for the proof shot, with what each route
    /// would have found; `-SNAPSHOT_LINE off|access|recording|reopen|warming|reading|nothing|picture` forces the line's state.
    /// Both only with the snapshot driver's `-SNAPSHOT_SCREEN fillin`. Nothing is read from any app.
    func suggestSeedCutling() -> Cutling? {
        let args = ProcessInfo.processInfo.arguments
        guard let at = args.firstIndex(of: "-SNAPSHOT_SUGGEST") ?? args.firstIndex(of: "-SNAPSHOT_FILL_CUTLING"), args.indices.contains(at + 1) else { return nil }
        let date = args[at + 1] == "date"
        let body = date
            ? "Hi \(Placeholders.marked("Name")), no problem. We’ve moved your delivery to \(Placeholders.marked("Delivery date")). The courier will message you that morning."
            : "Hi \(Placeholders.marked("Name")), thanks for your message. I’ve checked order \(Placeholders.marked("Order number")): it left our warehouse today and should reach you within three days."
        return Cutling(name: date ? "Move delivery" : "Order shipped", value: body, icon: date ? "calendar" : "shippingbox.fill", sortOrder: 0, color: date ? "orange" : "blue")
    }

    func applyDebugSuggestions() {
        let args = ProcessInfo.processInfo.arguments
        func value(_ flag: String) -> String? { args.firstIndex(of: flag).flatMap { args.indices.contains($0 + 1) ? args[$0 + 1] : nil } }
        switch value("-SNAPSHOT_SUGGEST") {
        case "mail":
            let quote = "The order number is A-20481."
            applyFound([
                FillInCandidate(kind: .name, value: "Sari", quote: "To", route: .structure, glyph: "envelope"),
                FillInCandidate(kind: .name, value: "Sari Wulandari", quote: "To", route: .structure, glyph: "envelope"),
                FillInCandidate(kind: .order, value: "A-20481", quote: quote, route: .text, glyph: "envelope"),
            ], line: .from(app: "Mail", detail: "Re: Where is my order?", glyph: "envelope"), prefill: true)
        case "date":
            applyFound([
                FillInCandidate(kind: .name, value: "Dewi", quote: "Chat name", route: .structure, glyph: "safari"),
                FillInCandidate(kind: .date, value: "Dec 4, 2026", quote: "next Friday", route: .text, date: Date(timeIntervalSince1970: 1_796_342_400), glyph: "safari"),
            ], line: .from(app: "Safari", detail: "Ticket 4471 · Helpdesk", glyph: "safari"), prefill: true)
        default: break
        }
        let lines: [String: FillInLine] = [
            "off": .off, "access": .needsAccessibility, "recording": .needsRecording, "reopen": .reopen, "warming": .warming,
            "reading": .reading(app: "WhatsApp"), "nothing": .nothingFound(app: "Notes"), "picture": .fromPicture(app: "WhatsApp"),
        ]
        if let name = value("-SNAPSHOT_CARD") {
            var cards: [String: FillInCard] = ["picture": .pictureOffer(app: "WhatsApp"), "store": .storeOffer, "recording": .recordingNext]
            #if DIRECT_BUILD
            cards["ax"] = .accessibilityNext
            cards["offer"] = .offer
            #endif
            if let card = cards[name] { update { $0.card = card } }
        }
        if let step = value("-SNAPSHOT_FILL_STEP").flatMap(Int.init) { fillJump(to: step) }
        if let state = value("-SNAPSHOT_LINE"), let line = lines[state], var session = fill {
            session.line = line
            fill = session
        }
    }
}
#endif
#endif
