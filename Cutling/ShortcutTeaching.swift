//
//  ShortcutTeaching.swift
//  Cutling
//
//  What the Shortcuts teaching (REL-66, docs/plans/release-2.0/shortcuts-teaching.md) decides and remembers, with no
//  view in it: the run counts an intent writes, the show rules of the Siri tip, and the phrases the screens quote,
//  read from the same AppShortcuts.strings table Siri reads so a screen never shows words Siri does not know.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

nonisolated enum ShortcutTeaching {
    static let groupID = "group.com.matsuokengo.Cutling"

    /// Run counts live in the App Group because an intent can run outside the app's process.
    enum Key {
        static let addRunCount = "shortcutRunCount.addFromClipboard"
        static let addLastRun = "shortcutLastRun.addFromClipboard"
        static let copyRunCount = "shortcutRunCount.copyCutling"
        static let showSiriTips = "showSiriTips"
        static let saveTipDismissed = "siriTipDismissed.save"
        static let copyTipDismissed = "siriTipDismissed.copy"
        static let saveTipSessions = "siriTipSessions.save"
        /// How many times a saved cutling's editor has opened, for the tip on a cutling.
        static let editorOpens = "siriTipEditorOpens"
    }

    /// The tip on a cutling waits for this many openings of a saved cutling's editor, so the fill-in tip (second) has gone.
    static let copyTipFirstOpening = 4

    /// The save tip shows in at most this many editor sessions.
    static let saveTipSessionLimit = 3

    private static var group: UserDefaults? { UserDefaults(suiteName: groupID) }

    // MARK: Run counts

    /// Called by `AddFromClipboardIntent.perform`; a retried run may count twice, so every reader asks "at least 1".
    static func recordAddFromClipboardRun(now: Date = Date(), defaults: UserDefaults? = group) {
        guard let defaults else { return }
        defaults.set(defaults.integer(forKey: Key.addRunCount) + 1, forKey: Key.addRunCount)
        defaults.set(now, forKey: Key.addLastRun)
    }

    static func recordCopyCutlingRun(defaults: UserDefaults? = group) {
        guard let defaults else { return }
        defaults.set(defaults.integer(forKey: Key.copyRunCount) + 1, forKey: Key.copyRunCount)
    }

    static func copyCutlingRunCount(defaults: UserDefaults? = group) -> Int {
        defaults?.integer(forKey: Key.copyRunCount) ?? 0
    }

    static func addFromClipboardRunCount(defaults: UserDefaults? = group) -> Int {
        defaults?.integer(forKey: Key.addRunCount) ?? 0
    }

    static func addFromClipboardLastRun(defaults: UserDefaults? = group) -> Date? {
        defaults?.object(forKey: Key.addLastRun) as? Date
    }

    // MARK: Rules

    /// The page marks the shortcut as run.
    static func heroRan(runCount: Int) -> Bool { runCount >= 1 }

    /// The Action Button guide's try line: a run later than the moment the guide appeared.
    static func guideRan(lastRun: Date?, appearedAt: Date) -> Bool {
        guard let lastRun else { return false }
        return lastRun > appearedAt
    }

    /// `rules.saveTip`: the text came from the clipboard, the shortcut has never run (so it did not open this draft),
    /// the tip has shown in fewer than 3 sessions, and nothing else turned tips off.
    static func saveTipShows(siriTips: Bool, dismissed: Bool, addRunCount: Int, sessions: Int,
                             textFromClipboard: Bool, isNewTextEditor: Bool, walkthroughActive: Bool) -> Bool {
        siriTips && !dismissed && addRunCount == 0 && sessions < saveTipSessionLimit
            && textFromClipboard && isNewTextEditor && !walkthroughActive
    }

    /// `rules.copyTip`: a saved, named cutling's editor, opened at least four times, "Copy NAME from Cutling" never run.
    static func copyTipShows(siriTips: Bool, dismissed: Bool, copyRunCount: Int, editorOpens: Int,
                             isSavedCutling: Bool, hasName: Bool, walkthroughActive: Bool) -> Bool {
        siriTips && !dismissed && copyRunCount == 0 && editorOpens >= copyTipFirstOpening
            && isSavedCutling && hasName && !walkthroughActive
    }

    /// Turning Siri Tips on again clears both dismissals and the session count, so "on" means the tips can show.
    static func clearTipHistory(defaults: UserDefaults = .standard) {
        defaults.removeObject(forKey: Key.saveTipDismissed)
        defaults.removeObject(forKey: Key.copyTipDismissed)
        defaults.removeObject(forKey: Key.saveTipSessions)
    }

    // MARK: Phrases

    /// One App Shortcut as the teaching lists it: the key of its first phrase in AppShortcuts.strings, its `shortTitle`
    /// and symbol as `CutlingAppShortcutsProvider` registers them, and whether the phrase names a cutling.
    struct Entry: Identifiable {
        let id: String
        let phraseKey: String
        let shortTitle: String
        let symbol: String
        var needsCutling = false
    }

    static let hero = Entry(id: "addFromClipboard", phraseKey: "Save clipboard to ${applicationName}",
                            shortTitle: "Add from Clipboard", symbol: "doc.on.clipboard")

    /// The other nine in the provider's order, grouped as the page shows them.
    static let groups: [(header: String, entries: [Entry])] = [
        ("Save", [
            Entry(id: "saveText", phraseKey: "Save text to ${applicationName}", shortTitle: "Save Text", symbol: "square.and.arrow.down"),
            Entry(id: "saveImage", phraseKey: "Save image to ${applicationName}", shortTitle: "Save Image", symbol: "photo.on.rectangle.angled"),
            Entry(id: "newText", phraseKey: "New text in ${applicationName}", shortTitle: "New Text Cutling", symbol: "square.and.pencil"),
            Entry(id: "newImage", phraseKey: "New image in ${applicationName}", shortTitle: "New Image Cutling", symbol: "photo.badge.plus"),
        ]),
        ("Copy", [
            Entry(id: "copyCutling", phraseKey: "Copy ${target} from ${applicationName}", shortTitle: "Copy Cutling", symbol: "doc.on.doc", needsCutling: true),
            Entry(id: "getCutlingText", phraseKey: "Read ${target} from ${applicationName}", shortTitle: "Get Cutling Text", symbol: "text.quote", needsCutling: true),
            Entry(id: "latestCutling", phraseKey: "Get latest from ${applicationName}", shortTitle: "Latest Cutling", symbol: "clock.arrow.circlepath"),
        ]),
        ("Find", [
            Entry(id: "search", phraseKey: "Search ${applicationName}", shortTitle: "Search Cutlings", symbol: "magnifyingglass"),
            Entry(id: "open", phraseKey: "Open ${applicationName}", shortTitle: "Open Cutling", symbol: "arrow.up.forward.app"),
        ]),
    ]

    /// The phrase Siri accepts, in the language's quotation marks: the table's value for the key, with the app's name
    /// and the cutling's name put in.
    static func phrase(_ entry: Entry, cutlingName: String?, appName: String? = nil,
                       bundle: Bundle = .main, locale: Locale = .current) -> String {
        let template = bundle.localizedString(forKey: entry.phraseKey, value: entry.phraseKey, table: "AppShortcuts")
        let app = appName ?? (bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String) ?? "Cutling"
        let text = template
            .replacingOccurrences(of: "${applicationName}", with: app)
            .replacingOccurrences(of: "${target}", with: cutlingName ?? "")
        return (locale.quotationBeginDelimiter ?? "“") + text + (locale.quotationEndDelimiter ?? "”")
    }
}
