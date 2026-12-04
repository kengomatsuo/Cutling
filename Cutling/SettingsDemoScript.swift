//
//  SettingsDemoScript.swift
//  Cutling
//
//  The pure part of the Settings picture (SettingsDemo.swift): the words it shows, which are iOS's own for the language
//  Settings is in on this device, and the two loops as a table of times. Foundation only, so Tests/SettingsDemo compiles it
//  on a Mac as it is. docs/plans/release-2.0/keyboard-setup.md, "Settings in iOS's words" and "The two drawn pictures".
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

/// The words iOS's own Settings shows on Cutling's page and its Keyboards page, in one language of one iOS. They are iOS's:
/// `scripts/settings-words.py` reads them out of the simulator runtimes' strings files into `SettingsWords.plist`, for every
/// language iOS ships, once for iOS 17 to 25 and once for iOS 26 and later (Hebrew, Greek, Hungarian and others renamed
/// Allow Full Access between them). No translator writes them.
struct SettingsWords: Equatable {
    /// The title of Settings' first page, which iOS 17 shows on the back button of an app's page.
    var settings = ""
    var keyboards = ""
    var allowFullAccess = ""
    /// The header over an app's rows, with `%@` where the app's name goes ("Allow %@ to Access").
    var allowAccess = ""
    var backgroundAppRefresh = ""
    var cellularData = ""
    /// The sentence under the keyboards, and the link that ends it.
    var footer = ""
    var footerLink = ""
    /// The globe key's list (GlobeDemo): its first row, the Emoji keyboard's name, and the names of the letter layouts
    /// iOS writes under a keyboard (QWERTY, AZERTY, QWERTZ). iOS 26 and later only; empty on the old system.
    var keyboardSettings = ""
    var emoji = ""
    var layouts: [String: String] = [:]

    init() {}

    init(_ words: [String: String]) {
        settings = words["settings"] ?? ""
        keyboards = words["keyboards"] ?? ""
        allowFullAccess = words["allowFullAccess"] ?? ""
        allowAccess = words["allowAccess"] ?? ""
        backgroundAppRefresh = words["backgroundAppRefresh"] ?? ""
        cellularData = words["cellularData"] ?? ""
        footer = words["footer"] ?? ""
        footerLink = words["footerLink"] ?? ""
        keyboardSettings = words["keyboardSettings"] ?? ""
        emoji = words["emoji"] ?? ""
        for layout in ["QWERTY", "AZERTY", "QWERTZ"] { if let name = words["layout" + layout] { layouts[layout] = name } }
    }

    var isComplete: Bool {
        ![settings, keyboards, allowFullAccess, allowAccess, backgroundAppRefresh, cellularData, footer, footerLink].contains("")
    }

    /// The header with the app's name in it. iOS 27's Hong Kong Chinese writes the place as `%[tt]@`.
    func allowAccess(to appName: String) -> String {
        guard let place = allowAccess.range(of: "%(\\[[^\\]]*\\])?@", options: .regularExpression) else { return allowAccess }
        return allowAccess.replacingCharacters(in: place, with: appName)
    }

    /// The table `SettingsWords.plist` holds: "old" (iOS 17 to 25) and "new" (iOS 26 and later), each by iOS's own name
    /// for a language (en, en_GB, pt_BR, zh_CN).
    typealias Table = [String: [String: [String: String]]]

    /// The words Settings shows on a device whose languages, in the person's order, are `languages`: those of the first
    /// language iOS itself is made in, as iOS picks its own. Estonian, Persian and the other languages iOS has no Settings
    /// in fall through to the next one in the list, and to English.
    static func resolve(_ table: Table, newSystem: Bool, languages: [String]) -> SettingsWords {
        let words = table[newSystem ? "new" : "old"] ?? [:]
        return SettingsWords(words[language(among: Array(words.keys), for: languages)] ?? [:])
    }

    /// iOS's name for the language its own screens are in, given the person's languages.
    static func language(among available: [String], for languages: [String]) -> String {
        for language in languages {
            // One language at a time: asked for the whole list, Bundle answers with a default when none matches,
            // and a language iOS lacks must fall through to the person's next one.
            if let match = Bundle.preferredLocalizations(from: available, forPreferences: [language]).first,
               sameLanguage(match, language) {
                return match
            }
        }
        return "en"
    }

    /// Whether iOS's `name` (pt_BR) is the language of `identifier` (pt-PT is, et is not): Bundle answers every question
    /// with something, so its answer is checked.
    private static func sameLanguage(_ name: String, _ identifier: String) -> Bool {
        func code(_ id: String) -> String {
            let code = Locale(identifier: id).language.languageCode?.identifier ?? id
            // Norwegian: iOS names its files "no", people's lists say "nb".
            return code == "nb" ? "no" : code
        }
        return code(name) == code(identifier)
    }
}

enum SettingsDemoMode { case add, fullAccess }

enum SettingsDemoPage { case app, keyboards }

enum SettingsDemoMark { case keyboards, cutlingSwitch, fullAccessSwitch }

/// What the picture shows at one moment; a pure function of the time.
struct SettingsDemoState: Equatable {
    var page = SettingsDemoPage.app
    var rowPressed = false
    var cutlingOn = false
    var fullAccessShown = false
    var fullAccessOn = false
    var mark: SettingsDemoMark?
    var markPressed = false
    var dissolved = false
}

enum SettingsDemoEvent: Equatable {
    case markOn(SettingsDemoMark)
    case pressKeyboardsRow
    case pushKeyboards
    case pressCutlingSwitch
    case pressFullAccessSwitch
    case release
    case growFullAccess
    case dissolve
}

enum SettingsDemoScript {
    /// Times in seconds, from the mock's loop tables (spec.json `motion`).
    static func steps(_ mode: SettingsDemoMode) -> [(at: Double, event: SettingsDemoEvent)] {
        switch mode {
        case .add:
            return [(1.2, .markOn(.keyboards)), (1.8, .pressKeyboardsRow), (1.9, .pushKeyboards),
                    (3.2, .markOn(.cutlingSwitch)), (3.8, .pressCutlingSwitch), (3.9, .release),
                    (4.1, .growFullAccess), (6.6, .dissolve)]
        case .fullAccess:
            return [(1.0, .markOn(.fullAccessSwitch)), (1.6, .pressFullAccessSwitch), (1.7, .release), (4.0, .dissolve)]
        }
    }

    static func period(_ mode: SettingsDemoMode) -> Double { mode == .add ? 7 : 4.4 }

    /// The frame shown when nothing may move (Reduce Motion).
    static func still(_ mode: SettingsDemoMode) -> SettingsDemoState { state(mode, at: mode == .add ? 5 : 0.5) }

    static func initial(_ mode: SettingsDemoMode) -> SettingsDemoState {
        mode == .add ? SettingsDemoState() : SettingsDemoState(page: .keyboards, cutlingOn: true, fullAccessShown: true)
    }

    static func state(_ mode: SettingsDemoMode, at time: Double) -> SettingsDemoState {
        var state = initial(mode)
        for (at, event) in steps(mode) where at <= time + 1e-9 {
            switch event {
            case .markOn(let target): state.mark = target
            case .pressKeyboardsRow: state.rowPressed = true; state.markPressed = true
            case .pushKeyboards: state.page = .keyboards; state.rowPressed = false; state.markPressed = false; state.mark = nil
            case .pressCutlingSwitch: state.cutlingOn = true; state.markPressed = true
            case .pressFullAccessSwitch: state.fullAccessOn = true; state.markPressed = true
            case .release: state.markPressed = false
            case .growFullAccess: state.fullAccessShown = true
            case .dissolve: state.dissolved = true
            }
        }
        return state
    }
}

// MARK: - The globe loop

/// What the globe picture shows at one moment (`GlobeDemo`); the loop is 5 seconds.
struct GlobeDemoState: Equatable {
    var markVisible = false
    /// On the keyboard's name in the list; false is on the globe.
    var markOnName = false
    var pressed = false
    var listOpen = false
    var rowLit = false
    /// After the choice the keys are Cutling's.
    var cutlingKeys = false
    var dissolved = false
}

enum GlobeDemoEvent: Equatable { case markOn, press, openList, slideToName, lightRow, release, glideBack, dissolve }

enum GlobeDemoScript {
    static let period = 5.0
    static let stillAt = 2.8

    static let steps: [(at: Double, event: GlobeDemoEvent)] = [
        (0.8, .markOn), (1.0, .press), (1.5, .openList), (2.0, .slideToName), (2.45, .lightRow),
        (3.0, .release), (3.4, .glideBack), (4.6, .dissolve),
    ]

    static func state(at time: Double) -> GlobeDemoState {
        var state = GlobeDemoState()
        for (at, event) in steps where at <= time + 1e-9 {
            switch event {
            case .markOn: state.markVisible = true
            case .press: state.pressed = true
            case .openList: state.listOpen = true
            case .slideToName: state.markOnName = true
            case .lightRow: state.rowLit = true
            case .release:
                state.markVisible = false; state.pressed = false; state.listOpen = false; state.rowLit = false
                state.cutlingKeys = true
            case .glideBack: state.markOnName = false
            case .dissolve: state.dissolved = true
            }
        }
        return state
    }
}
