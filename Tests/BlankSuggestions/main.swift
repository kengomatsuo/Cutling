import Foundation
var fails = 0
func check<T: Equatable>(_ name: String, _ got: T, _ want: T) {
    if got == want { print("ok  ", name) } else { fails += 1; print("FAIL", name, "\n   got: \(got)\n  want: \(want)") }
}
let reply = "Hi Sari, thanks for your message. I've checked order A-20481: it left our warehouse on Nov 29 and should reach you within three days."
let found = await FillInFinder.find(in: reply, route: .text, locale: Locale(identifier: "en_US"))
let chips = BlankSuggestions.chips(found: found, in: reply)
check("order and date are chips, spelled as the text writes them", chips.map(\.text).sorted(), ["A-20481", "Nov 29"])
check("kinds", chips.map(\.kind).sorted { $0.rawValue < $1.rawValue }, [.date, .order])
let order = chips.first { $0.kind == .order }!
let replaced = BlankSuggestions.replacing(order, in: reply + " Again A-20481.")
check("every occurrence becomes a blank of its kind", replaced.components(separatedBy: order.token).count - 1, 2)
check("the blank knows its kind", order.token.contains("suggest=\"order\""), true)
check("a text that is only the value offers nothing", BlankSuggestions.chips(found: await FillInFinder.find(in: "A-20481", route: .text), in: "A-20481"), [])
check("a name the text writes", BlankSuggestions.nameChip("Sari", in: reply, own: [])?.kind, .name)
check("a name that is not in the text", BlankSuggestions.nameChip("Budi", in: reply, own: []) == nil, true)
check("the person's own name is never offered", BlankSuggestions.nameChip("Sari", in: reply, own: ["sari"]) == nil, true)
exit(fails == 0 ? 0 : 1)
