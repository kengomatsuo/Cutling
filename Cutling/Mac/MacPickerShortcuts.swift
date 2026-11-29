//
//  MacPickerShortcuts.swift
//  Cutling: the picker's Shortcut results and Ifs.
//
//  A Shortcut result is a blank Cutling fills itself. Once the blank it reads is filled (or at once when it reads none),
//  the picker runs the shortcut through Shortcuts Events and puts the answer in, selected, so Tab stops on it to check
//  or change. A cutling with nothing else to fill pastes as soon as the answer is in: Return was already pressed. A run
//  that gives nothing leaves the blank to type, says why under the text, and lists the latest value with its age. An
//  answer that comes after the person typed in that blank is listed, never put over their words. The first run explains
//  macOS's question before macOS asks it. Ifs ask only for the blanks of the arm their values choose.
//  Full account: docs/plans/programmable-cutlings/README.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(macOS)
import AppKit

extension ShortcutRunner {
    /// Privacy & Security › Automation, where Cutling's Shortcuts Events switch lives.
    static func openAutomationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation") {
            NSWorkspace.shared.open(url)
        }
    }
}

extension MacPickerModel {
    /// Set once the card before macOS's question was shown and continued.
    static let shortcutsExplainedKey = "shortcutsPermissionExplained"

    /// A Shortcut result's run, told apart by the input it was run with.
    private static func runKey(_ field: Placeholders.Field, _ values: [String: String]) -> String {
        field.key + "\u{1F}" + (ShortcutResults.input(of: field, values: values) ?? "")
    }

    /// Ifs ask only for the blanks of the arm their values choose: the list of blanks follows the values.
    func refreshLiveFields() {
        guard var session = fill, let template = session.cutling.placeholders, template.decides else { return }
        let current = session.field.key
        session.fields = template.liveFields(session.values)
        session.step = session.fields.firstIndex { $0.key == current } ?? min(session.step, max(session.fields.count - 1, 0))
        fill = session
    }

    /// Runs each Shortcut result of the open fill-in that has its input and no value yet, one at a time.
    func runShortcuts(again: Bool = false, askPermission: Bool = false) {
        guard fill?.running == nil else { return }
        if again { update { $0.tried = [] } }
        // A result Cutling put in for one input goes when its input changes, and runs again for the new one.
        update { session in
            for field in session.fields where field.shortcut != nil && session.suggested.contains(field.key)
                && !(session.values[field.key] ?? "").isEmpty && !session.tried.contains(Self.runKey(field, session.values)) {
                session.values[field.key] = nil
                session.suggested.remove(field.key)
            }
        }
        guard let session = fill else { return }
        let ready = session.fields.filter { field in
            guard let ref = field.shortcut, (session.values[field.key] ?? "").isEmpty else { return false }
            if ref.input != nil, ShortcutResults.input(of: field, values: session.values)?.isEmpty != false { return false }
            return again || !session.tried.contains(Self.runKey(field, session.values))
        }
        guard let field = ready.first, let ref = field.shortcut else { finishIfWaiting(); return }
        let cutlingID = session.cutling.id
        Task { @MainActor in
            switch await ShortcutRunner.permission(ask: askPermission) {
            case .denied:
                update { $0.line = .shortcutFailed(shortcut: ref.name, .notAllowed); $0.finishWhenRun = false }
                offerLatest(field)
                return
            case .notAsked where !askPermission:
                if FillInDefaults.store.bool(forKey: Self.shortcutsExplainedKey) {
                    // Explained before: macOS asks now.
                    saveFillForPrompt()
                    runShortcuts(again: again, askPermission: true)
                } else {
                    update { $0.card = .shortcutsNext }
                }
                return
            default: break
            }
            guard fill?.cutling.id == cutlingID else { return }
            let input = ShortcutResults.input(of: field, values: fill?.values ?? [:])
            let key = Self.runKey(field, fill?.values ?? [:])
            update { $0.running = field.key; $0.tried.insert(key); $0.line = .running(shortcut: ref.name) }
            let outcome = await ShortcutRunner.shared.run(ref.name, input: input)
            guard fill?.cutling.id == cutlingID else { return }
            update { $0.running = nil }
            if case .value(let value) = outcome {
                if (fill?.values[field.key] ?? "").isEmpty {
                    update { $0.values[field.key] = value; $0.suggested.insert(field.key); $0.line = nil }
                    refreshLiveFields()
                } else {
                    // The person typed while it ran: the answer is a row, never put over their words.
                    update {
                        $0.line = nil
                        $0.suggestions[field.key, default: []].insert(
                            FillInSuggestion(value: value, detail: String(localized: "From Shortcuts · \(ref.name)"), route: .clock, glyph: "square.stack.3d.up"), at: 0)
                    }
                }
                runShortcuts()
            } else {
                update { $0.line = .shortcutFailed(shortcut: ref.name, outcome); $0.finishWhenRun = false }
                offerLatest(field)
                runShortcuts()
            }
        }
    }

    /// A run that gave nothing lists the latest value with its age; it is never put in for the person.
    private func offerLatest(_ field: Placeholders.Field) {
        guard let entry = ShortcutResults.latest(for: field, values: fill?.values ?? [:]) else { return }
        let age = ShortcutResults.age(of: entry)
        update {
            $0.suggestions[field.key, default: []].removeAll { $0.value == entry.value }
            $0.suggestions[field.key, default: []].insert(
                FillInSuggestion(value: entry.value, detail: String(localized: "Latest value · \(age)"),
                                 route: .clock, glyph: "square.stack.3d.up"), at: 0)
        }
    }

    /// Return while a shortcut runs: the paste waits for its answer. Returns whether it waits.
    func waitForShortcuts() -> Bool {
        guard let session = fill, session.running != nil else { return false }
        update { $0.finishWhenRun = true }
        return true
    }

    /// Pastes once every run is over, when Return was already given and no blank is left empty.
    private func finishIfWaiting() {
        guard let session = fill, session.finishWhenRun, session.running == nil else { return }
        let empty = session.fields.contains { (session.values[$0.key] ?? "").isEmpty && $0.options.isEmpty }
        if empty {
            update { $0.finishWhenRun = false }
            if let next = session.fields.firstIndex(where: { (session.values[$0.key] ?? "").isEmpty }) { fillJump(to: next) }
        } else {
            fillFinish()
        }
    }
}
#endif
