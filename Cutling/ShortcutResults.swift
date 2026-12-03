//
//  ShortcutResults.swift
//  Cutling
//
//  The latest value each Shortcut result has on this device. The Mac and the iPhone app run the shortcut and keep what
//  it returned. The Update Cutling Value action keeps what a person's own shortcut hands over. The keyboard, the share
//  and action sheets and Siri can't run a shortcut (iOS has no API, and App Review 4.4.1 bars a keyboard from opening
//  apps), so they type this value while it is fresh and offer it with its age once it is old. One App Group file,
//  dates inside it, left out of backups, never synced. Foundation only.
//  Full account: docs/plans/programmable-cutlings/README.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation
#if canImport(UIKit)
import UIKit
#endif

nonisolated enum ShortcutResults {
    struct Entry: Codable, Equatable, Sendable {
        var value: String
        var date: Date
    }

    /// The longest result kept or typed.
    static let maxLength = 2000
    private static let group = "group.com.matsuokengo.Cutling"

    static var url: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?.appendingPathComponent("ShortcutResults.json")
    }

    /// Results by shortcut name and input, both ignoring case.
    static func key(name: String, input: String?) -> String {
        name.trimmingCharacters(in: .whitespaces).lowercased() + "\u{1F}" + (input?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? "")
    }

    static func all(from url: URL? = ShortcutResults.url) -> [String: Entry] {
        guard let url, let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: Entry].self, from: data)) ?? [:]
    }

    /// The latest value for this shortcut and input, however old.
    static func latest(name: String, input: String?, from url: URL? = ShortcutResults.url) -> Entry? {
        all(from: url)[key(name: name, input: input)]
    }

    /// What a shortcut handed back, as Cutling types it: text without its last line break, at most `maxLength` characters;
    /// nil when there is nothing.
    static func clean(_ output: String?) -> String? {
        guard var text = output else { return nil }
        while text.last?.isNewline == true { text.removeLast() }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return String(text.prefix(maxLength))
    }

    /// Keeps `value` as this shortcut's latest for `input`. Called by whatever ran the shortcut or was handed its result;
    /// the keyboard without Full Access cannot write the App Group, so it never calls this.
    @discardableResult
    static func save(_ value: String, name: String, input: String?, now: Date = Date(), to url: URL? = ShortcutResults.url) -> Bool {
        guard let url, let value = clean(value) else { return false }
        // Read, changed and written in one coordinated step: the app, a Shortcut's intent and the Mac picker can save at
        // the same moment, and two plain read-then-write saves would keep only one of the results.
        var written = false
        var error: NSError?
        unsafe NSFileCoordinator().coordinate(writingItemAt: url, options: .forMerging, error: &error) { url in
            var entries = all(from: url)
            entries[key(name: name, input: input)] = Entry(value: value, date: now)
            // The file stays small: the 200 most recent results.
            if entries.count > 200 {
                for old in entries.sorted(by: { $0.value.date > $1.value.date }).dropFirst(200) { entries[old.key] = nil }
            }
            written = (try? JSONEncoder().encode(entries)).flatMap { try? $0.write(to: url, options: .atomic) } != nil
        }
        guard written else { return false }
        var resource = URLResourceValues()
        resource.isExcludedFromBackup = true
        var marked = url
        try? marked.setResourceValues(resource)
        return true
    }

    /// The input a Shortcut result is run with: its input blank's value, nil when it takes none.
    static func input(of field: Placeholders.Field, values: [String: String]) -> String? {
        guard let input = field.shortcut?.input else { return nil }
        return values[Placeholders.Field.key(input)] ?? ""
    }

    /// The latest value for a Shortcut result with these values filled, however old.
    static func latest(for field: Placeholders.Field, values: [String: String], from url: URL? = ShortcutResults.url) -> Entry? {
        guard let ref = field.shortcut else { return nil }
        return latest(name: ref.name, input: input(of: field, values: values), from: url)
    }

    /// Whether this value is young enough to be typed without asking.
    static func isFresh(_ entry: Entry, for field: Placeholders.Field, now: Date = Date()) -> Bool {
        guard let ref = field.shortcut else { return false }
        return now.timeIntervalSince(entry.date) <= ref.freshFor
    }

    /// The fresh latest values for these Shortcut results, by field key: what a place that cannot run a shortcut types
    /// without asking. A result whose input blank is still empty has none yet.
    static func fresh(_ fields: [Placeholders.Field], values: [String: String], now: Date = Date(),
                      from url: URL? = ShortcutResults.url) -> [String: String] {
        let entries = all(from: url)
        var out: [String: String] = [:]
        for field in fields {
            guard let ref = field.shortcut else { continue }
            let input = input(of: field, values: values)
            if ref.input != nil, input?.isEmpty != false { continue }
            if let entry = entries[key(name: ref.name, input: input)], isFresh(entry, for: field, now: now) {
                out[field.key] = entry.value
            }
        }
        return out
    }

    /// "3 hr ago", in the person's language.
    static func age(of entry: Entry, now: Date = Date()) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: min(entry.date, now), relativeTo: now)
    }
}

/// How a run of a shortcut ended (ShortcutRunner.swift runs it; the app and the Mac only).
nonisolated enum ShortcutRun: Equatable, Sendable {
    case value(String)
    /// The shortcut ran and returned no text.
    case nothing
    /// It took longer than the runner waits.
    case timedOut
    /// It stopped with an error, with Shortcuts' own message when it gave one.
    case failed(String?)
    /// No shortcut has this name.
    case missing
    /// macOS: the person said no to Cutling controlling Shortcuts Events.
    case notAllowed
    /// iOS: the person cancelled it in Shortcuts.
    case cancelled
}

extension ShortcutRun {
    /// "No shortcut named … on this Mac / iPhone / iPad": the device the person holds.
    @MainActor static func missingText(_ name: String) -> String {
        #if os(macOS)
        String(localized: "No shortcut named \(name) on this Mac")
        #else
        UIDevice.current.userInterfaceIdiom == .pad
            ? String(localized: "No shortcut named \(name) on this iPad")
            : String(localized: "No shortcut named \(name) on this iPhone")
        #endif
    }
}
