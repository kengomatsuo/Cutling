//
//  FillInEdit.swift
//  Cutling
//
//  A fill-in pill read into something a sheet can edit, and written back as its token.
//  Only what Cutling writes itself round-trips: a blank, a choice, and a date or time stamp
//  without a locale. The cursor spot, the clipboard and Raycast's `locale=` have nothing to
//  edit here, so `init?(token:)` answers nil and the pill is left alone.
//  Full account: docs/fill-ins.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

enum FillInEdit: Equatable {
    /// `choices` empty is a blank, one is its default text, more is a choice (the first is the default).
    /// `suggest` is the kind of value to look for: nil is Automatic, `.none` is Nothing. A choice never has one.
    case blank(label: String, choices: [String], suggest: FillInValueKind? = nil)
    case stamp(Placeholders.Stamp)
    /// A Shortcut result (docs/plans/programmable-cutlings/README.md).
    case shortcut(Placeholders.ShortcutRef)
    /// An If's condition: its own pill; a new one is typed with Otherwise and End If after it.
    case condition(Placeholders.Condition)
    case lookup(Placeholders.Lookup)

    /// Reads one marked token such as `{⁠Plan: Basic | Pro}`; nil when it is not a lone editable fill-in.
    init?(token: String) {
        // An If's opening pill stands alone in the editor, where the engine would read it as unclosed text.
        let body = token.dropFirst(2).dropLast()
        if token.hasPrefix("{" + String(Placeholders.marker)), body.lowercased().hasPrefix("#if "),
           let condition = Placeholders.condition(String(body.dropFirst(4))) {
            self = .condition(condition)
            return
        }
        let pieces = Placeholders(token, marked: true).pieces
        guard pieces.count == 1 else { return nil }
        switch pieces[0] {
        case .field(let field, _) where field.shortcut != nil:
            self = .shortcut(field.shortcut!)
        case .lookup(let lookup):
            self = .lookup(lookup)
        case .field(let field, _):
            self = .blank(label: field.label, choices: field.options, suggest: field.options.count < 2 ? field.suggest : nil)
        case .stamp(let stamp) where stamp.locale == nil:
            self = .stamp(stamp)
        default:
            return nil
        }
    }

    /// Words that read as a stamp or the cursor spot when written as a label.
    private static let reserved: Set<String> = ["date", "time", "datetime", "day", "cursor", "clipboard", "argument"]

    private static func clean(_ text: String) -> String {
        text.filter { !"{}:|\n\r".contains($0) }.trimmingCharacters(in: .whitespaces)
    }

    /// A pattern as it can be written into a token: no braces or line breaks, no edge spaces (the engine trims them).
    static func cleanPattern(_ pattern: String) -> String {
        pattern.filter { !"{}\n\r".contains($0) }.trimmingCharacters(in: .whitespaces)
    }

    /// Words the engine reads as a named style, so a pattern spelled so would not come back as written.
    private static let styleWords: Set<String> = ["short", "medium", "long", "full"]

    var isValid: Bool {
        switch self {
        case .blank(let label, _, _):
            let name = Self.clean(label)
            return !name.isEmpty && !Self.reserved.contains(name.lowercased())
        case .stamp(let stamp):
            guard case .pattern(let pattern) = stamp.style else { return true }
            let clean = Self.cleanPattern(pattern)
            return !clean.isEmpty && !Self.styleWords.contains(clean.lowercased())
        case .shortcut(let ref):
            return !ref.name.trimmingCharacters(in: .whitespaces).isEmpty
        case .condition(let condition):
            return condition.isClock || Placeholders.isLabel(condition.subject)
        case .lookup(let lookup):
            return Placeholders.isLabel(lookup.subject) && (!lookup.rows.isEmpty || lookup.fallback != nil)
        }
    }

    /// What is typed when this fill-in is new: its token, and for an If also Otherwise and End If after it.
    var insertion: String {
        guard case .condition = self else { return token }
        return token + Placeholders.marked(":else") + Placeholders.marked("/if")
    }

    /// The token as Cutling stores it, marked so it draws as a pill.
    var token: String {
        switch self {
        case .blank(let label, let choices, let suggest):
            let options = choices.map { Self.clean($0) }.filter { !$0.isEmpty }
            let name = Self.clean(label)
            if let suggest, options.count < 2 {
                // A kind is written in Raycast's attribute form, which the previous build reads as a plain blank.
                let quoted = name.filter { !"\"“”".contains($0) }
                let fallback = options.first.map { " default=\"\($0.filter { !"\"“”".contains($0) })\"" } ?? ""
                return Placeholders.marked("argument name=\"\(quoted)\"\(fallback) suggest=\"\(suggest.rawValue)\"")
            }
            return Placeholders.marked(options.isEmpty ? name : "\(name): " + options.joined(separator: " | "))
        case .stamp(let stamp):
            var body = stamp.kind.rawValue
            for step in stamp.offset {
                body += " \(step.amount < 0 ? "-" : "+")\(abs(step.amount))\(step.unit.letter)"
            }
            switch stamp.style {
            case .standard: break
            case .short: body += ":short"
            case .medium: body += ":medium"
            case .long: body += ":long"
            case .full: body += ":full"
            case .pattern(let pattern): body += ":" + Self.cleanPattern(pattern)
            }
            return Placeholders.marked(body)
        case .shortcut(let ref):
            return Placeholders.marked(Placeholders.shortcutText(ref))
        case .condition(let condition):
            return Placeholders.marked("#if " + Placeholders.conditionText(condition))
        case .lookup(let lookup):
            return Placeholders.marked(Placeholders.lookupToken(lookup))
        }
    }
}

extension Placeholders.Stamp {
    /// What the stamp is, in words, for VoiceOver and for a pill whose value cannot be shown:
    /// the kind ("Weekday"), then when it is read ("Tomorrow", "In 3 days") if not now.
    func name(locale: Locale = .autoupdatingCurrent) -> String {
        let what = switch kind {
        case .date: String(localized: "Date")
        case .time: String(localized: "Time")
        case .datetime: String(localized: "Date and Time")
        case .day: String(localized: "Weekday")
        }
        guard let when = Self.moment(offset, locale: locale) else { return what }
        return String(localized: "\(what), \(when)", comment: "A date pill's spoken name: what it types, then when, e.g. Weekday, Tomorrow")
    }

    /// An offset in words, capitalised to start a phrase ("Tomorrow", "In 3 days", "2 weeks ago"); nil for none.
    static func moment(_ offset: [Placeholders.Offset], locale: Locale = .autoupdatingCurrent) -> String? {
        guard !offset.isEmpty else { return nil }
        var parts = DateComponents()
        for step in offset {
            switch step.unit {
            case .minute: parts.minute = (parts.minute ?? 0) + step.amount
            case .hour: parts.hour = (parts.hour ?? 0) + step.amount
            case .day: parts.day = (parts.day ?? 0) + step.amount
            case .week: parts.weekOfMonth = (parts.weekOfMonth ?? 0) + step.amount
            case .month: parts.month = (parts.month ?? 0) + step.amount
            case .year: parts.year = (parts.year ?? 0) + step.amount
            }
        }
        let words = RelativeDateTimeFormatter()
        words.locale = locale
        words.dateTimeStyle = .named
        words.unitsStyle = .full
        words.formattingContext = .beginningOfSentence
        return words.localizedString(from: parts)
    }
}

extension Placeholders.Offset.Unit {
    /// The letter the syntax table in docs/fill-ins.md writes (`m` minutes, `M` months).
    var letter: String {
        switch self {
        case .minute: "m"
        case .hour: "h"
        case .day: "d"
        case .week: "w"
        case .month: "M"
        case .year: "y"
        }
    }
}
