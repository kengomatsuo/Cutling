// fm-roles-test.swift: can the on-device model say WHO is who in a message (the sender, the person addressed, a third person)? A name list alone cannot.
import Foundation
import FoundationModels
@Generable struct Roles {
    @Guide(description: "Who wrote the message, if the text says it, else empty")
    var writer: String
    @Guide(description: "Who the message is addressed to, e.g. after Hi or Dear, without honorific; empty if none")
    var addressee: String
    @Guide(description: "Other people mentioned that are neither the writer nor the addressee")
    var others: [String]
}
let texts = [
 ("en", try! String(contentsOfFile: "corpus/en.txt", encoding: .utf8)),
 ("id", try! String(contentsOfFile: "corpus/id.txt", encoding: .utf8)),
 ("ja", try! String(contentsOfFile: "corpus/ja.txt", encoding: .utf8)),
 ("en2", "Hey Tom, it's Anna. Can you tell Mr. Lee that the invoice for Marco Rossi is ready?"),
 ("en3", "Thanks!"),
]
guard case .available = SystemLanguageModel.default.availability else { print("unavailable"); exit(0) }
for (tag, t) in texts {
    let t0 = DispatchTime.now()
    let session = LanguageModelSession(instructions: "Read a chat message and say who wrote it, who it is addressed to, and who else is mentioned. Use only what the text says. Leave a field empty when the text does not say.")
    let r = try await session.respond(to: t, generating: Roles.self).content
    print(String(format: "%@  writer=%@ | addressee=%@ | others=%@  (%.1f s)", tag, r.writer, r.addressee, "\(r.others)", Double(DispatchTime.now().uptimeNanoseconds - t0.uptimeNanoseconds) / 1e9))
}
