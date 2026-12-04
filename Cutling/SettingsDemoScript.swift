//
//  SettingsDemoScript.swift
//  Cutling
//
//  The pure part of the Settings picture (SettingsDemo.swift): the three words it shows, read from the bold runs of sentences
//  every locale already has, and the two loops as a table of times. Foundation only, so Tests/SettingsDemo compiles it on a
//  Mac as it is. docs/plans/release-2.0/keyboard-setup.md, "Settings in iOS's words" and "The two drawn pictures".
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

/// The words iOS's Settings shows on Cutling's pages, per language: the bold runs of two sentences the guide already
/// carries (REL-29 set them to iOS's own names), so the picture can never show a word the sentence beside it does not.
struct SettingsWords: Equatable {
    var keyboards = ""
    /// The keyboard's name: the second bold run of the Keyboards sentence.
    var appName = ""
    var allowFullAccess = ""

    /// Each sentence in its `**bold**` markup, as `String(localized:)` returns it.
    init(keyboardsSentence: String, fullAccessSentence: String) {
        let first = Self.boldRuns(keyboardsSentence)
        keyboards = first.first ?? ""
        appName = first.dropFirst().first ?? ""
        allowFullAccess = Self.boldRuns(fullAccessSentence).first ?? ""
    }

    var isComplete: Bool { !keyboards.isEmpty && !appName.isEmpty && !allowFullAccess.isEmpty }

    static func boldRuns(_ markup: String) -> [String] {
        var runs: [String] = []
        var rest = Substring(markup)
        while let open = rest.range(of: "**"), let close = rest[open.upperBound...].range(of: "**") {
            runs.append(String(rest[open.upperBound..<close.lowerBound]))
            rest = rest[close.upperBound...]
        }
        return runs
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
