//
//  FillInNameModel.swift
//  Cutling
//
//  Names in running text, found by Apple's on-device model where macOS or iOS 26 has it (`SystemLanguageModel.default`,
//  FoundationModels.swiftinterface line 261, `supportsLocale` line 401, `prewarm` line 2033). It takes 2 to 5 s per message, so its
//  answer only ever arrives as a late row and never fills a field. Private Cloud Compute is never referenced: Tests/FillInNameModel
//  fails on the word. Not built into the keyboard.
//  Full account: docs/plans/smart-fill-ins/README.md, SF6
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

enum FillInNameModel {
    /// The Settings switch: on, and shown only where the model is available.
    static let enabledKey = "findNamesWithModel"
    /// Where the switch lives: the App Group on iPhone and iPad, so the Fill a Cutling extension reads what Settings set; this Mac's own defaults on the Mac.
    static var defaults: UserDefaults {
        #if os(iOS)
        UserDefaults(suiteName: "group.com.matsuokengo.Cutling") ?? .standard
        #else
        .standard
        #endif
    }
    static var enabled: Bool { defaults.object(forKey: enabledKey) as? Bool ?? true }

    /// A request is given up after this long.
    static let giveUp: Duration = .seconds(8)

    /// Whether the model can answer in the person's language on this device now.
    static var available: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, iOS 26.0, *) {
            let model = SystemLanguageModel.default
            if case .available = model.availability { return model.supportsLocale() }
        }
        #endif
        return false
    }

    /// The people a message names: who it is addressed to and who wrote it, honorifics dropped, empty when it names none.
    /// nil on any error, a refusal or the 8-second limit.
    static func names(in text: String) async -> (addressed: String, sender: String)? {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, iOS 26.0, *) {
            // The person's switch is read here, so no caller can reach the model with it off.
            guard enabled, available else { return nil }
            return await withTaskGroup(of: (String, String)?.self) { group in
                group.addTask { await ask(text) }
                group.addTask { try? await Task.sleep(for: giveUp); return nil }
                let first = await group.next() ?? nil
                group.cancelAll()
                return first
            }
        }
        #endif
        return nil
    }

    /// Starts the model so the first answer is not the slow one.
    static func prewarm() {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, iOS 26.0, *), available { LanguageModelSession(instructions: instructions).prewarm() }
        #endif
    }

    /// The model keeps an honorific now and then ("Bu Sari") and gives an address for a name: both are fixed here by rule.
    static func clean(_ answer: String) -> String {
        let text = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.contains("@"), !text.contains(where: { $0.isASCII && $0.isNumber }) else { return "" }
        return FillInFinder.recipientName(text)?.full ?? ""
    }

    private static let instructions = """
    You read a message and name the people in it, exactly as the message writes the name, without honorifics (Dr., Mr., Bu, Pak, Ibu, 様, さん). \
    "addressed" is the person greeted at the start (after Hi, Dear, Selamat pagi, or before 様). "sender" is the person who says who they are or signs off. \
    Leave a field empty when the message names no such person. \
    Examples: "Hi Bu Sari, this is Budi Santoso from PT Maju" -> addressed Sari, sender Budi Santoso. \
    "Selamat pagi Pak Andi, pesanan atas nama Rina Kusuma" -> addressed Andi, sender empty. "田中健二様、ご注文番号 A-1" -> addressed 田中健二, sender empty.
    """

    #if canImport(FoundationModels)
    @available(macOS 26.0, iOS 26.0, *)
    @Generable struct Names {
        @Guide(description: "The person greeted at the start of the message, as written, without honorific; empty if none.")
        var addressed: String
        @Guide(description: "The person who introduces themselves or signs off, as written; empty if none.")
        var sender: String
    }

    @available(macOS 26.0, iOS 26.0, *)
    fileprivate static func ask(_ text: String) async -> (String, String)? {
        let session = LanguageModelSession(instructions: instructions)
        guard let answer = try? await session.respond(to: String(text.prefix(2_000)), generating: Names.self) else { return nil }
        if ProcessInfo.processInfo.environment["FILLIN_MODEL_DEBUG"] != nil { print("raw:", answer.content.addressed, "|", answer.content.sender) }
        return (clean(answer.content.addressed), clean(answer.content.sender))
    }
    #endif
}
