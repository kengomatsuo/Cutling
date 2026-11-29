//
//  FillInSuggestions.swift
//  Cutling
//
//  What a fill-in lists for a blank, from what the finder found and from the clock: the rows (a value and where it
//  came from), and which blank Return moves to. Foundation only, so the Mac picker, the app and the keyboard share it.
//  Full account: docs/plans/smart-fill-ins/README.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

struct FillInSuggestion: Identifiable, Equatable, Sendable {
    var value: String
    /// The row's second line: where it was found, or the day it is.
    var detail: String
    var route: FillInCandidate.Route
    var glyph: String?
    var id: String { "\(route.rawValue)|\(value)" }
}

enum FillInSuggestions {
    /// The SF Symbol on a row's disc: the app's, else the route's.
    static func symbol(_ suggestion: FillInSuggestion) -> String {
        if let glyph = suggestion.glyph { return glyph }
        switch suggestion.route {
        case .clock: return "calendar"
        case .copied: return "doc.on.clipboard"
        case .picture: return "viewfinder"
        case .shared: return "square.and.arrow.up"
        case .text, .selection, .structure: return "text.alignleft"
        }
    }

    /// The rows for one blank: what was found of its kind (stronger readings first, then in the order found), and for a
    /// Date blank always Today, Tomorrow and In a Week under them, written out as the date each will type.
    static func rows(for field: Placeholders.Field, candidates: [FillInCandidate], now: Date = Date(),
                     locale: Locale = .autoupdatingCurrent, timeZone: TimeZone = .autoupdatingCurrent) -> [FillInSuggestion] {
        guard let kind = field.valueKind else { return [] }
        var out: [FillInSuggestion] = []
        let found = candidates.enumerated().filter { $0.element.kind == kind }
            .sorted { ($0.element.rank, $0.offset) < ($1.element.rank, $1.offset) }.map(\.element)
        for candidate in found where !out.contains(where: { $0.value == candidate.value }) {
            out.append(FillInSuggestion(value: candidate.value, detail: detail(candidate, locale: locale, timeZone: timeZone), route: candidate.route, glyph: candidate.glyph))
        }
        if kind == .date {
            for row in clockDates(now: now, locale: locale, timeZone: timeZone) where !out.contains(where: { $0.value == row.value }) { out.append(row) }
        }
        return out
    }

    /// Today, Tomorrow and In a Week, each as the date it types and its weekday.
    static func clockDates(now: Date, locale: Locale, timeZone: TimeZone) -> [FillInSuggestion] {
        let days: [(String, String)] = [(String(localized: "Today"), "date"), (String(localized: "Tomorrow"), "date +1d"), (String(localized: "In a Week"), "date +1w")]
        return days.map { name, body in
            let context = Placeholders.Context(values: nil, now: now, locale: locale, timeZone: timeZone, clipboard: nil)
            let template = Placeholders(Placeholders.marked(body), marked: true)
            guard case .stamp(var stamp)? = template.pieces.first else { return FillInSuggestion(value: "", detail: name, route: .clock, glyph: nil) }
            let value = Placeholders.format(stamp, context)
            stamp.kind = .day
            return FillInSuggestion(value: value, detail: "\(name) · \(Placeholders.format(stamp, context))", route: .clock, glyph: nil)
        }
    }

    private static func detail(_ candidate: FillInCandidate, locale: Locale, timeZone: TimeZone) -> String {
        if candidate.route == .structure { return candidate.quote }
        guard candidate.kind == .date, let date = candidate.date else { return "“\(candidate.quote)”" }
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate("EEEE")
        return "\(formatter.string(from: date)) · “\(candidate.quote)”"
    }

    /// Whether a blank still needs a value: nothing written and no default of its own.
    static func isEmpty(_ field: Placeholders.Field, in values: [String: String]) -> Bool {
        (values[field.key] ?? "").isEmpty && field.options.isEmpty
    }

    /// The blank Return moves to: the next empty one other than `step`, wrapping to the first; nil when none is empty, and Return finishes.
    static func nextEmptyBlank(fields: [Placeholders.Field], values: [String: String], after step: Int) -> Int? {
        let count = fields.count
        guard count > 0 else { return nil }
        for offset in 1..<count {
            let index = (step + offset) % count
            if isEmpty(fields[index], in: values) { return index }
        }
        return nil
    }
}
