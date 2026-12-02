//
//  Placeholders.swift
//  Cutling
//
//  Fill-in fields, date stamps, the cursor spot and the clipboard inside a
//  text cutling, written in braces as Raycast and Alfred write theirs:
//  {date}, {time}, {date +3d}, {date:yyyy-MM-dd}, {cursor}, {clipboard},
//  {Name} (a fill-in), {Plan: Basic | Pro} (a fill-in with choices).
//  Foundation only, so the keyboard, the Mac app and the tests share it.
//  Full account: docs/fill-ins.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation

nonisolated struct Placeholders: Sendable {

    /// A blank the user fills when the cutling is used. Fields with the same
    /// label (ignoring case) share one value, as TextExpander's do.
    struct Field: Hashable, Codable, Sendable {
        let label: String
        /// The first is the default; more than one makes it a choice.
        let options: [String]
        /// What a value for this blank is: the kind written in its token (`suggest="order"`), `.none` when the
        /// person turned suggestions off, nil for Automatic.
        var suggest: FillInValueKind? = nil
        /// Set when a Shortcut fills this blank (`{shortcut name="…"}`): its label is the shortcut's name.
        var shortcut: ShortcutRef? = nil
        var key: String { shortcut.map { Self.shortcutKey($0.name) } ?? Self.key(label) }
        static func key(_ label: String) -> String { label.lowercased() }
        /// A Shortcut result's key, apart from a blank that happens to share the shortcut's name.
        static func shortcutKey(_ name: String) -> String { "shortcut:" + name.lowercased() }
        /// The kind of value Cutling looks for: the one chosen, else the label's; never for a choice, for Nothing or for a Shortcut result.
        var valueKind: FillInValueKind? {
            guard shortcut == nil, options.count < 2, suggest != FillInValueKind.none else { return nil }
            return suggest ?? FillInValueKind.infer(fromLabel: label)
        }
    }

    /// A Shortcut whose result fills a blank: run live where the platform allows it (the Mac, the iPhone app),
    /// otherwise its latest value is used (ShortcutResults.swift).
    struct ShortcutRef: Hashable, Codable, Sendable {
        var name: String
        /// The label of the blank whose value is handed to the shortcut as its input; nil runs it with none.
        var input: String? = nil
        /// How long a latest value counts as fresh, in seconds; nil is `defaultFresh`.
        var fresh: TimeInterval? = nil
        static let defaultFresh: TimeInterval = 60 * 60
        var freshFor: TimeInterval { fresh ?? Self.defaultFresh }
    }

    /// The test an If or Otherwise If makes: a blank's or a Shortcut result's value, the day, or the time.
    struct Condition: Equatable, Sendable {
        /// A blank's label or a shortcut's name, or `day` / `time`.
        var subject: String
        var test: Test
        enum Test: Equatable, Sendable {
            case equals(String), notEquals(String), contains(String), empty, notEmpty
            /// Minutes after midnight, for `time before 12:00` and `time after 17:00`.
            case before(Int), after(Int)
        }
        var isClock: Bool { ["day", "time"].contains(subject.lowercased()) }
    }

    /// One arm of an If: its condition (nil for Otherwise) and the pieces typed when it is the first that holds.
    struct Arm: Sendable {
        var condition: Condition?
        var pieces: [Piece]
    }

    /// A value picked by another value: `{#lookup Courier: JNE = jne.co.id | J&T = jet.co.id | * = our page}`.
    struct Lookup: Equatable, Sendable {
        var subject: String
        var rows: [Row]
        /// The `*` row, used when no key matches.
        var fallback: String?
        struct Row: Equatable, Sendable { var key: String; var value: String }
    }

    struct Stamp: Equatable, Sendable {
        enum Kind: String, Sendable { case date, time, datetime, day }
        enum Style: Equatable, Sendable { case standard, short, medium, long, full, pattern(String) }
        var kind: Kind
        var offset: [Offset] = []
        var style: Style = .standard
        /// A BCP 47 tag from Raycast's `locale=`; nil follows the user's.
        var locale: String? = nil
    }

    struct Offset: Equatable, Sendable {
        let amount: Int
        let unit: Unit
        /// Raycast's letters, case-sensitive like theirs (`m` minutes, `M` months), plus `w`, `min` and `mo`.
        enum Unit: CaseIterable, Sendable {
            case minute, hour, day, week, month, year
            init?(_ text: Substring) {
                switch text {
                case "m", "min", "mins": self = .minute
                case "h", "H": self = .hour
                case "d", "D": self = .day
                case "w", "W": self = .week
                case "M", "mo": self = .month
                case "y", "Y": self = .year
                default: return nil
                }
            }
            var component: Calendar.Component {
                switch self {
                case .minute: .minute
                case .hour: .hour
                case .day: .day
                case .week: .weekOfYear
                case .month: .month
                case .year: .year
                }
            }
        }
    }

    enum Piece: Sendable {
        case text(String)
        case field(Field, source: String)
        case stamp(Stamp)
        case cursor
        case clipboard
        case info(Info)
        /// If / Otherwise If / Otherwise / End If: the first arm whose condition holds is typed.
        case branch([Arm])
        case lookup(Lookup)
    }

    /// A value read when the cutling is used, from the device, the clock or the clipboard.
    enum Info: Equatable, Sendable {
        case weekNumber, timeZone, greeting, language, country, currency
        /// The first link or email address in the clipboard's text.
        case clipboardLink, clipboardEmail
        /// A number that goes up by one each time a cutling using it is typed or copied; named so several can run.
        case counter(String)
    }

    /// What a cutling becomes, split at its fields, with stamps and the clipboard resolved.
    enum Chunk: Equatable, Codable, Sendable {
        case text(String)
        case field(Field)
        case cursor
    }

    struct Context {
        /// Field values by `Field.key`. nil leaves every field as written.
        var values: [String: String]? = [:]
        var now = Date()
        var locale = Locale.autoupdatingCurrent
        var timeZone = TimeZone.autoupdatingCurrent
        /// nil leaves `{clipboard}` as written.
        var clipboard: String? = nil
        /// Each counter's next value by name; a counter missing here starts at 1.
        var counters: [String: Int] = [:]
        /// Shortcut results' latest values by field key, typed where `values` is nil (Siri and Shortcuts keep blanks as written).
        var latest: [String: String] = [:]
    }

    let pieces: [Piece]

    /// The invisible character (WORD JOINER) after the opening brace of a fill-in Cutling inserted, `{⁠Name}`.
    /// With `marked`, only such braces are fill-ins, so braces a person types (LaTeX, "Hello {name}") stay text.
    static let marker: Character = "\u{2060}"

    /// A fill-in or stamp as Cutling stores it: `{`, the marker, the body, `}`.
    static func marked(_ body: String) -> String { "{\(marker)\(body)}" }

    /// Parses `source`. `markdown` keeps backslash escapes for the Markdown
    /// parser and reads labels through them; plain text turns `\{` into `{`.
    /// `marked` reads only braces that carry `marker` (Cutling's own storage); without it every brace counts,
    /// as Raycast and Alfred write theirs.
    init(_ source: String, markdown: Bool = false, marked: Bool = false) {
        pieces = Self.parse(source, markdown: markdown, marked: marked)
    }

    // MARK: Questions

    /// Every piece, inside every arm of every If, in reading order.
    private var allPieces: [Piece] {
        var out: [Piece] = []
        func walk(_ pieces: [Piece]) {
            for piece in pieces {
                out.append(piece)
                if case .branch(let arms) = piece { for arm in arms { walk(arm.pieces) } }
            }
        }
        walk(pieces)
        return out
    }

    var hasTokens: Bool {
        pieces.contains { if case .text = $0 { false } else { true } }
    }

    /// Unique fields in the order they first appear, in every arm of every If. A blank an If, a lookup or a shortcut's
    /// input reads but the text never types is asked for too, where it is first read; a lookup's keys are its choices.
    var fields: [Field] { collectFields(values: nil) }

    /// The fields the person is asked for with these values: only the arms of each If that would be typed.
    /// Unfilled blanks read as their default, so the Otherwise arm stands until a value decides.
    func liveFields(_ values: [String: String]) -> [Field] { collectFields(values: values) }

    private func collectFields(values: [String: String]?) -> [Field] {
        let all = allPieces
        var keys = Set<String>()
        var lookupKeys: [String: [String]] = [:]
        for piece in all {
            switch piece {
            case .field(let field, _): keys.insert(field.key)
            case .lookup(let lookup): lookupKeys[Field.key(lookup.subject), default: []] += lookup.rows.map(\.key)
            default: break
            }
        }
        // The values each If compares a subject with: two or more make a blank nobody wrote a choice.
        var compared: [String: [String]] = [:]
        for case .branch(let arms) in all {
            for arm in arms {
                guard let condition = arm.condition, !condition.isClock else { continue }
                switch condition.test {
                case .equals(let value), .notEquals(let value):
                    if !(compared[Field.key(condition.subject)] ?? []).contains(value) { compared[Field.key(condition.subject), default: []].append(value) }
                default: break
                }
            }
        }
        let effective = values.map { effectiveValues($0) }
        var seen = Set<String>()
        var out: [Field] = []
        func add(_ field: Field) {
            guard seen.insert(field.key).inserted else { return }
            if field.options.isEmpty, field.shortcut == nil, let options = lookupKeys[field.key], !options.isEmpty {
                out.append(Field(label: field.label, options: options, suggest: field.suggest))
            } else {
                out.append(field)
            }
        }
        /// A subject nobody wrote as a blank becomes one.
        func addSubject(_ subject: String) {
            let key = Field.key(subject)
            guard !keys.contains(key), !keys.contains(Field.shortcutKey(subject)) else { return }
            let options = compared[key] ?? []
            add(Field(label: subject, options: options.count > 1 ? options : []))
        }
        func walk(_ pieces: [Piece]) {
            for piece in pieces {
                switch piece {
                case .field(let field, _):
                    if let input = field.shortcut?.input { addSubject(input) }
                    add(field)
                case .lookup(let lookup):
                    addSubject(lookup.subject)
                case .branch(let arms):
                    for arm in arms {
                        if let condition = arm.condition, !condition.isClock { addSubject(condition.subject) }
                    }
                    if let effective {
                        if let arm = Self.chosen(arms, effective, now: Context().now) { walk(arm.pieces) }
                    } else {
                        for arm in arms { walk(arm.pieces) }
                    }
                default: break
                }
            }
        }
        walk(pieces)
        return out
    }

    /// `values` with each unfilled blank at its default (a choice's first option), as rendering types them.
    func effectiveValues(_ values: [String: String]) -> [String: String] {
        var out = values
        for field in collectFields(values: nil) where out[field.key] == nil {
            out[field.key] = field.options.first ?? ""
        }
        return out
    }

    var usesClipboard: Bool {
        allPieces.contains {
            switch $0 {
            case .clipboard, .info(.clipboardLink), .info(.clipboardEmail): true
            default: false
            }
        }
    }

    /// The counters this cutling uses, each once, so a use moves each on by one.
    var counters: [String] {
        var out: [String] = []
        for case .info(.counter(let name)) in allPieces where !out.contains(name) { out.append(name) }
        return out
    }

    /// The Shortcut results this cutling types, each once.
    var shortcuts: [Field] { fields.filter { $0.shortcut != nil } }

    /// Whether this cutling decides anything (an If or a lookup).
    var decides: Bool {
        allPieces.contains { switch $0 { case .branch, .lookup: true; default: false } }
    }

    // MARK: Deciding

    /// A subject's value: the blank with that label, else the Shortcut result with that name; empty when neither has one.
    static func value(of subject: String, in values: [String: String]) -> String {
        values[Field.key(subject)] ?? values[Field.shortcutKey(subject)] ?? ""
    }

    /// The same text, ignoring case, accents and the spaces around it.
    static func same(_ a: String, _ b: String) -> Bool {
        a.trimmingCharacters(in: .whitespacesAndNewlines)
            .compare(b.trimmingCharacters(in: .whitespacesAndNewlines), options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
    }

    static func holds(_ condition: Condition, _ values: [String: String], now: Date, calendar: Calendar = .autoupdatingCurrent) -> Bool {
        let subject = condition.subject.lowercased()
        if subject == "day" {
            let weekday = calendar.component(.weekday, from: now)
            func isDay(_ name: String) -> Bool {
                switch name.lowercased().trimmingCharacters(in: .whitespaces) {
                case "weekend": return calendar.isDateInWeekend(now)
                case "weekday": return !calendar.isDateInWeekend(now)
                case let name:
                    let english = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"]
                    if let index = english.firstIndex(of: name) { return index + 1 == weekday }
                    let symbols = calendar.weekdaySymbols.map { $0.lowercased() }
                    return symbols.firstIndex(of: name).map { $0 + 1 == weekday } ?? false
                }
            }
            switch condition.test {
            case .equals(let name): return isDay(name)
            case .notEquals(let name): return !isDay(name)
            default: return false
            }
        }
        if subject == "time" {
            let minutes = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
            switch condition.test {
            case .before(let limit): return minutes < limit
            case .after(let limit): return minutes >= limit
            default: return false
            }
        }
        let value = Self.value(of: condition.subject, in: values)
        switch condition.test {
        case .equals(let wanted): return same(value, wanted)
        case .notEquals(let wanted): return !same(value, wanted)
        case .contains(let part): return !part.isEmpty && value.range(of: part, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        case .empty: return value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .notEmpty: return !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .before, .after: return false
        }
    }

    /// The arm an If types: the first whose condition holds, else its Otherwise, else none.
    static func chosen(_ arms: [Arm], _ values: [String: String], now: Date, calendar: Calendar = .autoupdatingCurrent) -> Arm? {
        arms.first { arm in arm.condition.map { holds($0, values, now: now, calendar: calendar) } ?? true }
    }

    /// What a lookup types: the row whose key matches its subject's value, else the `*` row, else nothing.
    static func value(of lookup: Lookup, in values: [String: String]) -> String {
        let key = value(of: lookup.subject, in: values)
        return lookup.rows.first { same($0.key, key) }?.value ?? lookup.fallback ?? ""
    }

    /// The value an info token takes in this context.
    static func value(_ info: Info, _ context: Context) -> String {
        let locale = context.locale
        switch info {
        case .weekNumber:
            var calendar = Calendar(identifier: .iso8601)
            calendar.timeZone = context.timeZone
            return String(calendar.component(.weekOfYear, from: context.now))
        case .timeZone:
            return context.timeZone.localizedName(for: .shortGeneric, locale: locale) ?? context.timeZone.identifier
        case .greeting:
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = context.timeZone
            let hour = calendar.component(.hour, from: context.now)
            return hour >= 5 && hour < 12 ? String(localized: "Good morning")
                : hour >= 12 && hour < 18 ? String(localized: "Good afternoon") : String(localized: "Good evening")
        case .language:
            return locale.language.languageCode.flatMap { locale.localizedString(forLanguageCode: $0.identifier) } ?? ""
        case .country:
            return locale.region.flatMap { locale.localizedString(forRegionCode: $0.identifier) } ?? ""
        case .currency:
            return locale.currency?.identifier ?? ""
        case .clipboardLink, .clipboardEmail:
            guard let text = context.clipboard, !text.isEmpty,
                  let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else { return "" }
            for match in detector.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                guard let url = match.url else { continue }
                let isMail = url.scheme == "mailto"
                if info == .clipboardEmail, isMail { return String(url.absoluteString.dropFirst("mailto:".count)) }
                if info == .clipboardLink, !isMail { return (text as NSString).substring(with: match.range) }
            }
            return ""
        case .counter(let name):
            return String(context.counters[name] ?? 1)
        }
    }

    // MARK: Rendering

    /// The calendar Ifs on the day and time read, in the context's time zone.
    private static func calendar(_ context: Context) -> Calendar {
        var calendar = context.locale.calendar
        calendar.timeZone = context.timeZone
        return calendar
    }

    /// The finished text and how many characters sit after `{cursor}` (nil without one).
    /// `escape` is applied to everything the tokens produce (Markdown escaping for Formatted cutlings).
    func render(_ context: Context, escape: (String) -> String = { $0 }) -> (text: String, charactersAfterCursor: Int?) {
        var text = ""
        var cursorMark: Int?
        let decided = effectiveValues(context.values ?? [:])
        let calendar = Self.calendar(context)
        func emit(_ pieces: [Piece]) {
            for piece in pieces {
                switch piece {
                case .text(let literal):
                    text += literal
                case .field(let field, let source):
                    if let values = context.values {
                        text += escape(values[field.key] ?? field.options.first ?? "")
                    } else if let latest = context.latest[field.key] {
                        text += escape(latest)
                    } else {
                        text += source
                    }
                case .stamp(let stamp):
                    text += escape(Self.format(stamp, context))
                case .cursor:
                    if cursorMark == nil { cursorMark = text.count }
                case .clipboard:
                    text += context.clipboard.map(escape) ?? "{clipboard}"
                case .info(let info):
                    text += escape(Self.value(info, context))
                case .branch(let arms):
                    if let arm = Self.chosen(arms, decided, now: context.now, calendar: calendar) { emit(arm.pieces) }
                case .lookup(let lookup):
                    text += escape(Self.value(of: lookup, in: decided))
                }
            }
        }
        emit(pieces)
        return (text, cursorMark.map { text.count - $0 })
    }

    /// The cutling split at its fields, for the keyboard to type piece by piece. Each If types the arm its values
    /// choose now (unfilled blanks at their defaults), so the sentence is rebuilt as values come in.
    func chunks(_ context: Context) -> [Chunk] {
        var out: [Chunk] = []
        func append(_ string: String) {
            guard !string.isEmpty else { return }
            if case .text(let previous)? = out.last {
                out[out.count - 1] = .text(previous + string)
            } else {
                out.append(.text(string))
            }
        }
        let decided = effectiveValues(context.values ?? [:])
        let calendar = Self.calendar(context)
        var seenCursor = false
        func emit(_ pieces: [Piece]) {
            for piece in pieces {
                switch piece {
                case .text(let literal): append(literal)
                case .field(let field, _): out.append(.field(field))
                case .stamp(let stamp): append(Self.format(stamp, context))
                case .cursor:
                    if !seenCursor { out.append(.cursor); seenCursor = true }
                case .clipboard: append(context.clipboard ?? "")
                case .info(let info): append(Self.value(info, context))
                case .branch(let arms):
                    if let arm = Self.chosen(arms, decided, now: context.now, calendar: calendar) { emit(arm.pieces) }
                case .lookup(let lookup): append(Self.value(of: lookup, in: decided))
                }
            }
        }
        emit(pieces)
        return out
    }

    // MARK: Dates

    static func format(_ stamp: Stamp, _ context: Context) -> String {
        var calendar = context.locale.calendar
        calendar.timeZone = context.timeZone
        var date = context.now
        for step in stamp.offset {
            date = calendar.date(byAdding: step.unit.component, value: step.amount, to: date) ?? date
        }
        let formatter = DateFormatter()
        formatter.locale = stamp.locale.map { Locale(identifier: $0) } ?? context.locale
        formatter.timeZone = context.timeZone
        formatter.calendar = calendar
        func style(_ s: Stamp.Style, fallback: DateFormatter.Style) -> DateFormatter.Style {
            switch s {
            case .short: .short
            case .medium: .medium
            case .long: .long
            case .full: .full
            case .standard, .pattern: fallback
            }
        }
        if case .pattern(let pattern) = stamp.style {
            // A written pattern means fixed digits and the Gregorian year, as ISO dates expect.
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.calendar.timeZone = context.timeZone
            formatter.dateFormat = pattern
            return formatter.string(from: date)
        }
        switch stamp.kind {
        case .date:
            formatter.dateStyle = style(stamp.style, fallback: .medium)
            formatter.timeStyle = .none
        case .time:
            formatter.dateStyle = .none
            formatter.timeStyle = style(stamp.style, fallback: .short)
        case .datetime:
            formatter.dateStyle = style(stamp.style, fallback: .medium)
            formatter.timeStyle = style(stamp.style == .standard ? .short : stamp.style, fallback: .short)
        case .day:
            formatter.setLocalizedDateFormatFromTemplate("EEEE")
        }
        return formatter.string(from: date)
    }

    // MARK: Parsing

    /// Longest token body read; longer braces are text.
    static let maxTokenLength = 120
    /// A lookup's whole table is one token.
    static let maxLookupLength = 4000
    static let maxLabelLength = 40

    /// A token as read, before the Ifs are folded: a piece, or one of the If markers with the text it was written as.
    private enum Raw {
        case piece(Piece)
        case open(Condition, source: String)
        case elseIf(Condition?, source: String)
        case close(source: String)
    }

    private static func parse(_ source: String, markdown: Bool, marked: Bool) -> [Piece] {
        var raws: [Raw] = []
        var literal = ""
        func flush() {
            if !literal.isEmpty { raws.append(.piece(.text(literal))); literal = "" }
        }
        var i = source.startIndex
        while i < source.endIndex {
            let ch = source[i]
            if ch == "\\", let next = source.index(i, offsetBy: 1, limitedBy: source.endIndex), next < source.endIndex,
               source[next] == "{" || source[next] == "}" {
                // An escaped brace is never a token.
                if markdown { literal += "\\" }
                literal.append(source[next])
                i = source.index(after: next)
                continue
            }
            if ch == "{", let close = closingBrace(in: source, from: i, limit: tokenLimit(in: source, brace: i)),
               let bodyStart = Self.bodyStart(in: source, brace: i, close: close, marked: marked),
               let raw = token(String(source[bodyStart..<close]), markdown: markdown, source: String(source[i...close])) {
                flush()
                if case .piece(.field(let field, _)) = raw {
                    raws.append(.piece(.field(field, source: String(source[i...close]))))
                } else {
                    raws.append(raw)
                }
                i = source.index(after: close)
                continue
            }
            literal.append(ch)
            i = source.index(after: i)
        }
        flush()
        return fold(balanced(raws))
    }

    /// If markers that open nothing or are never closed are text, as written.
    private static func balanced(_ raws: [Raw]) -> [Raw] {
        var out = raws
        var open: [[Int]] = []  // each open If: its own index, then its Otherwise markers
        for (index, raw) in raws.enumerated() {
            switch raw {
            case .open: open.append([index])
            case .elseIf(_, let source):
                if open.isEmpty { out[index] = .piece(.text(source)) } else { open[open.count - 1].append(index) }
            case .close(let source):
                if open.isEmpty { out[index] = .piece(.text(source)) } else { open.removeLast() }
            case .piece: break
            }
        }
        for unclosed in open {
            for index in unclosed {
                switch raws[index] {
                case .open(_, let source), .elseIf(_, let source): out[index] = .piece(.text(source))
                default: break
                }
            }
        }
        return out
    }

    /// Balanced markers folded into Ifs, neighbouring text joined.
    private static func fold(_ raws: [Raw]) -> [Piece] {
        var index = 0
        func sequence() -> [Piece] {
            var out: [Piece] = []
            func append(_ piece: Piece) {
                if case .text(let next) = piece, case .text(let previous)? = out.last {
                    out[out.count - 1] = .text(previous + next)
                } else {
                    out.append(piece)
                }
            }
            while index < raws.count {
                switch raws[index] {
                case .piece(let piece):
                    append(piece)
                    index += 1
                case .open(let condition, _):
                    index += 1
                    var arms = [Arm(condition: condition, pieces: sequence())]
                    while index < raws.count, case .elseIf(let next, _) = raws[index] {
                        index += 1
                        arms.append(Arm(condition: next, pieces: sequence()))
                    }
                    index += 1  // End If
                    out.append(.branch(arms))
                case .elseIf, .close:
                    return out
                }
            }
            return out
        }
        return sequence()
    }

    /// How far a brace's body may run: a lookup carries its whole table, everything else is short.
    private static func tokenLimit(in source: String, brace: String.Index) -> Int {
        var rest = source[source.index(after: brace)...]
        if rest.first == marker { rest = rest.dropFirst() }
        return rest.prefix(7).lowercased() == "#lookup" ? maxLookupLength : maxTokenLength
    }

    /// Where a token's body begins: after the brace, and after the marker when only marked braces count.
    private static func bodyStart(in source: String, brace: String.Index, close: String.Index, marked: Bool) -> String.Index? {
        let start = source.index(after: brace)
        guard marked else { return start }
        guard start < close, source[start] == marker else { return nil }
        return source.index(after: start)
    }

    private static func fieldOf(_ piece: Piece) -> Field {
        if case .field(let field, _) = piece { return field }
        preconditionFailure("not a field")
    }

    /// The `}` that closes the brace at `open`, on the same line, with no brace between.
    private static func closingBrace(in source: String, from open: String.Index, limit: Int) -> String.Index? {
        var j = source.index(after: open)
        var length = 0
        while j < source.endIndex, length <= limit {
            let c = source[j]
            if c == "}" { return j }
            if c == "{" || c == "\n" || c == "\r" { return nil }
            j = source.index(after: j)
            length += 1
        }
        return nil
    }

    /// Reads a brace body, or nil when it is ordinary text such as code or JSON.
    private static func token(_ rawBody: String, markdown: Bool, source: String) -> Raw? {
        let body = (markdown ? unescapeMarkdown(rawBody) : rawBody).trimmingCharacters(in: .whitespaces)
        guard !body.isEmpty else { return nil }
        let lower = body.lowercased()
        if lower == "/if" { return .close(source: source) }
        if lower == ":else" { return .elseIf(nil, source: source) }
        if lower.hasPrefix(":else if ") {
            return condition(String(body.dropFirst(":else if ".count))).map { .elseIf($0, source: source) }
        }
        if lower.hasPrefix("#if ") {
            return condition(String(body.dropFirst("#if ".count))).map { .open($0, source: source) }
        }
        if lower.hasPrefix("#lookup ") {
            return lookup(String(body.dropFirst("#lookup ".count))).map { .piece(.lookup($0)) }
        }
        if lower.hasPrefix("shortcut "), let attributes = attributes(String(body.dropFirst("shortcut ".count))),
           let name = attributes["name"]?.trimmingCharacters(in: .whitespaces), !name.isEmpty {
            let input = attributes["input"]?.trimmingCharacters(in: .whitespaces)
            let ref = ShortcutRef(name: name, input: input?.isEmpty == false ? input : nil, fresh: attributes["fresh"].flatMap { duration($0) })
            return .piece(.field(Field(label: name, options: [], shortcut: ref), source: ""))
        }
        return piece(body, rawBody: rawBody, lower: lower).map { .piece($0) }
    }

    private static func piece(_ body: String, rawBody: String, lower: String) -> Piece? {
        switch lower {
        case "cursor": return .cursor
        case "clipboard": return .clipboard
        case "week": return .info(.weekNumber)
        case "timezone": return .info(.timeZone)
        case "greeting": return .info(.greeting)
        case "language": return .info(.language)
        case "country": return .info(.country)
        case "currency": return .info(.currency)
        case "clipboard:link": return .info(.clipboardLink)
        case "clipboard:email": return .info(.clipboardEmail)
        case "counter": return .info(.counter(""))
        default: break
        }
        if lower.hasPrefix("counter:") {
            let name = body.dropFirst("counter:".count).trimmingCharacters(in: .whitespaces)
            return .info(.counter(name))
        }
        if let stamp = stamp(body) { return .stamp(stamp) }
        if let piece = raycastToken(body) { return piece }
        // A blank touches both braces, as people write `{Name}`; code spaces them: `{ return x }`.
        guard rawBody.first?.isWhitespace == false, rawBody.last?.isWhitespace == false else { return nil }
        return field(body).map { .field($0, source: "") }
    }

    /// `date`, `time`, `datetime` or `day`, then offsets such as `+3d -1w`, then `:style` or `:pattern`.
    private static func stamp(_ body: String) -> Stamp? {
        var head = body
        var styleText: String?
        if let colon = body.firstIndex(of: ":") {
            head = String(body[..<colon])
            styleText = String(body[body.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
        }
        var scanner = Substring(head.trimmingCharacters(in: .whitespaces))
        let name = scanner.prefix { $0.isLetter }
        guard let kind = Stamp.Kind(rawValue: name.lowercased()) else { return nil }
        scanner = scanner.dropFirst(name.count)
        guard let offsets = offsets(scanner) else { return nil }
        var stamp = Stamp(kind: kind, offset: offsets)
        if let styleText {
            guard !styleText.isEmpty else { return nil }
            stamp.style = style(styleText)
        }
        return stamp
    }

    private static func style(_ text: String) -> Stamp.Style {
        switch text.lowercased() {
        case "short": .short
        case "medium": .medium
        case "long": .long
        case "full": .full
        default: .pattern(text)
        }
    }

    /// Parses `+3d -1w +2h` (spaces optional); nil when anything else is there.
    private static func offsets<S: StringProtocol>(_ text: S) -> [Offset]? {
        var out: [Offset] = []
        var rest = Substring(text)
        while true {
            rest = rest.drop { $0 == " " }
            guard let sign = rest.first else { return out }
            guard sign == "+" || sign == "-" else { return nil }
            rest = rest.dropFirst().drop { $0 == " " }
            let digits = rest.prefix { $0.isASCII && $0.isNumber }
            guard !digits.isEmpty, let amount = Int(digits) else { return nil }
            rest = rest.dropFirst(digits.count)
            let unitText = rest.prefix { $0.isLetter }
            guard let unit = Offset.Unit(unitText) else { return nil }
            rest = rest.dropFirst(unitText.count)
            out.append(Offset(amount: sign == "-" ? -amount : amount, unit: unit))
        }
    }

    /// Raycast's own forms, so pasted Raycast snippets work:
    /// `{argument name="Name" default="x" options="a, b"}` and `{date format="yyyy-MM-dd" offset="+3d"}`.
    private static func raycastToken(_ body: String) -> Piece? {
        let lower = body.lowercased()
        let isArgument = lower.hasPrefix("argument")
        let stampKind = Stamp.Kind.allCasesForRaycast.first { lower.hasPrefix($0.rawValue + " ") }
        guard isArgument || stampKind != nil else { return nil }
        let head = isArgument ? "argument" : stampKind!.rawValue
        let attributes = attributes(String(body.dropFirst(head.count)))
        guard let attributes else { return nil }
        if isArgument {
            let label = attributes["name"] ?? "Text"
            var options = attributes["options"].map { $0.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } } ?? []
            if let fallback = attributes["default"] {
                options.removeAll { $0 == fallback }
                options.insert(fallback, at: 0)
            }
            return .field(Field(label: label, options: options, suggest: attributes["suggest"].flatMap(FillInValueKind.init(rawValue:))), source: "")
        }
        guard let stampKind else { return nil }
        var stamp = Stamp(kind: stampKind)
        if let offset = attributes["offset"] {
            guard let parsed = offsets(offset) else { return nil }
            stamp.offset = parsed
        }
        if let format = attributes["format"], !format.isEmpty { stamp.style = style(format) }
        if let locale = attributes["locale"], !locale.isEmpty { stamp.locale = locale }
        return .stamp(stamp)
    }

    /// `key="value"` pairs; nil when the text is anything else.
    private static func attributes(_ text: String) -> [String: String]? {
        var out: [String: String] = [:]
        var rest = Substring(text)
        while true {
            rest = rest.drop { $0 == " " }
            if rest.isEmpty { return out }
            let key = rest.prefix { $0.isLetter }
            guard !key.isEmpty else { return nil }
            rest = rest.dropFirst(key.count).drop { $0 == " " }
            guard rest.first == "=" else { return nil }
            rest = rest.dropFirst().drop { $0 == " " }
            guard let quote = rest.first, quote == "\"" || quote == "“" || quote == "”" else { return nil }
            rest = rest.dropFirst()
            guard let end = rest.firstIndex(where: { $0 == "\"" || $0 == "”" || $0 == "“" }) else { return nil }
            out[key.lowercased()] = String(rest[..<end])
            rest = rest[rest.index(after: end)...]
        }
    }

    /// `Label` or `Label: default` or `Label: one | two | three`.
    private static func field(_ body: String) -> Field? {
        var label = body
        var options: [String] = []
        if let colon = body.firstIndex(of: ":") {
            label = String(body[..<colon]).trimmingCharacters(in: .whitespaces)
            options = body[body.index(after: colon)...]
                .split(separator: "|", omittingEmptySubsequences: false)
                .map { $0.trimmingCharacters(in: .whitespaces) }
            if options.allSatisfy(\.isEmpty) { options = [] }
        }
        guard isLabel(label) else { return nil }
        return Field(label: label, options: options)
    }

    /// `Plan is "Pro"`, `Plan is not Pro`, `Note contains urgent`, `Name is empty`, `Name is not empty`,
    /// `day is weekend`, `day is Monday`, `time before 12:00`, `time after 17:00`; nil when it is none of them.
    static func condition(_ text: String) -> Condition? {
        let lower = text.lowercased()
        let operators: [(String, (String) -> Condition.Test?)] = [
            (" is not empty", { $0.isEmpty ? .notEmpty : nil }),
            (" is empty", { $0.isEmpty ? .empty : nil }),
            (" is not ", { .notEquals($0) }),
            (" is ", { .equals($0) }),
            (" contains ", { .contains($0) }),
            (" before ", { clockMinutes($0).map { .before($0) } }),
            (" after ", { clockMinutes($0).map { .after($0) } }),
        ]
        // The leftmost operator wins; at one place the longer (listed first) does, unless what follows it does not fit
        // (`Note is empty please` is an `is` test of "empty please"), when the next one there is tried.
        var found: [(range: Range<String.Index>, order: Int, make: (String) -> Condition.Test?)] = []
        for (order, (word, make)) in operators.enumerated() {
            let padded = lower + " "
            guard let range = padded.range(of: word) else { continue }
            found.append((range.lowerBound..<min(range.upperBound, lower.endIndex), order, make))
        }
        guard let leftmost = found.map(\.range.lowerBound).min() else { return nil }
        for candidate in found.filter({ $0.range.lowerBound == leftmost }).sorted(by: { $0.order < $1.order }) {
            let subject = String(text[..<candidate.range.lowerBound]).trimmingCharacters(in: .whitespaces)
            var value = String(text[candidate.range.upperBound...]).trimmingCharacters(in: .whitespaces)
            if value.count >= 2, let first = value.first, let last = value.last, "\"“”'‘’".contains(first), "\"“”'‘’".contains(last) {
                value = String(value.dropFirst().dropLast())
            }
            guard !subject.isEmpty, isLabel(subject) else { return nil }
            guard let test = candidate.make(value) else { continue }
            let condition = Condition(subject: subject, test: test)
            switch test {
            case .before, .after: return subject.lowercased() == "time" ? condition : nil
            default: return subject.lowercased() == "time" ? nil : condition
            }
        }
        return nil
    }

    /// `12:00`, `9:30`, `17` as minutes after midnight.
    private static func clockMinutes(_ text: String) -> Int? {
        let parts = text.split(separator: ":")
        guard (1...2).contains(parts.count), let hour = Int(parts[0]), (0...24).contains(hour) else { return nil }
        let minute = parts.count == 2 ? Int(parts[1]) : 0
        guard let minute, (0..<60).contains(minute) else { return nil }
        return hour * 60 + minute
    }

    /// `30m`, `1h`, `2d` as seconds.
    private static func duration(_ text: String) -> TimeInterval? {
        let digits = text.prefix { $0.isNumber }
        guard let amount = Double(digits), amount > 0 else { return nil }
        switch text.dropFirst(digits.count).lowercased() {
        case "m", "min": return amount * 60
        case "h", "": return amount * 3600
        case "d": return amount * 86400
        default: return nil
        }
    }

    /// `Courier: JNE = jne.co.id | J&T = jet.co.id | * = our page`; `\|` and `\=` keep a bar or an equals sign.
    static func lookup(_ text: String) -> Lookup? {
        guard let colon = text.firstIndex(of: ":") else { return nil }
        let subject = String(text[..<colon]).trimmingCharacters(in: .whitespaces)
        guard isLabel(subject) else { return nil }
        var rows: [Lookup.Row] = []
        var fallback: String?
        for row in split(String(text[text.index(after: colon)...]), at: "|") {
            let cells = split(row, at: "=", limit: 1)
            guard cells.count == 2 else { continue }
            let key = cells[0].trimmingCharacters(in: .whitespaces), value = cells[1].trimmingCharacters(in: .whitespaces)
            if key == "*" { fallback = value } else if !key.isEmpty { rows.append(.init(key: key, value: value)) }
        }
        guard !rows.isEmpty || fallback != nil else { return nil }
        return Lookup(subject: subject, rows: rows, fallback: fallback)
    }

    /// Splits at `separator` where it is not escaped with a backslash, and unescapes it in the parts.
    private static func split(_ text: String, at separator: Character, limit: Int = .max) -> [String] {
        var parts: [String] = []
        var current = ""
        var escaping = false
        for ch in text {
            if escaping {
                if ch != separator { current.append("\\") }
                current.append(ch); escaping = false; continue
            }
            if ch == "\\" { escaping = true; continue }
            if ch == separator, parts.count < limit { parts.append(current); current = ""; continue }
            current.append(ch)
        }
        if escaping { current.append("\\") }
        parts.append(current)
        return parts
    }

    /// The token Cutling writes for a lookup, escaping what would end a row.
    static func lookupToken(_ lookup: Lookup) -> String {
        func cell(_ text: String) -> String {
            text.replacingOccurrences(of: "|", with: "\\|").replacingOccurrences(of: "=", with: "\\=")
        }
        var rows = lookup.rows.map { "\(cell($0.key)) = \(cell($0.value))" }
        if let fallback = lookup.fallback { rows.append("* = \(cell(fallback))") }
        return "#lookup \(lookup.subject): " + rows.joined(separator: " | ")
    }

    /// The body Cutling writes for a condition.
    static func conditionText(_ condition: Condition) -> String {
        func quoted(_ text: String) -> String { "\"\(text)\"" }
        func clock(_ minutes: Int) -> String { "\(minutes / 60):" + (minutes % 60 < 10 ? "0" : "") + "\(minutes % 60)" }
        switch condition.test {
        case .equals(let value): return "\(condition.subject) is \(condition.isClock ? value : quoted(value))"
        case .notEquals(let value): return "\(condition.subject) is not \(condition.isClock ? value : quoted(value))"
        case .contains(let value): return "\(condition.subject) contains \(quoted(value))"
        case .empty: return "\(condition.subject) is empty"
        case .notEmpty: return "\(condition.subject) is not empty"
        case .before(let minutes): return "time before \(clock(minutes))"
        case .after(let minutes): return "time after \(clock(minutes))"
        }
    }

    /// The body Cutling writes for a Shortcut result.
    static func shortcutText(_ ref: ShortcutRef) -> String {
        func clean(_ text: String) -> String { text.replacingOccurrences(of: "\"", with: "'") }
        var out = "shortcut name=\"\(clean(ref.name))\""
        if let input = ref.input { out += " input=\"\(clean(input))\"" }
        if let fresh = ref.fresh {
            let minutes = Int(fresh / 60)
            out += minutes % 1440 == 0 ? " fresh=\"\(minutes / 1440)d\"" : minutes % 60 == 0 ? " fresh=\"\(minutes / 60)h\"" : " fresh=\"\(minutes)m\""
        }
        return out
    }

    /// Words a person would write for a blank, never code: `{Name}`, `{Order #}`, `{名前}`.
    static func isLabel(_ label: String) -> Bool {
        guard (1...maxLabelLength).contains(label.count),
              let first = label.unicodeScalars.first,
              CharacterSet.alphanumerics.contains(first)
        else { return false }
        let allowed = CharacterSet.alphanumerics
            .union(.whitespaces)
            .union(CharacterSet(charactersIn: "-_.'’#/&()?!,"))
            .union(.nonBaseCharacters)
        return label.unicodeScalars.allSatisfy { allowed.contains($0) }
    }

    /// `\_` -> `_`: Formatted cutlings store Markdown, which escapes punctuation.
    private static func unescapeMarkdown(_ text: String) -> String {
        var out = ""
        var escaping = false
        for ch in text {
            if escaping { out.append(ch); escaping = false; continue }
            if ch == "\\" { escaping = true; continue }
            out.append(ch)
        }
        if escaping { out.append("\\") }
        return out
    }
}

nonisolated private extension Placeholders.Stamp.Kind {
    static let allCasesForRaycast: [Self] = [.datetime, .date, .time, .day]
}
