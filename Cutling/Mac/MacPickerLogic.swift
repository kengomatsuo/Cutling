//
//  MacPickerLogic.swift
//  Cutling: the Mac picker's rules that need no view (Foundation only, so scripts/mac-picker-logic-tests can run them).
//

#if os(macOS)
import Foundation

/// What a history row says its copy is: "URL · 10:38 AM".
enum HistoryKind: Equatable {
    case text, image, code, url, email, phone

    /// `isCode` comes from `TextFormat.looksLikeCode`. A kind needs the whole copy to be that thing,
    /// so a tracking number that holds a phone-like run stays Text.
    static func of(_ text: String, isImage: Bool = false, isCode: Bool) -> HistoryKind {
        if isImage { return .image }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let whole = NSRange(trimmed.startIndex..., in: trimmed)
        if !trimmed.isEmpty, !trimmed.contains(where: \.isNewline),
           let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType([.link, .phoneNumber]).rawValue),
           let match = detector.firstMatch(in: trimmed, range: whole), match.range == whole {
            if match.resultType == .phoneNumber { return .phone }
            if match.url?.scheme == "mailto" { return .email }
            return .url
        }
        return isCode ? .code : .text
    }
}

/// The selected row's ink as numbers, so scripts/mac-picker-logic-tests can check every string on it against 4.5:1.
/// White text on Cutling's deep green #007350 (the asset's Increase Contrast accent) is 5.89:1; on the bright #17BB8A it is 2.47:1.
enum PickerSelectionInk {
    typealias RGB = (r: Double, g: Double, b: Double)
    static let fill: RGB = (0, 115, 80)
    /// White, at these alphas, over `fill`: the title, the second line (the system's own secondary on a selection is about 0.7
    /// and reads 3.8:1 here), the Copy / Paste label and its key glyph.
    static let titleAlpha = 1.0, secondaryAlpha = 0.9, labelAlpha = 1.0
    /// The key badge: black over `fill`, with a white glyph on it.
    static let badgeBlackAlpha = 0.2

    static func over(_ ink: RGB, alpha: Double, _ background: RGB) -> RGB {
        (ink.r * alpha + background.r * (1 - alpha), ink.g * alpha + background.g * (1 - alpha), ink.b * alpha + background.b * (1 - alpha))
    }

    static func luminance(_ c: RGB) -> Double {
        func channel(_ v: Double) -> Double { let x = v / 255; return x <= 0.03928 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4) }
        return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b)
    }

    static func contrast(_ a: RGB, _ b: RGB) -> Double {
        let (hi, lo) = (max(luminance(a), luminance(b)), min(luminance(a), luminance(b)))
        return (hi + 0.05) / (lo + 0.05)
    }

    /// Every string drawn on the selected row, with its contrast against what it sits on.
    static var strings: [(name: String, ratio: Double)] {
        let white: RGB = (255, 255, 255), black: RGB = (0, 0, 0)
        let badge = over(black, alpha: badgeBlackAlpha, fill)
        return [
            ("title", contrast(over(white, alpha: titleAlpha, fill), fill)),
            ("second line", contrast(over(white, alpha: secondaryAlpha, fill), fill)),
            ("pin", contrast(over(white, alpha: secondaryAlpha, fill), fill)),
            ("Copy / Paste / Copied label", contrast(over(white, alpha: labelAlpha, fill), fill)),
            ("key glyph on its badge", contrast(over(white, alpha: labelAlpha, badge), badge)),
            ("history tile glyph on its tile", contrast(over(white, alpha: labelAlpha, badge), badge)),
            ("fill-in chosen option", contrast(over(white, alpha: titleAlpha, fill), fill)),
            ("fill-in chosen mark", contrast(over(white, alpha: secondaryAlpha, fill), fill)),
        ]
    }
}

enum MacPickerLogic {
    /// A value on one line: each line break, with the spaces around it, becomes one space.
    static func oneLine(_ text: String) -> String {
        text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// The row ⌘1 to ⌘9 paste: the digit's place in the list, nil for anything else.
    static func rowIndex(forDigit key: String) -> Int? {
        guard key.count == 1, let n = Int(key), (1...9).contains(n) else { return nil }
        return n - 1
    }

    /// Characters of a cutling's name and text a typo is forgiven in: a long text is searched exactly all through, fuzzily at its start.
    static let fuzzyReach = 400

    /// Search that forgives typos. `haystack` is lower-cased. Every word of the search must be a piece of the text, or sit
    /// within a slip of a word of it (or of the word's start, for a word still being typed): none for 1 to 3 letters,
    /// one from 4, two from 8. A slip is a letter added, dropped, changed or swapped with its neighbour.
    static func fuzzyMatches(_ query: String, in haystack: String) -> Bool {
        let tokens = query.lowercased().split(whereSeparator: \.isWhitespace).map(Array.init)
        guard !tokens.isEmpty else { return true }
        var words: [[Character]]?
        for token in tokens {
            if haystack.contains(String(token)) { continue }
            let allowed = token.count >= 8 ? 2 : token.count >= 4 ? 1 : 0
            guard allowed > 0 else { return false }
            if words == nil { words = haystack.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(Array.init) }
            let found = words!.contains { word in
                (abs(word.count - token.count) <= allowed && slips(token, word, limit: allowed) <= allowed)
                    || (word.count > token.count && slips(token, Array(word.prefix(token.count)), limit: allowed) <= allowed)
            }
            if !found { return false }
        }
        return true
    }

    /// Optimal string alignment distance (adjacent swaps count one), stopping early above `limit`.
    private static func slips(_ a: [Character], _ b: [Character], limit: Int) -> Int {
        if a.isEmpty || b.isEmpty { return max(a.count, b.count) }
        var older = [Int](repeating: 0, count: b.count + 1)
        var previous = Array(0...b.count)
        for i in 1...a.count {
            var row = [i] + [Int](repeating: 0, count: b.count)
            for j in 1...b.count {
                row[j] = min(previous[j] + 1, row[j - 1] + 1, previous[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] { row[j] = min(row[j], older[j - 2] + 1) }
            }
            if row.min()! > limit { return limit + 1 }
            older = previous
            previous = row
        }
        return previous[b.count]
    }

    /// The row an arrow key lands on: one step, stopping at the first and last row.
    static func moved(_ index: Int, by step: Int, count: Int) -> Int {
        max(0, min(count - 1, index + step))
    }

    /// The row selected once `id` is gone: the one after it, or the one before when it was last; nil when nothing is left.
    static func selection<ID: Equatable>(afterRemoving id: ID, from ids: [ID]) -> ID? {
        guard let at = ids.firstIndex(of: id) else { return ids.first }
        if at + 1 < ids.count { return ids[at + 1] }
        return at > 0 ? ids[at - 1] : nil
    }

    /// The selected row: the chosen one while it is on screen, else the first.
    static func effectiveSelection<ID: Equatable>(_ chosen: ID?, in ids: [ID]) -> ID? {
        if let chosen, ids.contains(chosen) { return chosen }
        return ids.first
    }

    /// `items` cut into runs of the same calendar day, in their order.
    static func groupedByDay<T>(_ items: [T], date: (T) -> Date, calendar: Calendar = .current) -> [(day: Date, items: [T])] {
        var out: [(day: Date, items: [T])] = []
        for item in items {
            let day = calendar.startOfDay(for: date(item))
            if let last = out.last, last.day == day {
                out[out.count - 1].items.append(item)
            } else {
                out.append((day, [item]))
            }
        }
        return out
    }

    /// The fill-in's choices after an arrow key: the one under the highlight moves, or the first/last when nothing is chosen.
    static func choice(after current: String?, step: Int, in choices: [String]) -> String? {
        guard !choices.isEmpty else { return nil }
        guard let current, let at = choices.firstIndex(of: current) else { return step >= 0 ? choices.first : choices.last }
        return choices[moved(at, by: step, count: choices.count)]
    }
}
#endif
