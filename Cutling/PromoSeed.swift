//
//  PromoSeed.swift
//  Cutling
//
//  A film's cutlings, given whole on the command line: `-PROMO_SEED '<json>'`, an array of
//  {"name", "value", "icon", "color", "expiresInDays"?} in grid order. Any film's take seeds through it, so a new film
//  needs words and no new Swift (CutlingUITests/PromoOrganicFilmsUITests reads its words from a JSON file and passes
//  them here). Fill-in memory and an open fill session are cleared, so every take starts as a fresh install would.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

#if DEBUG
private struct PromoSeedEntry: Decodable {
    let name: String
    let value: String
    let icon: String
    let color: String?
    /// Days from now the cutling deletes itself (Auto-Delete); absent keeps it.
    let expiresInDays: Double?
}

extension CutlingStore {
    /// True when `-PROMO_SEED` was given and its cutlings replaced the store's.
    @discardableResult
    func seedFromPromoArgument() -> Bool {
        // Read from the raw arguments: UserDefaults parses a "[...]" argument as a property-list array, not the JSON string.
        let args = ProcessInfo.processInfo.arguments
        guard let at = args.firstIndex(of: "-PROMO_SEED"), at + 1 < args.count, let data = args[at + 1].data(using: .utf8),
              let entries = try? JSONDecoder().decode([PromoSeedEntry].self, from: data) else { return false }
        for filename in cutlings.compactMap(\.imageFilename) { deleteImageFile(named: filename) }
        cutlings = entries.enumerated().map { index, entry in
            // Auto-Delete keeps a whole day: the date is that day's evening, as a person would pick the day they fly home.
            let expires = entry.expiresInDays.map { days in
                Calendar.current.date(bySettingHour: 21, minute: 0, second: 0, of: Date().addingTimeInterval(days * 86_400))
            } ?? nil
            // A field is "{" then a word joiner (U+2060), as the editor writes one; plain braces in the words become fields.
            let value = entry.value.replacingOccurrences(of: "{\u{2060}", with: "{").replacingOccurrences(of: "{", with: "{\u{2060}")
            return Cutling(name: entry.name, value: value, icon: entry.icon, sortOrder: index, expiresAt: expires, color: entry.color)
        }
        save()
        // Words learned or written in an earlier run would rank this run's cutlings (CutlingWords.swift).
        try? FileManager.default.removeItem(at: CutlingWords.url(in: listsDirectory))
        CutlingWords.post()
        let group = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        group?.removeObject(forKey: FillInMemory.defaultsKey)
        group?.removeObject(forKey: "keyboardFillSession")
        group?.removeObject(forKey: "promoToday")
        return true
    }
}
#endif
