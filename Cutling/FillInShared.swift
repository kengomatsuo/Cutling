//
//  FillInShared.swift
//  Cutling
//
//  What Fill a Cutling found in shared text or a screenshot, kept for 10 minutes so the keyboard can offer it: one App Group file
//  holding values, their kinds and a source word, never the text or the picture. It is written only while the person's switch is on,
//  written whole on each use, carries its own expiry (a file's dates would need a required-reason API and the keyboard cannot delete),
//  is left out of backups, and is deleted by the app and both extensions when they find it expired or the switch off.
//  Foundation only. Full account: docs/plans/smart-fill-ins/README.md, SF8
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

struct FillInSharedValues: Codable, Equatable {
    struct Entry: Codable, Equatable {
        var kind: FillInValueKind
        var value: String
        /// Read from a screenshot by Fill from Screenshot: marked with a viewfinder, and a sure one fills its blank on iPhone
        /// (drawn filled; the person's tap types it). nil in a file an earlier build wrote.
        var picture: Bool? = nil
    }
    var expires: Date
    var entries: [Entry]
}

enum FillInShared {
    /// The one switch, in the App Group: Offer in the Keyboard for 10 Minutes (the sheet) and Offer Shared Values in the Keyboard (Settings).
    static let enabledKey = "offerSharedValues"
    static let lifetime: TimeInterval = 10 * 60
    private static let group = "group.com.matsuokengo.Cutling"

    /// On unless switched off: the values stay on this device for 10 minutes, and the switch is in Fill-In Suggestions.
    static var enabled: Bool { UserDefaults(suiteName: group)?.object(forKey: enabledKey) as? Bool ?? true }

    /// The other two Fill-In Suggestions switches of the iPhone page, in the App Group so the keyboard reads them on its next appearance.
    static let suggestDatesKey = "suggestDates"
    static let lookAutoKey = "lookInCopiedTextAutomatically"
    /// Suggest Dates: on until turned off.
    static var suggestDates: Bool { UserDefaults(suiteName: group)?.object(forKey: suggestDatesKey) as? Bool ?? true }
    /// Look in Copied Text Automatically: off until turned on.
    static var lookAuto: Bool { UserDefaults(suiteName: group)?.bool(forKey: lookAutoKey) ?? false }

    static func setEnabled(_ on: Bool) {
        UserDefaults(suiteName: group)?.set(on, forKey: enabledKey)
        if !on { clear() }
    }

    static var url: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?.appendingPathComponent("FillInShared.json")
    }

    /// Replaces the file with these values, if the switch is on; with the switch off nothing is written and any old file goes.
    @discardableResult
    static func write(_ entries: [FillInSharedValues.Entry], now: Date = Date(), enabled: Bool = FillInShared.enabled, to url: URL? = FillInShared.url) -> Bool {
        guard enabled, !entries.isEmpty, var url, let data = try? JSONEncoder().encode(FillInSharedValues(expires: now.addingTimeInterval(lifetime), entries: entries)) else {
            clear(at: url)
            return false
        }
        guard (try? data.write(to: url, options: .atomic)) != nil else { return false }
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? url.setResourceValues(values)
        return true
    }

    /// The values still on offer: nil when there is no file, it is expired or the switch is off. The expiry is read from inside the file.
    static func read(now: Date = Date(), enabled: Bool = FillInShared.enabled, from url: URL? = FillInShared.url) -> [FillInSharedValues.Entry]? {
        guard enabled, let url, let data = try? Data(contentsOf: url), let file = try? JSONDecoder().decode(FillInSharedValues.self, from: data),
              file.expires > now else { return nil }
        return file.entries
    }

    /// Deletes the file when it is expired (the app and both extensions call this when they start).
    static func deleteIfExpired(now: Date = Date(), at url: URL? = FillInShared.url) {
        guard let url, let data = try? Data(contentsOf: url) else { return }
        if let file = try? JSONDecoder().decode(FillInSharedValues.self, from: data), file.expires > now { return }
        clear(at: url)
    }

    static func clear(at url: URL? = FillInShared.url) {
        if let url { try? FileManager.default.removeItem(at: url) }
    }
}
