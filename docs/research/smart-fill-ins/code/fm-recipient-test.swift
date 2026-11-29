// fm-recipient-test.swift: can the on-device model turn what an Accessibility read returns (a To-field token, a chat window title)
// into the name a greeting needs? Also times a baseline with no model. Run: swiftc fm-recipient-test.swift -o fm && ./fm
import Foundation
import FoundationModels

@Generable struct Greeting {
    @Guide(description: "What to call the person in a greeting such as 'Hi ___,'. Empty if the text does not name one person.")
    var callName: String
    @Guide(description: "True when the text names several people or a group instead of one person")
    var isGroup: Bool
}

let samples = [
    "sari.wulandari@example.com",
    "Sari Wulandari <sari@example.com>",
    "Bu Sari (Kantor)",
    "Budi Santoso",
    "Mom",
    "Tim Pemasaran – Marketing Team",
    "Dr. Kenji Tanaka",
    "john_doe_1987@gmail.com",
    "+62 812-3456-7890",
    "Anna, Tom, Lee",
]

func baseline(_ s: String) -> String {
    // No model: local part of an email, or the first word that is not an honorific.
    var t = s.components(separatedBy: "<").first ?? s
    if let at = t.firstIndex(of: "@") { t = String(t[..<at]) }
    let words = t.split { " ._-,()".contains($0) }.map(String.init)
    let honorifics: Set<String> = ["bu", "pak", "dr", "mr", "mrs", "ms", "prof"]
    return (words.first { !honorifics.contains($0.lowercased()) } ?? "").capitalized
}

let model = SystemLanguageModel.default
print("availability:", model.availability, "supportsLocale:", model.supportsLocale())
guard case .available = model.availability else { print("model unavailable, stop"); exit(0) }
// Pass 1 is a bare instruction; pass 2 (argument "tuned") spells out the rules and gives three examples.
let tuned = CommandLine.arguments.contains("tuned")
let tunedInstructions = """
Give the first name to use after "Hi" in a greeting, from how an app shows a recipient. Drop honorifics (Dr., Mr., Bu, Pak), surnames, \
brackets and email domains. For an email address use the name part of it, without digits. Leave it empty for phone numbers and for groups. \
Examples: "Sari Wulandari <sari@example.com>" -> Sari. "Bu Rina (Kantor)" -> Rina. "+62 812 555 0100" -> empty.
"""
for (i, s) in samples.enumerated() {
    let session = LanguageModelSession(instructions: tuned ? tunedInstructions : "You read the name of a message recipient exactly as an app shows it. Answer only with what to call them.")
    let t0 = Date()
    do {
        let r = try await session.respond(to: "Recipient as shown: \(s)", generating: Greeting.self)
        print(String(format: "%2d %-40@ model: call=%@ group=%@  %.2fs   baseline: %@", i + 1, s as NSString, r.content.callName as NSString, String(r.content.isGroup) as NSString, Date().timeIntervalSince(t0), baseline(s) as NSString))
    } catch { print(i + 1, s, "error:", error) }
}
