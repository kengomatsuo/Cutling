//
//  CutlingWords.swift
//  Cutling
//
//  The words a cutling is about, so the cutling that fits what a person is writing rises to the front: on the keyboard from the
//  words before the cursor, in the Mac picker from the search and from text just copied. Four sources, all on this device:
//  the cutling's own name and text, the words typed just before it was picked (learned here), the words Apple's model wrote for
//  it once in the app (CutlingWordsModel.swift, 16 languages on Apple Intelligence devices), and words the person added.
//  Matching is plain word matching, so it runs inside the keyboard with no model loaded and works in every language.
//  The extra words live in the App Group's `Lists/words.json`, apart from the synced cutlings: they stay on this device.
//  Full account: docs/research/ondevice-ml/README.md, card ASG121
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation
import NaturalLanguage

/// What this device knows about one cutling beyond its text.
nonisolated struct CutlingWordEntry: Codable, Equatable, Sendable {
    /// Words typed just before the cutling was picked, newest first.
    var learned: [String] = []
    /// Words Apple's model wrote, and the text they were written for.
    var model: [String] = []
    var modelFor: String? = nil
    /// Words the person added and removed in the editor.
    var added: [String] = []
    var removed: [String] = []
    /// The name was made by Cutling (the keyboard's clock name, a Mac copy's first words), so Apple's model may name it once.
    var autoNamed: Bool? = nil
    /// Apple's model has named it; it is never named again.
    var modelNamed: Bool? = nil
    /// The person hid the editor's Suggested Blanks for this cutling.
    var blanksDismissed: Bool? = nil

    /// The words the editor lists as the cutling's: added and learned, less the removed, without repeats.
    var shown: [String] {
        var seen = Set(removed)
        return (added + learned).filter { seen.insert($0).inserted }
    }

    /// The words Apple's model wrote that the person has neither kept (added) nor dismissed (removed): offered as
    /// suggestions, and matched only once kept, as Apple's generative AI guidance keeps people in control of generated content.
    var suggested: [String] {
        var seen = Set((removed + added).map(CutlingWords.fold))
        return model.filter { seen.insert(CutlingWords.fold($0)).inserted }
    }

    var isEmpty: Bool { learned.isEmpty && model.isEmpty && added.isEmpty && removed.isEmpty && autoNamed == nil && modelNamed == nil && blanksDismissed == nil }
}

nonisolated enum CutlingWords {
    /// Most learned words a cutling keeps.
    static let learnedLimit = 24
    /// How many words before the cursor are read.
    static let contextWords = 8
    /// Turned off in Settings: nothing is learned or suggested from words.
    static let enabledKey = "suggestByWords"
    static var enabled: Bool { UserDefaults(suiteName: appGroupID)?.object(forKey: enabledKey) as? Bool ?? true }

    private static let fileName = "words.json"

    // MARK: Storage

    static func url(in listsDirectory: URL) -> URL { listsDirectory.appendingPathComponent(fileName) }

    static func load(from listsDirectory: URL) -> [UUID: CutlingWordEntry] {
        guard let data = try? Data(contentsOf: url(in: listsDirectory)),
              let decoded = try? JSONDecoder().decode([UUID: CutlingWordEntry].self, from: data) else { return [:] }
        return decoded
    }

    /// Reads, changes and writes the file in one coordinated step, so the keyboard and the app never lose each other's words.
    static func change(in listsDirectory: URL, notify: Bool = true, _ body: (inout [UUID: CutlingWordEntry]) -> Void) {
        let target = url(in: listsDirectory)
        var error: NSError?
        unsafe NSFileCoordinator().coordinate(writingItemAt: target, options: .forMerging, error: &error) { url in
            var all = (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode([UUID: CutlingWordEntry].self, from: $0) } ?? [:]
            let before = all
            body(&all)
            all = all.filter { !$0.value.isEmpty }
            guard all != before, let data = try? JSONEncoder().encode(all) else { return }
            try? data.write(to: url, options: .atomic)
        }
        if notify { post() }
    }

    static let changedNotification = "com.matsuokengo.Cutling.wordsChanged"

    static func post() {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             CFNotificationName(changedNotification as CFString), nil, nil, true)
    }

    /// Words typed before a cutling was picked join its learned words.
    static func learn(_ context: String, for id: UUID, in listsDirectory: URL) {
        guard enabled else { return }
        let words = tokens(lastWords(of: context))
        guard !words.isEmpty else { return }
        change(in: listsDirectory) { all in
            var entry = all[id] ?? CutlingWordEntry()
            let fresh = words.filter { !entry.removed.contains($0) }
            entry.learned = Array((fresh + entry.learned.filter { !fresh.contains($0) }).prefix(learnedLimit))
            all[id] = entry
        }
    }

    // MARK: Words

    /// The text before the cursor from the end of `typed`, the end of the last text the keyboard typed: a cutling's own words say
    /// what it is, not what the person is writing, so ranking them put the cutling just typed (or its nearest twin) back on top.
    static func personsWords(in before: String, after typed: String?) -> String {
        guard let typed, !typed.isEmpty else { return before }
        if let range = before.range(of: typed, options: .backwards) { return String(before[range.upperBound...]) }
        // The field shows less than `typed` (a short window, or a new line inside the cutling): all of it is the cutling's.
        return typed.hasSuffix(before) ? "" : before
    }

    /// The last `contextWords` words of the text before the cursor.
    static func lastWords(of context: String) -> String {
        let tail = String(context.suffix(400))
        var ranges: [Range<String.Index>] = []
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = tail
        tokenizer.enumerateTokens(in: tail.startIndex..<tail.endIndex) { range, _ in ranges.append(range); return true }
        guard let first = ranges.suffix(contextWords).first else { return "" }
        return String(tail[first.lowerBound...])
    }

    private static let blank = try! NSRegularExpression(pattern: "\\{[^{}]*\\}")

    /// The words of a text, folded for matching: lower case, no accents, no numbers or addresses, no blanks, no repeats.
    /// One-letter words are dropped except in scripts written without spaces, where a letter is often a word.
    static func tokens(_ text: String) -> [String] {
        let source = text.contains("{") ? blank.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: " ") : text
        // Text in scripts with spaces is split on its spaces and marks, which is what Apple's tokenizer does for them at a
        // twentieth of the time; Thai, Chinese, Japanese and Korean go to the tokenizer, which knows their words.
        guard source.unicodeScalars.contains(where: unspaced) else {
            var out: [String] = []
            var seen = Set<String>()
            for piece in source.split(whereSeparator: { !($0.isLetter || $0.isNumber || $0 == "'" || $0 == "’" || $0 == "-" || $0 == "@" || $0 == "/" || $0.unicodeScalars.contains { CharacterSet.nonBaseCharacters.contains($0) }) }) {
                let word = fold(String(piece)).trimmingCharacters(in: CharacterSet(charactersIn: "'’-"))
                guard word.count > 1, !word.contains(where: { $0.isNumber || $0 == "@" || $0 == "/" }) else { continue }
                if seen.insert(word).inserted { out.append(word) }
            }
            return out
        }
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = source
        var out: [String] = []
        var seen = Set<String>()
        tokenizer.enumerateTokens(in: source.startIndex..<source.endIndex) { range, _ in
            let word = fold(String(source[range]))
            guard !word.isEmpty, !word.contains(where: { $0.isNumber || $0 == "@" || $0 == "/" }),
                  word.count > 1 || word.unicodeScalars.contains(where: unspaced) else { return true }
            if seen.insert(word).inserted { out.append(word) }
            return true
        }
        return out
    }

    /// Most keywords a person adds to one cutling, and the longest one, in characters: the keyboard holds every cutling's
    /// words in memory (77 MB for the whole extension), and a keyword is a word or two, not a text.
    static let maxAddedWords = 30
    static let maxWordLength = 40

    /// What a person typed in a keyword field, as the keywords it holds: commas, semicolons and their CJK forms part
    /// them (the field is one line: Return ends a keyword), so "home, rumah" is two; each is trimmed and cut to `maxWordLength`.
    static func keywords(in draft: String) -> [String] {
        draft.split(whereSeparator: { ",;、，；".contains($0) })
            .map { String($0.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxWordLength)) }
            .filter { !$0.isEmpty }
    }

    /// What a word is trimmed of, built once: building the union for every word held the keyboard's word index at a full CPU
    /// core for over 20 s with 5,000 cutlings (sampled on the iOS 27.2 simulator, CharacterSet.union under fold).
    private static let trimmed: CharacterSet = .punctuationCharacters.union(.symbols).union(.whitespacesAndNewlines)

    static func fold(_ word: String) -> String {
        if word.utf8.allSatisfy({ ($0 >= 0x61 && $0 <= 0x7A) || $0 == 0x2D }) { return word }
        if word.allSatisfy(\.isASCII) {
            return word.lowercased().trimmingCharacters(in: trimmed)
        }
        return word.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .trimmingCharacters(in: trimmed)
    }

    /// Scripts written without spaces between words: Thai, Lao, Myanmar, Khmer, and Chinese, Japanese and Korean.
    static func unspaced(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x0E00...0x0EFF, 0x1000...0x109F, 0x1780...0x17FF, 0x2E80...0x9FFF, 0xAC00...0xD7AF, 0xF900...0xFAFF, 0x20000...0x2FA1F: true
        default: false
        }
    }
}

/// Every cutling's words in one look-up, built when the list or the words change. Under a megabyte for thousands of cutlings.
nonisolated struct CutlingWordIndex: Sendable {
    private struct Hit: Sendable { var slot: Int32; var weight: Float }
    private var postings: [String: [Hit]] = [:]
    private var ids: [UUID] = []
    private var count = 0

    static let empty = CutlingWordIndex()

    /// Weight of a word by where it came from: one the person added counts most, one learned from their typing next.
    private enum Source: Float { case own = 1, learned = 1.6, added = 2 }

    init() {}

    /// `texts` are each text cutling's id and its name and text.
    init(texts: [(id: UUID, text: String)], entries: [UUID: CutlingWordEntry]) {
        count = texts.count
        ids = texts.map(\.id)
        for (slot, item) in texts.enumerated() { autoreleasepool {
            let entry = entries[item.id]
            var best: [String: Float] = [:]
            func put(_ words: [String], _ source: Source) {
                for word in words where !(entry?.removed.contains(word) ?? false) { best[word] = max(best[word] ?? 0, source.rawValue) }
            }
            put(CutlingWords.tokens(item.text), .own)
            if let entry {
                // The model's words count once the person keeps them, as added words; until then they are only offered.
                put(entry.learned, .learned)
                // Split as typed text is, so a keyword of two words ("home address") matches either word.
                put(entry.added.flatMap(CutlingWords.tokens), .added)
            }
            for (word, weight) in best { postings[word, default: []].append(Hit(slot: Int32(slot), weight: weight)) }
        } }
    }

    /// The cutlings that fit the text, best first, at most `limit`. A word in more than a third of the cutlings (once there are
    /// six or more) says nothing about any of them and is skipped; the rest count by how rare they are. A cutling must share
    /// `minWords` words with the text (two for a copied message, where one shared word such as "number" is chance), and score at
    /// least half the best one's, so a weak match never rides along under a strong one.
    func rank(_ text: String, limit: Int, minWords: Int = 1) -> [UUID] {
        guard count > 0, limit > 0 else { return [] }
        var scores: [Int32: (score: Float, words: Int)] = [:]
        for word in CutlingWords.tokens(text) {
            guard let hits = postings[word] else { continue }
            if count >= 6, hits.count * 3 > count { continue }
            let rarity = log(1 + Float(count) / Float(hits.count))
            for hit in hits {
                let old = scores[hit.slot] ?? (0, 0)
                scores[hit.slot] = (old.score + rarity * hit.weight, old.words + 1)
            }
        }
        let kept = scores.filter { $0.value.words >= minWords }
        guard let best = kept.values.map(\.score).max() else { return [] }
        return kept.filter { $0.value.score >= best / 2 }
            .sorted { $0.value.score != $1.value.score ? $0.value.score > $1.value.score : $0.key < $1.key }
            .prefix(limit).map { ids[Int($0.key)] }
    }
}

#if !WORDS_TEST
import Combine

/// The one live index every surface reads (keyboard, Mac picker, editors): rebuilt off the main thread when the cutlings or the
/// words change, here or in another process.
@MainActor
final class CutlingWordsLive: ObservableObject {
    static let shared = CutlingWordsLive(store: .shared)

    @Published private(set) var index = CutlingWordIndex.empty
    @Published private(set) var entries: [UUID: CutlingWordEntry] = [:]
    /// Counts rebuilds, so a list derived from the index knows when to derive again.
    private(set) var version = 0
    let listsDirectory: URL
    private let store: CutlingStore
    private var watch: AnyCancellable?
    private var generation = 0
    private static let rebuildQueue = DispatchQueue(label: "com.matsuokengo.Cutling.words", qos: .utility)

    init(store: CutlingStore) {
        self.store = store
        listsDirectory = store.listsDirectory
        // The list's later changes only: a published value is sent once on subscribing, and that one arrived 250 ms after the
        // build below, building every text's words a second time on the keyboard's main thread while it was appearing.
        watch = store.$cutlings
            .dropFirst()
            .debounce(for: .milliseconds(250), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in self?.rebuild() }
        let observer = unsafe UnsafeRawPointer(Unmanaged.passUnretained(self).toOpaque())
        unsafe CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(), observer,
            { _, observer, _, _, _ in
                guard let observer = unsafe observer else { return }
                let live = unsafe Unmanaged<CutlingWordsLive>.fromOpaque(observer).takeUnretainedValue()
                DispatchQueue.main.async { live.rebuild() }
            },
            CutlingWords.changedNotification as CFString, nil, .deliverImmediately)
        wordsFileDate = wordsFileDateOnDisk
        rebuild()
    }

    /// The words file's date when the index was last built from it, so the keyboard's appearing does not build again what
    /// its start has just built.
    private var wordsFileDate: Date?

    private var wordsFileDateOnDisk: Date? {
        (try? CutlingWords.url(in: listsDirectory).resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }

    /// Builds again when the words file changed on disk since the last build here: a keyboard woken from suspension missed the
    /// notice another process posted.
    func rebuildIfChangedOnDisk() {
        let date = wordsFileDateOnDisk
        guard date != wordsFileDate else { return }
        wordsFileDate = date
        rebuild()
    }

    /// The cutlings that fit the text, best first.
    func rank(_ text: String, limit: Int, minWords: Int = 1) -> [UUID] {
        guard CutlingWords.enabled, !text.isEmpty else { return [] }
        return index.rank(text, limit: limit, minWords: minWords)
    }

    func rebuild() {
        generation += 1
        let mine = generation
        // The list is handed over as it is (a copy costs nothing until written) and its texts are read on the queue: reading
        // 5,000 of them here held the keyboard's main thread for tens of milliseconds as it appeared, each time it built.
        let cutlings = store.cutlings
        let directory = listsDirectory
        // One build at a time: rebuilds queued by a burst of changes would otherwise run side by side, each holding every text's
        // working copies (the keyboard has 77 MB).
        Self.rebuildQueue.async { [weak self] in
            let texts = cutlings.filter { $0.kind == .text && !$0.isExpired }
                .map { (id: $0.id, text: $0.name + " " + $0.wordsSource) }
            let entries = CutlingWords.load(from: directory)
            // A card number, a key or a recovery phrase is never offered by its words. Each text's Foundation work is autoreleased:
            // without a pool per text, 5,000 of them hold their copies until the whole loop ends.
            let safe = texts.filter { text in autoreleasepool { SensitiveContentType.detect(in: text.text).isEmpty } }
            let index = CutlingWordIndex(texts: safe, entries: entries)
            DispatchQueue.main.async {
                guard let self, self.generation == mine else { return }
                self.version += 1
                self.entries = entries
                self.index = index
            }
        }
    }

    func change(_ body: (inout [UUID: CutlingWordEntry]) -> Void) {
        CutlingWords.change(in: listsDirectory, body)
        rebuild()
    }
}

extension Cutling {
    /// The start of the text the words are read from: 2,000 characters, cut before any formatting is parsed (a long formatted
    /// value parsed whole costs milliseconds, once for each of thousands of cutlings).
    nonisolated var wordsSource: String {
        let head = String(value.prefix(2_000))
        return textFormat == .rich ? RichText.plainText(head) : head
    }
}

extension CutlingWordIndex {
    @MainActor init(cutlings: [Cutling], entries: [UUID: CutlingWordEntry]) {
        self.init(texts: cutlings.filter { $0.kind == .text }.map { ($0.id, $0.name + " " + $0.wordsSource) }, entries: entries)
    }
}
#endif
