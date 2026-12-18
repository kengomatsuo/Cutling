// Checks for Cutling/CutlingWords.swift: words, learning and ranking across languages. Run: bash Tests/CutlingWords/run.sh
import Foundation
let appGroupID = "test"
var failed = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    print(ok ? "ok  " : "FAIL", name, ok ? "" : detail()); if !ok { failed += 1 }
}
let ids = (0..<8).map { _ in UUID() }
let texts: [(id: UUID, text: String)] = [
    (ids[0], "Order shipped Hi {Name}, thanks for your message. I've checked order {Order number}: it left our warehouse today."),
    (ids[1], "Bank details BCA 123 456 7890, Toko Melati"),
    (ids[2], "Return address Jl. Melati 5, Bandung 40115"),
    (ids[3], "Opening hours Mon to Fri 9:00 to 17:00"),
    (ids[4], "Pedido en camino Gracias por su compra. Su pedido sale mañana."),
    (ids[5], "配送のお知らせ ご注文の商品を本日発送しました。"),
    (ids[6], "ส่งของแล้ว ขอบคุณที่สั่งซื้อ สินค้าจัดส่งแล้ววันนี้"),
    (ids[7], "Shop Wi-Fi melati-guest / kopi-susu-24"),
]
check("tokens drop numbers, blanks, one letters", CutlingWords.tokens("Hi {Name}, order A-20481 is 3 days late a") == ["hi", "order", "is", "days", "late"], "\(CutlingWords.tokens("Hi {Name}, order A-20481 is 3 days late a"))")
check("tokens fold accents and case", CutlingWords.tokens("Mañana ÉTÉ") == ["manana", "ete"])
check("thai splits into words", CutlingWords.tokens("ขอบคุณที่สั่งซื้อ").count >= 2, "\(CutlingWords.tokens("ขอบคุณที่สั่งซื้อ"))")
check("last words keeps eight", CutlingWords.lastWords(of: "one two three four five six seven eight nine ten") == "three four five six seven eight nine ten")

var entries: [UUID: CutlingWordEntry] = [:]
var index = CutlingWordIndex(texts: texts, entries: entries)
check("own word: warehouse", index.rank("is it still in the warehouse", limit: 2).first == ids[0])
check("spanish own word", index.rank("¿dónde está mi pedido?", limit: 1).first == ids[4])
check("japanese own word", index.rank("注文はいつ届きますか", limit: 1).first == ids[5], "\(index.rank("注文はいつ届きますか", limit: 1))")
check("thai own word", index.rank("สั่งซื้อ", limit: 1).first == ids[6], "\(index.rank("สั่งซื้อ", limit: 1))")
let phone = UUID()
let withPhone = texts + [(phone, "Phone Number +62 812 5550 142")]
let copiedIndex = CutlingWordIndex(texts: withPhone, entries: [:])
let copiedMsg = "Hi, I ordered a rice cooker and it still hasn't arrived from your warehouse. The order number is A-20481."
check("copied message: order reply, not the phone number", copiedIndex.rank(copiedMsg, limit: 3, minWords: 2) == [ids[0]], "\(copiedIndex.rank(copiedMsg, limit: 3, minWords: 2))")
check("nothing for unrelated words", index.rank("lovely weather", limit: 2).isEmpty)
check("late finds nothing before learning", index.rank("late", limit: 2).isEmpty)

let dir = FileManager.default.temporaryDirectory.appendingPathComponent("words-\(UUID())"); try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
CutlingWords.learn("sorry your parcel is late", for: ids[0], in: dir)
entries = CutlingWords.load(from: dir)
check("learned words saved", entries[ids[0]]?.learned == ["sorry", "your", "parcel", "is", "late"], "\(entries)")
index = CutlingWordIndex(texts: texts, entries: entries)
check("learned word ranks", index.rank("late", limit: 2).first == ids[0])
CutlingWords.change(in: dir, notify: false) { $0[ids[0]]?.removed.append("late") }
index = CutlingWordIndex(texts: texts, entries: CutlingWords.load(from: dir))
check("removed word stops", index.rank("late", limit: 2).isEmpty)
CutlingWords.change(in: dir, notify: false) { $0[ids[3], default: CutlingWordEntry()].added = ["Öffnungszeiten"] }
index = CutlingWordIndex(texts: texts, entries: CutlingWords.load(from: dir))
check("added word, folded", index.rank("wie sind die öffnungszeiten", limit: 1).first == ids[3])
check("a comma list is its keywords", CutlingWords.keywords(in: "home, rumah；alamat、 casa") == ["home", "rumah", "alamat", "casa"])
check("a keyword is cut to its longest", CutlingWords.keywords(in: String(repeating: "a", count: 60)).first?.count == CutlingWords.maxWordLength)
CutlingWords.change(in: dir, notify: false) { $0[ids[3], default: CutlingWordEntry()].added = ["opening hours"] }
index = CutlingWordIndex(texts: texts, entries: CutlingWords.load(from: dir))
check("a two-word keyword matches either word", index.rank("what are your hours", limit: 1).first == ids[3])
CutlingWords.change(in: dir, notify: false) { $0[ids[1], default: CutlingWordEntry()].model = ["transfer", "payment", "account"] }
index = CutlingWordIndex(texts: texts, entries: CutlingWords.load(from: dir))
check("a model word waits until kept", index.rank("can I pay by transfer", limit: 1).first != ids[1])
check("a model word is suggested", CutlingWords.load(from: dir)[ids[1]]?.suggested == ["transfer", "payment", "account"])
CutlingWords.change(in: dir, notify: false) { $0[ids[1], default: CutlingWordEntry()].added.append("transfer") }
index = CutlingWordIndex(texts: texts, entries: CutlingWords.load(from: dir))
check("a kept model word ranks", index.rank("can I pay by transfer", limit: 1).first == ids[1])
check("a kept word is no longer suggested", CutlingWords.load(from: dir)[ids[1]]?.suggested == ["payment", "account"])
for _ in 0..<30 { CutlingWords.learn("word\(Int.random(in: 0...9999)) x\(UUID().uuidString.prefix(4).filter(\.isLetter))a", for: ids[2], in: dir) }
check("learned capped at 24", (CutlingWords.load(from: dir)[ids[2]]?.learned.count ?? 0) <= 24)

// Size and speed: 5,000 cutlings.
let many = (0..<5000).map { i in (id: UUID(), text: "Reply \(i) thanks for your order number we shipped parcel courier tracking delivery word\(i) another\(i % 97) sample\(i % 13)") }
let t0 = Date(); let big = CutlingWordIndex(texts: many, entries: [:]); let build = Date().timeIntervalSince(t0)
let t1 = Date(); for _ in 0..<100 { _ = big.rank("where is my parcel word123 another5", limit: 4) }; let per = Date().timeIntervalSince(t1) / 100
let shipped = "it left our warehouse today."
check("just typed: the cutling is not suggested back", index.rank(CutlingWords.personsWords(in: "Hi " + texts[0].text, after: String(texts[0].text.suffix(24))), limit: 2).isEmpty)
check("just typed, window shorter than the tail", CutlingWords.personsWords(in: "today.", after: shipped) == "")
check("words written after it count", CutlingWords.personsWords(in: "x " + shipped + " is it late", after: shipped) == " is it late")
check("nothing typed by the keyboard: all words count", CutlingWords.personsWords(in: "is it late", after: nil) == "is it late")
print(String(format: "5,000 cutlings: index %.0f ms, one look-up %.2f ms", build * 1000, per * 1000))
check("look-up under 5 ms", per < 0.005)
print(failed == 0 ? "all passed" : "\(failed) failed"); exit(failed == 0 ? 0 : 1)
