//
//  FillInRules.swift
//  CutlingKeyboard, CutlingMessages
//
//  The rules of a fill-in that the keyboard and the Messages app share, so both run one copy: the session, how the
//  sentence trims to fit, the finished text, and the values offered for a blank. Each surface draws them its own way
//  (FillInPanel.swift for the keyboard, CutlingMessages/MessagesFill.swift for Messages).
//  Full account: docs/fill-ins.md
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation
import NaturalLanguage

/// One cutling waiting for its blanks. Saved in the App Group, because iOS may tear the keyboard
/// down while the person types in their own keyboard.
struct FillSession: Codable, Equatable {
    var cutlingID: UUID
    /// The cutling's text in pieces, stamps already dated.
    var chunks: [Placeholders.Chunk]
    /// Each blank once, in order.
    var fields: [Placeholders.Field]
    var index = 0
    var values: [String: String] = [:]
    /// Everything the person typed into the app for these blanks, in order, removed when the text goes in.
    var typed = ""
    /// The text before the cursor when the person left to type on their own keyboard.
    var anchor: String?
    var smartSpacing: Bool
    var startedAt = Date()
    /// Blanks whose value came from a suggestion (the clock's dates): never remembered as a recent value. nil in a session
    /// saved by an earlier keyboard, which still decodes.
    var suggested: Set<String>? = nil
    /// The cutling's marked text and the clipboard it was started with, so the sentence and the blanks can be rebuilt as
    /// values come in (`refresh()`); nil in a session saved by an earlier keyboard, which then keeps its first sentence.
    var source: String? = nil
    var clipboard: String? = nil
    /// Shortcut results filled from their fresh latest value: never asked for, never remembered.
    var auto: Set<String>? = nil
    /// The field it was started in (`documentIdentifier`), so a keyboard hidden and shown again keeps the session only in
    /// that field, or after leaving for the person's own keyboard; nil in a session saved by an earlier keyboard.
    var document: UUID? = nil
    /// The last 40 characters before the cursor when the session started: iOS 17 gives the same field a new
    /// `documentIdentifier` when the keyboard comes back (after a paste prompt, for one), so the text tells the field too.
    var contextTail: String? = nil
    /// When the session was last saved: a keyboard process that iOS restarted (on iOS 17, around a read of the pasteboard)
    /// times the gap from here, as a running one times it from when it hid.
    var savedAt: Date? = nil

    /// Whether a keyboard shown again carries on with this session: it left for the person's own keyboard, or it is back
    /// in the same field (the same identifier, or the same text before the cursor), and is under `lifetime` old. Any
    /// other field starts clean, since Return there would type this cutling where the person never asked for it.
    func survivesHide(into document: UUID?, before: String?, hiddenFor: TimeInterval, now: Date = Date()) -> Bool {
        guard now.timeIntervalSince(startedAt) < Self.lifetime else { return false }
        if anchor != nil { return true }
        if let mine = self.document, mine == document { return true }
        let tail = contextTail ?? ""
        // Started in an empty field and back to an empty one moments later: the keyboard went away and came back (a paste
        // prompt on iOS 17 does this), not a move to another field, which takes longer.
        if tail.isEmpty { return (before ?? "").isEmpty && hiddenFor < 30 }
        return before?.hasSuffix(tail) == true
    }

    var field: Placeholders.Field? { fields.indices.contains(index) ? fields[index] : nil }
    var isLast: Bool { index >= fields.count - 1 }

    /// In the App Group so a test seed can clear a session left from an earlier run.
    static let storeKey = "keyboardFillSession"
    private static var defaults: UserDefaults? { UserDefaults(suiteName: "group.com.matsuokengo.Cutling") }
    /// A session older than this is dropped rather than resumed.
    static let lifetime: TimeInterval = 15 * 60

    /// Rebuilds the sentence and the blanks for the values so far: each If asks only for the blanks of the arm its values
    /// choose, and a Shortcut result whose input blank was just filled takes its fresh latest value for that input.
    mutating func refresh() {
        guard let source else { return }
        let template = Placeholders(source, marked: true)
        // A latest value put in for one input goes when its input changes; the fresh value for the new input takes its place.
        for key in auto ?? [] { values[key] = nil }
        var filled: Set<String> = []
        for (key, value) in ShortcutResults.fresh(template.fields, values: values) where (values[key] ?? "").isEmpty {
            values[key] = value
            filled.insert(key)
        }
        auto = filled
        let current = field?.key
        chunks = template.chunks(.now(values: values, clipboard: clipboard ?? ""))
        fields = template.liveFields(values).filter { !filled.contains($0.key) }
        index = current.flatMap { key in fields.firstIndex { $0.key == key } } ?? min(index, max(fields.count - 1, 0))
    }

    /// Every blank's value as the finished text types it: what was given, else the blank's default.
    var finishedValues: [String: String] {
        var out = values
        for field in fields where out[field.key] == nil { out[field.key] = field.options.first ?? "" }
        return out
    }

    /// The values the person gave, to offer next time: never a suggestion (a clock date, a found or shared value) and
    /// never a Shortcut result's latest value.
    var rememberedValues: [String: String] {
        let skip = (suggested ?? []).union(auto ?? [])
        return finishedValues.filter { !$0.value.isEmpty && !skip.contains($0.key) }
    }

    static func load() -> FillSession? {
        guard let data = defaults?.data(forKey: storeKey),
              let session = try? JSONDecoder().decode(FillSession.self, from: data),
              Date().timeIntervalSince(session.startedAt) < lifetime
        else { return nil }
        return session
    }

    static func save(_ session: FillSession?) {
        if var session {
            session.savedAt = Date()
            guard let data = try? JSONEncoder().encode(session) else { return }
            defaults?.set(data, forKey: storeKey)
        } else {
            defaults?.removeObject(forKey: storeKey)
        }
    }

    /// What was typed after `anchor`, read from the text before the cursor.
    static func typed(after anchor: String, in context: String) -> String? {
        if anchor.isEmpty { return context }
        // The app may hand over only part of the text; a shorter end still finds the spot.
        for length in stride(from: anchor.count, through: min(anchor.count, 4), by: -4) {
            let probe = String(anchor.suffix(length))
            if let range = context.range(of: probe, options: .backwards) {
                return String(context[range.upperBound...])
            }
        }
        return nil
    }

    /// The word just before the cursor, allowing one space after it, and the characters it takes up.
    static func wordTypedFirst(in context: String) -> (word: String, length: Int)? {
        var text = Substring(context)
        var length = 0
        if text.last == " " { text = text.dropLast(); length = 1 }
        let word = String(text.reversed().prefix { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "'" || $0 == "’" }.reversed())
        guard !word.isEmpty, word.count <= FillInMemory.maxValueLength else { return nil }
        return (word, length + word.count)
    }
}

/// The sentence of a fill-in as a row shows it: the waiting blank always whole, whole words dropped from the far
/// end of the longer side when it does not fit.
enum FillInSentence {
    /// A word of the sentence, or another blank, kept whole.
    enum Piece {
        case word(String)
        case field(Placeholders.Field)
        case ellipsis
    }

    /// One way to show the sentence: some words dropped before and after the blank.
    struct Trim {
        var before: [Piece]
        var after: [Piece]
    }

    /// Where the waiting blank first appears in the sentence.
    private static func activeIndex(_ session: FillSession) -> Int? {
        guard let key = session.field?.key else { return nil }
        return session.chunks.firstIndex { if case .field(let f) = $0 { return f.key == key }; return false }
    }

    /// The bar is one line, so each side of the blank never shows more than this many characters: a 10,000-character
    /// cutling is cut to it before the tokenizer runs and before every shortening of it is built for ViewThatFits.
    private static let sideLimit = 160

    /// The pieces nearest the blank, and whether the side was longer than `sideLimit` and lost its far end.
    private static func pieces(_ chunks: ArraySlice<Placeholders.Chunk>, keepingEnd: Bool) -> (pieces: [Piece], cut: Bool) {
        var out: [Piece] = []
        var cut = false
        var room = sideLimit
        for chunk in keepingEnd ? Array(chunks.reversed()) : Array(chunks) {
            guard room > 0 else { cut = true; break }
            var piecesHere: [Piece] = []
            switch chunk {
            case .text(let whole):
                // Words keep the gap after them (spaces, punctuation), so dropping one never glues its neighbours.
                // The tokenizer finds the words of scripts without spaces too: Japanese, Chinese, Thai.
                let run = keepingEnd ? String(whole.suffix(room)) : String(whole.prefix(room))
                if run.count < whole.count { cut = true }
                room -= run.count
                let text = run.replacingOccurrences(of: "\n", with: " ")
                let tokenizer = NLTokenizer(unit: .word)
                tokenizer.string = text
                var starts: [String.Index] = []
                tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in starts.append(range.lowerBound); return true }
                // The first piece also holds what comes before the first word.
                starts = starts.isEmpty ? [] : [text.startIndex] + starts.dropFirst()
                for (i, start) in starts.enumerated() {
                    piecesHere.append(.word(String(text[start..<(i + 1 < starts.count ? starts[i + 1] : text.endIndex)])))
                }
                if starts.isEmpty, !text.isEmpty { piecesHere.append(.word(text)) }
            case .field(let field):
                piecesHere.append(.field(field))
                room -= field.label.count
            case .cursor: break
            }
            out = keepingEnd ? piecesHere + out : out + piecesHere
        }
        return (out, cut)
    }

    /// Every way to show the sentence, from whole to shortest, dropping one word at a time from the far
    /// end of the longer side; ViewThatFits takes the first that fits the row.
    static func trims(_ session: FillSession) -> [Trim] {
        let index = activeIndex(session)
        let (fullBefore, limitedBefore) = pieces(index.map { session.chunks[..<$0] } ?? session.chunks[...], keepingEnd: true)
        let (fullAfter, limitedAfter) = pieces(index.map { session.chunks[($0 + 1)...] } ?? [], keepingEnd: false)
        // An ellipsis marks only a side that lost words, to the limit or to the row, and sits right against the last word kept.
        func shown(_ before: [Piece], _ after: [Piece]) -> Trim {
            let cutBefore = limitedBefore || before.count < fullBefore.count
            let cutAfter = limitedAfter || after.count < fullAfter.count
            var shownAfter = after
            if cutAfter, case .word(let last)? = shownAfter.last {
                shownAfter[shownAfter.count - 1] = .word(last.trimmingCharacters(in: .whitespaces))
            }
            return Trim(before: (cutBefore ? [.ellipsis] : []) + before, after: shownAfter + (cutAfter ? [.ellipsis] : []))
        }
        var before = fullBefore
        var after = fullAfter
        var out = [shown(before, after)]
        while !before.isEmpty || !after.isEmpty {
            if before.count >= after.count, !before.isEmpty { before.removeFirst() } else if !after.isEmpty { after.removeLast() } else { before.removeFirst() }
            out.append(shown(before, after))
        }
        return out
    }

    /// The whole sentence as VoiceOver reads it, values in place.
    static func spoken(_ session: FillSession) -> String {
        session.chunks.map { chunk -> String in
            switch chunk {
            case .text(let text): return text
            case .field(let field): return session.values[field.key] ?? field.label
            case .cursor: return ""
            }
        }.joined()
    }
}

enum FillInText {
    /// Whether typing `first` right after `last` takes a space between them. Japanese and Chinese run
    /// words and sentences together, so a space never sits next to their characters or punctuation
    /// (as Apple's keyboards do); Korean and Thai are written with spaces and keep them.
    static func spaceBetween(_ last: Character, _ first: Character) -> Bool {
        if last.isWhitespace || first.isWhitespace || "([{\"'“‘/@#$-".contains(last) || ".,;:!?)]}…".contains(first) { return false }
        return !(runsTogether(last) || runsTogether(first))
    }

    /// Han, kana, CJK punctuation and the full-width and half-width forms.
    private static func runsTogether(_ character: Character) -> Bool {
        guard let scalar = character.unicodeScalars.first?.value else { return false }
        switch scalar {
        case 0x3000...0x30FF, 0x31F0...0x31FF, 0x3400...0x4DBF, 0x4E00...0x9FFF, 0xF900...0xFAFF, 0xFE30...0xFE4F, 0xFF00...0xFFEF, 0x20000...0x2FFFF: return true
        default: return false
        }
    }


    /// The finished text, and how many UTF-16 units come after `{cursor}` (nil when there is none).
    static func render(_ chunks: [Placeholders.Chunk], values: [String: String]) -> (text: String, afterCursor: Int?) {
        var text = ""
        var afterCursor: Int?
        for chunk in chunks {
            let piece: String
            switch chunk {
            case .text(let t): piece = t
            case .field(let field): piece = values[field.key] ?? field.options.first ?? ""
            case .cursor:
                if afterCursor == nil { afterCursor = 0 }
                continue
            }
            text += piece
            if let after = afterCursor { afterCursor = after + cursorLength(piece) }
        }
        return (text, afterCursor)
    }

    /// The `adjustTextPosition(byCharacterOffset:)` offset that steps back over `text`.
    static func cursorLength(_ text: String) -> Int { text.utf16.count }
}

/// A value offered for the waiting blank.
struct FillInValueChoice: Identifiable {
    let text: String
    var chosen = false
    /// A suggestion's mark, drawn before the value: the calendar for the clock's dates.
    var mark: String? = nil
    var id: String { text }
}

enum FillInValues {
    /// The clock's dates a Date blank offers: Today, Tomorrow and In a Week.
    static func clockDates() -> [FillInSuggestion] {
        FillInSuggestions.clockDates(now: FillInClock.now, locale: .autoupdatingCurrent, timeZone: .autoupdatingCurrent)
    }

    /// What the waiting blank offers, at most `room` values: a choice's options, or the current value, values found in
    /// copied text, values Fill a Cutling shared, the clock's dates, the blank's options, then values used before.
    static func choices(for session: FillSession, room: Int, looked: [FillInCandidate] = [], shared: [FillInSharedValues.Entry] = []) -> [FillInValueChoice] {
        guard let field = session.field else { return [] }
        let current = session.values[field.key]
        if field.options.count > 1 {
            let chosen = current ?? field.options[0]
            var out = field.options.map { FillInValueChoice(text: $0, chosen: $0 == chosen) }
            if let current, !field.options.contains(current) { out.insert(FillInValueChoice(text: current, chosen: true), at: 0) }
            return out
        }
        // A Date blank offers Today, Tomorrow and In a Week first, as the date each types.
        let clock = field.valueKind == .date && FillInShared.suggestDates ? clockDates() : []
        let kind = field.valueKind
        let fromCopied = looked.filter { $0.kind == kind }.map(\.value)
        let fromShared = shared.filter { $0.kind == kind }.map(\.value)
        let fromScreen = Set(shared.filter { $0.kind == kind && $0.picture == true }.map(\.value))
        var texts: [String] = []
        for text in [current].compactMap({ $0 }) + fromCopied + fromShared + clock.map(\.value) + field.options + FillInMemory.recent(for: field) where !texts.contains(text) {
            texts.append(text)
        }
        return texts.prefix(room).map { text in
            let mark = fromCopied.contains(text) ? "doc.on.clipboard" : fromScreen.contains(text) ? "viewfinder" : fromShared.contains(text) ? "square.and.arrow.up" : clock.contains { $0.value == text } ? "calendar" : nil
            return FillInValueChoice(text: text, chosen: text == current, mark: mark)
        }
    }

    /// Whether `value` for the waiting blank is a suggestion (a clock date, a found or shared value), used but never remembered.
    static func isSuggestion(_ value: String, for field: Placeholders.Field, looked: [FillInCandidate] = [], shared: [FillInSharedValues.Entry] = []) -> Bool {
        field.shortcut != nil || (field.valueKind == .date && clockDates().contains { $0.value == value })
            || looked.contains { $0.value == value } || shared.contains { $0.value == value }
    }
}
