//
//  CutlingSense.swift
//  Cutling
//
//  Apple's on-device model reads a saved cutling once, in the app: the words a person might be writing when it is the right
//  answer (for CutlingWords.swift), and, for a cutling Cutling named by itself (the keyboard's clock name, a Mac copy's first
//  words), a short name in the text's own language and an icon from the icon picker's list. It also reads a blank's label
//  when no word list knows it, and names in a reply, for the editor's suggested blanks.
//  The model runs on Apple Intelligence devices with macOS or iOS 26 (`SystemLanguageModel.default`, FoundationModels.swiftinterface
//  line 401 `supportsLocale`) in 24 locales, 16 of Cutling's languages; it runs outside the app (about 5 MB here) and takes 2 to 5 s
//  per answer, so it never runs in the keyboard and never on a keystroke. Private Cloud Compute is never used.
//  Full account: docs/research/ondevice-ml/README.md, card ASG121
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if MAIN_APP
import Foundation
import NaturalLanguage
import CryptoKit
import Combine
#if canImport(FoundationModels)
import FoundationModels
#endif

enum CutlingSense {
    /// What the model wrote for one cutling.
    struct Reading: Equatable, Sendable {
        var words: [String]
        var name: String?
        var icon: String?
    }

    /// Icons the model may choose, all from the icon picker's catalog.
    static let icons = ["doc.text", "envelope", "phone", "house", "building.2", "building.columns", "creditcard", "banknote", "cart",
                        "shippingbox", "airplane", "car", "calendar", "clock", "mappin.and.ellipse", "map", "wifi", "key", "lock", "person",
                        "person.2", "briefcase", "gift", "heart", "star", "hand.wave", "hand.thumbsup", "bubble.left", "quote.bubble",
                        "questionmark.circle", "info.circle", "exclamationmark.triangle", "checkmark.circle", "xmark.circle", "link",
                        "globe", "at", "number", "tag", "ticket", "receipt", "fork.knife", "cup.and.saucer", "bed.double", "stethoscope",
                        "pills", "graduationcap", "book", "pencil", "signature", "camera", "photo", "music.note", "gamecontroller",
                        "sun.max", "moon", "leaf", "pawprint", "dollarsign.circle", "percent", "arrow.uturn.backward",
                        "arrow.triangle.2.circlepath", "hourglass", "bell", "megaphone", "sparkles", "party.popper", "shield"]

    /// A request is given up after this long.
    static let giveUp: Duration = .seconds(12)

    /// Whether the model is on this device now.
    static var available: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, iOS 26.0, *) {
            if case .available = SystemLanguageModel.default.availability { return true }
        }
        #endif
        return false
    }

    /// The language a text is written in; text too short or plain to tell (a Wi-Fi password) is in the person's own language.
    static func language(of text: String) -> Locale.Language {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(String(text.prefix(1_000)))
        if let (language, confidence) = recognizer.languageHypotheses(withMaximum: 1).first, confidence >= 0.6 {
            return Locale.Language(identifier: language.rawValue)
        }
        return Locale.current.language
    }

    /// Whether the model answers in the language this text is written in.
    static func supports(_ text: String) -> Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, iOS 26.0, *), available {
            let language = language(of: text)
            let model = SystemLanguageModel.default
            // The model's list holds regions only for some languages (en-GB, es-419), so the bare language is asked too.
            return model.supportsLocale(Locale(languageComponents: .init(language: language)))
                || model.supportedLanguages.contains { $0.languageCode == language.languageCode }
        }
        #endif
        return false
    }

    /// The language's name in English, for the model's instructions ("Spanish").
    static func languageName(of text: String) -> String {
        let language = language(of: text)
        return Locale(identifier: "en").localizedString(forIdentifier: language.minimalIdentifier) ?? language.minimalIdentifier
    }

    /// A short fingerprint of a cutling's text, so its words are written again only when the text changes.
    static func fingerprint(_ text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).prefix(8).map { ($0 < 16 ? "0" : "") + String($0, radix: 16) }.joined()
    }

    /// The model's reading of a cutling; nil where the model or the language is missing, on a refusal or after `giveUp`.
    static func read(_ text: String, wantsName: Bool) async -> Reading? {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, iOS 26.0, *) {
            guard supports(text) else { return nil }
            return await limited { await ask(text, wantsName: wantsName) }
        }
        #endif
        return nil
    }

    /// The kind a blank's label asks for, when no language's word list knows the label: the model says the label in plain
    /// English and the English word list reads that.
    static func kind(ofLabel label: String) async -> FillInValueKind? {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, iOS 26.0, *), available {
            guard let english = await limited({ await askEnglish(label) }) else { return nil }
            if ProcessInfo.processInfo.environment["SENSE_DEBUG"] != nil { print("   english:", english) }
            return FillInValueKind.infer(fromLabel: english, languages: ["en"])
        }
        #endif
        return nil
    }

    private static func limited<T: Sendable>(_ work: @escaping @Sendable () async -> T?) async -> T? {
        await withTaskGroup(of: T?.self) { group in
            group.addTask { await work() }
            group.addTask { try? await Task.sleep(for: giveUp); return nil }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }

    /// Words are kept short and plain: one to three words each, no numbers, no names of people.
    static func cleanWords(_ words: [String]) -> [String] {
        var seen = Set<String>()
        return words.map { $0.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters)) }
            .filter { !$0.isEmpty && $0.count <= 30 && $0.split(separator: " ").count <= 3 && !$0.contains(where: \.isNumber) }
            .filter { seen.insert($0.lowercased()).inserted }
            .prefix(12).map { $0 }
    }

    /// A name is one short line; anything longer or empty is dropped.
    static func cleanName(_ name: String?) -> String? {
        guard let name = name?.replacingOccurrences(of: "_", with: " ").trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"“”'"))),
              !name.isEmpty, name.count <= 40, !name.contains("\n") else { return nil }
        // Titles start with a capital in scripts that have them ("Betriebszeiten", not "betriebszeiten").
        return name.prefix(1).uppercased() + name.dropFirst()
    }

    #if canImport(FoundationModels)
    private static let instructions = """
    You help a snippet app. A person saved a snippet they paste often (a reply, an address, bank details, a link). \
    Write in the snippet's own language. Never invent facts and never copy numbers, addresses or names of people.
    """

    @available(macOS 26.0, iOS 26.0, *)
    @Generable struct Words {
        @Guide(description: "8 to 12 short words or phrases, in the snippet's language, that a person might be typing or reading in a message when this snippet is the right one to paste: the topic, the question it answers, synonyms. One to three words each, lower case.", .count(4...12))
        var words: [String]
    }

    @available(macOS 26.0, iOS 26.0, *)
    @Generable struct Named {
        @Guide(description: "8 to 12 short words or phrases, in the snippet's language, that a person might be typing or reading in a message when this snippet is the right one to paste: the topic, the question it answers, synonyms. One to three words each, lower case.", .count(4...12))
        var words: [String]
        @Guide(description: "A title for the snippet in its own language, two to four words, like a file name a person would give it: what it is, not what it says. No quotes, no numbers.")
        var name: String
        @Guide(description: "The icon that best shows what the snippet is.", .anyOf(CutlingSense.icons))
        var icon: String
    }

    @available(macOS 26.0, iOS 26.0, *)
    fileprivate static func ask(_ text: String, wantsName: Bool) async -> Reading? {
        let language = languageName(of: text)
        let session = LanguageModelSession(instructions: instructions + " The snippet is in \(language): write every word and the title in \(language) only, never in English unless the snippet is English.")
        let prompt = "Snippet in \(language):\n" + String(text.prefix(2_000)) + "\n\nAnswer in \(language)."
        if wantsName {
            guard let answer = try? await session.respond(to: prompt, generating: Named.self) else { return nil }
            let icon = icons.contains(answer.content.icon) ? answer.content.icon : nil
            return Reading(words: cleanWords(answer.content.words), name: cleanName(answer.content.name), icon: icon)
        }
        guard let answer = try? await session.respond(to: prompt, generating: Words.self) else { return nil }
        return Reading(words: cleanWords(answer.content.words), name: nil, icon: nil)
    }

    @available(macOS 26.0, iOS 26.0, *)
    @Generable struct English {
        @Guide(description: "What the form field asks for, in plain English, one to three words, e.g. customer name, order number, delivery date, invoice amount, guest name.")
        var english: String
    }

    @available(macOS 26.0, iOS 26.0, *)
    fileprivate static func askEnglish(_ label: String) async -> String? {
        let session = LanguageModelSession(instructions: "A saved reply has a blank with a label, in any language. Say in plain English what the blank asks for.")
        return try? await session.respond(to: "Label: " + String(label.prefix(60)), generating: English.self).content.english
    }
    #endif
}

#if !SENSE_TEST
/// Reads every text cutling once in the background, in the app, while the model is on this device: writes its words, and names a
/// cutling Cutling named by itself. One answer at a time, at low priority, again only when a cutling's text changes.
@MainActor
final class CutlingSenseRunner {
    static let shared = CutlingSenseRunner()
    private var running: Task<Void, Never>?
    private var again = false
    private var watch: AnyCancellable?

    /// Starts the live word index and reads cutlings now and a few seconds after each change to the list.
    func start(store: CutlingStore? = nil) {
        let store = store ?? .shared
        _ = CutlingWordsLive.shared
        guard watch == nil else { return }
        watch = store.$cutlings.dropFirst().debounce(for: .seconds(5), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in self?.run(store: store) }
        run(store: store)
    }

    /// Called when the app starts and when its list changes.
    func run(store: CutlingStore? = nil) {
        let store = store ?? .shared
        guard CutlingWords.enabled, CutlingSense.available else { return }
        guard running == nil else { again = true; return }
        running = Task(priority: .utility) { [weak self] in
            await self?.pass(store: store)
            self?.running = nil
            if self?.again == true { self?.again = false; self?.run(store: store) }
        }
    }

    private func pass(store: CutlingStore) async {
        let live = CutlingWordsLive.shared
        let entries = CutlingWords.load(from: live.listsDirectory)
        let due = store.cutlings.filter { cutling in
            guard cutling.kind == .text, !cutling.isExpired else { return false }
            return entries[cutling.id]?.modelFor != CutlingSense.fingerprint(cutling.plainValue)
                && SensitiveContentType.detect(in: cutling.plainValue).isEmpty
        }
        for cutling in due {
            if Task.isCancelled { return }
            let text = cutling.plainValue
            let fingerprint = CutlingSense.fingerprint(text)
            let entry = entries[cutling.id]
            let wantsName = Self.namedByCutling(cutling, entry: entry)
            guard CutlingSense.supports(text) else {
                // Marked read, so an unsupported language is not asked again until its text changes.
                live.change { $0[cutling.id, default: CutlingWordEntry()].modelFor = fingerprint }
                continue
            }
            let reading = await CutlingSense.read(text, wantsName: wantsName)
            live.change { all in
                var entry = all[cutling.id] ?? CutlingWordEntry()
                entry.model = reading?.words ?? entry.model
                entry.modelFor = fingerprint
                if wantsName, reading?.name != nil { entry.modelNamed = true }
                all[cutling.id] = entry
            }
            if wantsName, let reading, let name = reading.name,
               var current = store.cutlings.first(where: { $0.id == cutling.id }), current.name == cutling.name {
                current.name = name
                if let icon = reading.icon, Self.defaultIcons.contains(where: { Cutling.sameSymbol($0, current.icon) }) { current.icon = Cutling.filledSymbolName(icon) }
                store.update(current)
            }
        }
    }

    /// Icons Cutling gives a cutling by itself, which the model may replace.
    static let defaultIcons: Set<String> = ["doc.on.clipboard", "document", "doc.text", "text.alignleft"]

    /// A name Cutling made: marked so when it was saved, or the keyboard's "Clip: <time>" or the text's own first words from an
    /// older build. A name the person typed is never changed, and none is changed twice.
    static func namedByCutling(_ cutling: Cutling, entry: CutlingWordEntry?) -> Bool {
        guard entry?.modelNamed != true else { return false }
        if entry?.autoNamed == true { return true }
        if entry?.autoNamed == false { return false }
        let clip = String(localized: "Clip: \("")")
        if !clip.isEmpty, cutling.name.hasPrefix(clip), Cutling.sameSymbol(cutling.icon, "doc.on.clipboard") { return true }
        let first = cutling.plainValue.trimmingCharacters(in: .whitespacesAndNewlines).prefix(cutling.name.count)
        return cutling.name.count >= 12 && cutling.name == first
    }
}
#endif
#endif
