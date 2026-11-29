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

enum MacPickerLogic {
    /// A value on one line: each line break, with the spaces around it, becomes one space.
    static func oneLine(_ text: String) -> String {
        text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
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
