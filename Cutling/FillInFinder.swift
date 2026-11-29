//
//  FillInFinder.swift
//  Cutling
//
//  Text in, the values a blank could take out: emails, phones, addresses, dates, order numbers and amounts found
//  on the device by rules and Apple's data detectors (the newer `DataDetector` where the OS has it, `NSDataDetector`
//  below), plus a name read from a recipient line. `fill` then says which blanks a value may fill: only one sure
//  value of the blank's kind, never one read from a picture. Pure functions: no UI, nothing stored, no model.
//  Full account: docs/plans/smart-fill-ins/README.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation
#if canImport(DataDetection)
import DataDetection
#endif

struct FillInCandidate: Equatable, Sendable {
    /// Where the text came from. A picture also holds sidebars and chat lists, so its values are only listed.
    enum Route: String, Sendable { case text, selection, copied, shared, picture, clock, structure }
    var kind: FillInValueKind
    /// What the blank would hold: a date is the day written in the person's locale.
    var value: String
    /// The words it was found in, for the row's second line.
    var quote: String
    /// 0 is a value the text labels as its kind; 1 is a weaker reading of it (a tracking number for an order number); 2 is a guess from a
    /// window's header or title, listed and never filled (a web page's heading is not always a person).
    var rank = 0
    var route: Route
    /// The day a date value means, for its weekday.
    var date: Date? = nil
    /// The SF Symbol of the app it was read from, for the row's disc; nil takes the route's.
    var glyph: String? = nil
}

nonisolated enum FillInFinder {
    /// The languages a picture is read in: every language the person reads (Settings' preferred list) that the text
    /// recogniser supports, theirs first, then the rest it supports, so a message in any of them comes back as words.
    /// Vision reads US English alone unless told otherwise (`RecognizeTextRequest().recognitionLanguages` is `en-US`).
    static func readingLanguages(supported: [String], preferred: [String] = Locale.preferredLanguages) -> [String] {
        func base(_ id: String) -> String { Locale(identifier: id).language.languageCode?.identifier ?? id }
        var out: [String] = []
        for want in preferred {
            if let exact = supported.first(where: { $0.caseInsensitiveCompare(want) == .orderedSame })
                ?? supported.first(where: { base($0) == base(want) }), !out.contains(exact) { out.append(exact) }
        }
        return out + supported.filter { !out.contains($0) }
    }

    /// Text longer than this is cut, at a word.
    static let maxCharacters = 8_000

    // MARK: Finding

    /// Every value of the kinds below in `text`. `now` is the document's date for words like "next Friday";
    /// the detectors below macOS and iOS 26 take no document date and read them against the clock.
    /// `modern: false` runs the detector of macOS 15 and iOS 17 on any OS, for the tests.
    /// `own` holds the person's own values (their email, phone, address), which are never offered.
    static func find(in text: String, route: FillInCandidate.Route, now: Date = Date(), locale: Locale = .autoupdatingCurrent,
                     timeZone: TimeZone = .autoupdatingCurrent, own: Set<String> = [],
                     modern: Bool = true) async -> [FillInCandidate] {
        let text = cut(text)
        guard !text.isEmpty else { return [] }
        let ns = text as NSString
        var claimed: [NSRange] = []
        var out: [FillInCandidate] = []
        func add(_ kind: FillInValueKind, _ value: String, _ range: NSRange, rank: Int = 0, claim: Bool = true, date: Date? = nil) {
            let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty, !own.contains(normal(value)) else { return }
            if claim { claimed.append(range) }
            guard !out.contains(where: { $0.kind == kind && normal($0.value) == normal(value) }) else { return }
            out.append(FillInCandidate(kind: kind, value: value, quote: quote(in: ns, range), rank: rank, route: route, date: date))
        }

        // Rules first: the detectors read order and tracking numbers as phone numbers.
        for (pattern, rank, group) in orderRules {
            for match in pattern.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
                let range = match.range(at: group)
                let value = ns.substring(with: range)
                guard value.contains(where: \.isNumber) else { continue }
                add(.order, value, range, rank: rank)
            }
        }
        for match in amountRule.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            add(.amount, ns.substring(with: match.range), match.range)
        }
        for match in emailRule.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            add(.email, ns.substring(with: match.range), match.range)
        }

        var hits = await detect(text, now: now, locale: locale, timeZone: timeZone, modern: modern)
        // A detector reads "due 3 Dec 2026" as today: a lead word before a number is taken off and the rest read again.
        for (i, hit) in hits.enumerated() where hit.kind == .date {
            let parts = hit.text.split(separator: " ", maxSplits: 1)
            guard parts.count == 2, parts[0].allSatisfy(\.isLetter), parts[1].first?.isNumber == true else { continue }
            let rest = String(parts[1])
            if let again = await detect(rest, now: now, locale: locale, timeZone: timeZone, modern: modern).first(where: { $0.kind == .date }) {
                hits[i] = Hit(kind: .date, range: NSRange(location: hit.range.location + (hit.text as NSString).length - (rest as NSString).length,
                                                          length: (rest as NSString).length), text: rest, date: again.date)
            }
        }
        for hit in hits {
            guard !claimed.contains(where: { NSIntersectionRange($0, hit.range).length > 0 }) else { continue }
            switch hit.kind {
            case .phone:
                let digits = hit.text.filter(\.isNumber).count
                if (7...15).contains(digits) { add(.phone, hit.text, hit.range, claim: false) }
            case .address:
                add(.address, hit.text, hit.range, claim: false)
            case .date:
                guard let date = hit.date else { continue }
                add(.date, dayText(date, locale: locale, timeZone: timeZone), hit.range, claim: false, date: date)
            default:
                break
            }
        }
        return out
    }

    /// The values to leave out: each saved cutling's whole text, written as `find`'s `own` compares them.
    static func own(fromCutlingTexts texts: [String]) -> Set<String> {
        Set(texts.map(normal).filter { !$0.isEmpty })
    }

    private struct Hit { let kind: FillInValueKind; let range: NSRange; let text: String; let date: Date? }

    /// Phone numbers, addresses and dates by the best detector the OS has.
    private static func detect(_ text: String, now: Date, locale: Locale, timeZone: TimeZone, modern: Bool) async -> [Hit] {
        let ns = text as NSString
        #if canImport(DataDetection)
        if modern, #available(macOS 26.0, iOS 26.0, *) {
            var options = DataDetector.Options()
            options.documentDate = now
            options.documentTimeZone = timeZone
            options.documentLanguageCode = locale.language.languageCode
            options.documentRegion = locale.region
            var hits: [Hit] = []
            for await match in text.dataDetectorMatches([.phoneNumber, .postalAddress, .calendarEvent], options: options) {
                guard let swiftRange = match.range else { continue }
                let range = NSRange(swiftRange, in: text)
                let words = String(text[swiftRange])
                switch match.details {
                case .phoneNumber: hits.append(Hit(kind: .phone, range: range, text: words, date: nil))
                case .postalAddress: hits.append(Hit(kind: .address, range: range, text: words, date: nil))
                case .calendarEvent(let event): hits.append(Hit(kind: .date, range: range, text: words, date: event.startDate))
                default: break
                }
            }
            return hits
        }
        #endif
        let types: NSTextCheckingResult.CheckingType = [.date, .address, .phoneNumber]
        guard let detector = try? NSDataDetector(types: types.rawValue) else { return [] }
        return detector.matches(in: text, range: NSRange(location: 0, length: ns.length)).compactMap { match in
            let words = ns.substring(with: match.range)
            switch match.resultType {
            case .phoneNumber: return Hit(kind: .phone, range: match.range, text: words, date: nil)
            case .address: return Hit(kind: .address, range: match.range, text: words, date: nil)
            case .date: return Hit(kind: .date, range: match.range, text: words, date: match.date)
            default: return nil
            }
        }
    }

    /// `text` cut at `maxCharacters`, back to the last space so no word is split.
    static func cut(_ text: String) -> String {
        guard text.count > maxCharacters else { return text }
        let head = text.prefix(maxCharacters)
        guard let space = head.lastIndex(where: \.isWhitespace) else { return String(head) }
        return String(head[..<space])
    }

    /// Letters and digits only, lower case: two writings of one value compare equal.
    static func normal(_ value: String) -> String {
        String(value.lowercased().filter { $0.isLetter || $0.isNumber })
    }

    private static func dayText(_ date: Date, locale: Locale, timeZone: TimeZone) -> String {
        var calendar = locale.calendar
        calendar.timeZone = timeZone
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }

    /// The words around a find, from whole words, for the row's second line.
    private static func quote(in text: NSString, _ range: NSRange) -> String {
        let start = max(0, range.location - 28)
        let end = min(text.length, range.location + range.length + 28)
        var piece = text.substring(with: NSRange(location: start, length: end - start))
            .replacingOccurrences(of: "\n", with: " ")
        if start > 0, let space = piece.firstIndex(of: " ") { piece = String(piece[piece.index(after: space)...]) }
        if end < text.length, let space = piece.lastIndex(of: " ") { piece = String(piece[..<space]) }
        return piece.trimmingCharacters(in: .whitespaces)
    }

    // MARK: Rules

    private static func regex(_ pattern: String) -> NSRegularExpression {
        // The patterns are literals in this file; a bad one is a programming error caught by the tests.
        try! NSRegularExpression(pattern: pattern, options: [.caseInsensitive])
    }

    /// (pattern, rank, capture group). A `#` and an id; a code with a dash and digits (not glued to Latin letters, so
    /// "A-20481を" still reads); a number after a word for order; a long number after a word for tracking.
    private static let orderRules: [(NSRegularExpression, Int, Int)] = [
        (regex(#"#\s?([A-Z0-9][A-Z0-9-]{3,})"#), 0, 1),
        (regex(#"(?<![A-Z0-9-])([A-Z]{1,5}-\d[A-Z0-9-]{2,})(?![A-Z0-9-])"#), 0, 1),
        (regex(#"(?:order|invoice|ticket|booking|reservation|pesanan|nomor|注文番号|予約番号)(?:\s+(?:number|no\.?|nomor))?\s*[:#]?\s*([A-Z0-9][A-Z0-9-]{3,})"#), 0, 1),
        (regex(#"(?:tracking|resi|awb)(?:\s+(?:number|no\.?|nomor))?\s*[:#]?\s*([A-Z0-9]{8,})"#), 1, 1),
    ]

    private static let amountRule = regex(
        #"(?:(?<![A-Z])(?:Rp\.?|IDR|USD|EUR|GBP|JPY|SGD|MYR|S\$|US\$|RM)|[$€£¥₹₩])\s?\d[\d.,]*\d|\d[\d.,]*\d\s?(?:USD|EUR|IDR|GBP|JPY|円|ドル|ユーロ)"#)

    private static let emailRule = regex(#"[A-Z0-9._%+\-]+@[A-Z0-9\-]+(?:\.[A-Z0-9\-]+)+"#)

    // MARK: Names

    private static let honorifics: Set<String> = ["dr", "dr.", "prof", "prof.", "bu", "ibu", "pak", "bapak", "mas", "mbak", "kak",
                                                  "mr", "mr.", "mrs", "mrs.", "ms", "ms.", "mx", "sir", "madam", "sdr", "sdr."]

    /// The name a recipient line holds, as a first name and as the full name: "Sari Wulandari <sari@example.com>" gives
    /// Sari and Sari Wulandari; "bu.sari@example.com" gives Sari. nil for a phone number, a list or nothing.
    static func recipientName(_ line: String) -> (first: String, full: String)? {
        var text = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if let open = text.firstIndex(of: "<") { text = String(text[..<open]).trimmingCharacters(in: .whitespaces) }
        guard !line.contains(","), !line.contains(";") else { return nil }
        if text.isEmpty, let at = line.firstIndex(of: "@"), let open = line.firstIndex(of: "<") {
            text = String(line[line.index(after: open)..<at])
        }
        if let paren = text.firstIndex(of: "(") { text = String(text[..<paren]).trimmingCharacters(in: .whitespaces) }
        if let at = text.firstIndex(of: "@") {
            let local = text[..<at].filter { !$0.isNumber }
            text = local.split(whereSeparator: { ".-_".contains($0) }).map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
        }
        for suffix in ["様", "さん", "殿"] where text.hasSuffix(suffix) { text = String(text.dropLast(suffix.count)) }
        guard let firstLetter = text.first(where: { $0.isLetter || $0.isNumber }), firstLetter.isLetter else { return nil }
        var words = text.split(whereSeparator: \.isWhitespace).map(String.init)
        while let head = words.first, honorifics.contains(head.lowercased()) { words.removeFirst() }
        guard let first = words.first, first.contains(where: \.isLetter) else { return nil }
        return (first, words.joined(separator: " "))
    }

    /// The words that are an app's or a list's own and never a person: a header or a title that is one of these names no one.
    private static let notAChat: Set<String> = ["whatsapp", "telegram", "instagram", "tiktok", "messages", "message", "messenger", "discord", "slack", "chats", "chat",
        "inbox", "direct", "new message", "search", "mail", "notes", "untitled", "home", "settings", "all", "unread", "archived", "requests", "primary",
        "general", "threads", "activity", "friends", "for you", "following", "profile", "calls", "status", "channels", "people", "meetings", "back"]

    /// The person or group a conversation is with, from a window title or a header: "Sari Wulandari - Workspace - Slack",
    /// "@sari | Discord", "Sari • Chats" give Sari. nil when what the header holds is an app's or a list's name, a sentence, or a count.
    static func chatName(_ header: String) -> (first: String, full: String)? {
        var text = header.trimmingCharacters(in: .whitespacesAndNewlines)
        for separator in [" • ", " | ", " – ", " — ", " - ", " · "] {
            if let range = text.range(of: separator) { text = String(text[..<range.lowerBound]) }
        }
        text = text.trimmingCharacters(in: CharacterSet(charactersIn: "@# \n"))
        guard !text.isEmpty, text.count <= 40, !notAChat.contains(text.lowercased()), !text.contains("?"), !text.contains("@"),
              text.split(whereSeparator: \.isWhitespace).count <= 4, !text.unicodeScalars.contains(where: { $0.properties.numericType == .decimal }) else { return nil }
        return recipientName(text)
    }

    // MARK: Filling

    /// The blanks (by `Field.key`) a value may fill: one whose kind has exactly one sure candidate. Candidates read from a
    /// picture fill only when `pictures` is true (an iPhone screenshot drawn filled and offered with Copy, never typed; the Mac
    /// and iPad never pass it); candidates of a weaker rank count only when no stronger one exists; two forms of one name
    /// ("Sari", "Sari Wulandari") are one candidate, filled as the shortest. A kind wanted by two blanks fills neither.
    static func fill(_ blanks: [Placeholders.Field], with candidates: [FillInCandidate], pictures: Bool = false) -> [String: String] {
        var wanting: [FillInValueKind: [String]] = [:]
        for field in blanks {
            guard let kind = field.valueKind, !(wanting[kind] ?? []).contains(field.key) else { continue }
            wanting[kind, default: []].append(field.key)
        }
        var out: [String: String] = [:]
        for (kind, keys) in wanting where keys.count == 1 {
            let usable = candidates.filter { $0.kind == kind && (pictures || $0.route != .picture) && $0.rank < 2 }
            guard let best = usable.map(\.rank).min() else { continue }
            var values = usable.filter { $0.rank == best }.map(\.value)
            if kind == .name { values = distinctNames(values) }
            if values.count == 1 { out[keys[0]] = values[0] }
        }
        return out
    }

    /// Names with the longer forms of a shorter name dropped ("Sari Wulandari" after "Sari").
    private static func distinctNames(_ names: [String]) -> [String] {
        let byLength = names.sorted { $0.count < $1.count }
        var out: [String] = []
        for name in byLength {
            let lower = name.lowercased()
            if !out.contains(where: { lower == $0.lowercased() || lower.hasPrefix($0.lowercased() + " ") }) { out.append(name) }
        }
        return out
    }
}
