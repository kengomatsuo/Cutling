import Foundation
var fails = 0
func check<T: Equatable>(_ name: String, _ got: T, _ want: T) {
    if got == want { print("ok  ", name) } else { fails += 1; print("FAIL", name, "\n   got: \(got)\n  want: \(want)") }
}
let corpus = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../docs/research/smart-fill-ins/code/corpus").standardized
func read(_ name: String) -> String { (try! String(contentsOf: corpus.appendingPathComponent(name), encoding: .utf8)).trimmingCharacters(in: .whitespacesAndNewlines) }
let jakarta = TimeZone(identifier: "Asia/Jakarta")!
// Sunday 29 November 2026, noon in Jakarta
let sunday = Date(timeIntervalSince1970: 1_795_928_400)
func show(_ list: [FillInCandidate]) { for c in list { print("   ", c.kind.rawValue, "|", c.value, "|", c.quote, "| rank", c.rank) } }
func values(_ list: [FillInCandidate], _ kind: FillInValueKind) -> [String] { list.filter { $0.kind == kind }.map(\.value) }
let tokyo = TimeZone(identifier: "Asia/Tokyo")!
for modern in [true, false] {
    let tag = modern ? "newer detector" : "NSDataDetector"
    let en = await FillInFinder.find(in: read("en.txt"), route: .shared, now: sunday, locale: Locale(identifier: "en_US"), timeZone: jakarta, modern: modern)
    check("en phone (\(tag))", values(en, .phone), ["+62 812-3456-7890"])
    check("en email (\(tag))", values(en, .email), ["budi.santoso@example.co.id"])
    check("en address (\(tag))", values(en, .address), ["Jl. Jenderal Sudirman No. 12, Senayan, Jakarta 10270"])
    check("en order and tracking, tracking weaker (\(tag))", en.filter { $0.kind == .order }.map { [$0.value, String($0.rank)] }, [["INV-2026-0042", "0"], ["0012345678901", "1"]])
    check("en tracking number is no phone (\(tag))", values(en, .phone).contains("0012345678901"), false)
    check("en amount (\(tag))", values(en, .amount), ["Rp 1.500.000"])
    // The older detector reads against the clock, not the document date, and finds no "due" day already gone: the dated letters are for the newer.
    if modern {
        check("en dated 3 Dec, next Friday read on Sunday 29 Nov 2026 is 4 Dec (\(tag))", values(en, .date), ["Dec 3, 2026", "Dec 4, 2026"])
    }
    // "before" and "due" name the end of a span that starts today: the day offered is the one written.
    let day = DateFormatter(); day.locale = Locale(identifier: "en_US"); day.timeZone = jakarta; day.dateFormat = "MMM d, yyyy"
    let soon = day.string(from: Date().addingTimeInterval(12 * 86_400))
    for words in ["Could you send it before \(soon)?", "The invoice is due \(soon).", "See you on \(soon)."] {
        let found = await FillInFinder.find(in: words, route: .shared, locale: Locale(identifier: "en_US"), timeZone: jakarta, modern: modern)
        check("the day written: \(words) (\(tag))", values(found, .date), [soon])
    }
    let id = await FillInFinder.find(in: read("id.txt"), route: .shared, now: sunday, locale: Locale(identifier: "id_ID"), timeZone: jakarta, modern: modern)
    check("id order (\(tag))", values(id, .order), ["PO-77821"])
    check("id phone (\(tag))", values(id, .phone), ["0812-9988-7766"])
    check("id email (\(tag))", values(id, .email), ["rina.k@example.com"])
    check("id gap: the address stops at 'RT' (\(tag))", values(id, .address), ["Jl. Melati 5 RT"])
    if modern { check("id dates, besok is 30 Nov (\(tag))", values(id, .date), ["5 Des 2026", "30 Nov 2026"]) }
    let ja = await FillInFinder.find(in: read("ja.txt"), route: .shared, now: sunday, locale: Locale(identifier: "ja_JP"), timeZone: tokyo, modern: modern)
    check("ja order glued to Japanese (\(tag))", values(ja, .order), ["A-20481"])
    check("ja email (\(tag))", values(ja, .email), ["kenji@example.jp"])
    check("ja address (\(tag))", values(ja, .address), ["東京都港区赤坂1-2-3"])
    check("ja gap: the landline 03-1234-5678 is missed (\(tag))", values(ja, .phone), [])
    check("ja date 12月3日 (\(tag))", values(ja, .date), ["2026/12/03"])
}

// Rules on short texts.
func one(_ text: String) async -> [FillInCandidate] { await FillInFinder.find(in: text, route: .text, now: sunday, locale: Locale(identifier: "en_US"), timeZone: jakarta) }
check("A-20481 is an order number and no phone", (await one("Your ticket A-20481 is open")).map { [$0.kind.rawValue, $0.value] }, [["order", "A-20481"]])
check("Rp 1.500.000 is an amount", values(await one("Please pay Rp 1.500.000 today"), .amount), ["Rp 1.500.000"])
check("$1,250.50 and a code after", values(await one("Refund of $1,250.50 and 40 EUR"), .amount), ["$1,250.50", "40 EUR"])
check("a full stop after an amount is not part of it", values(await one("Total Rp 25.000."), .amount), ["Rp 25.000"])
check("no digit, no order number", values(await one("The order shipped"), .order), [])
check("empty text", await one(""), [])
check("own values are left out", values(await FillInFinder.find(in: "Mail me at me@example.com or you@example.com", route: .text, own: FillInFinder.own(fromCutlingTexts: ["Me@Example.com"])), .email), ["you@example.com"])
let long = String(repeating: "word ", count: 3_000) + "A-20481"
check("text is cut at 8,000 characters, at a word", FillInFinder.cut(long).count <= 8_000 && FillInFinder.cut(long).hasSuffix("word"), true)
check("a short text is not cut", FillInFinder.cut("hello"), "hello")
check("a value past the cut is not found", values(await one(long), .order), [])
var repeatSame = await one("Order #A-20481 and again #A-20481")
check("one value written twice is one candidate", values(repeatSame, .order), ["A-20481"])
repeatSame = []

// Names from a recipient line (the research's ten samples, README note 22).
for (line, first, full) in [("sari.wulandari@example.com", "Sari", "Sari Wulandari"), ("Sari Wulandari <sari@example.com>", "Sari", "Sari Wulandari"),
                            ("Bu Sari (Kantor)", "Sari", "Sari"), ("Budi Santoso", "Budi", "Budi Santoso"), ("Mom", "Mom", "Mom"),
                            ("Tim Pemasaran – Marketing Team", "Tim", "Tim Pemasaran – Marketing Team"), ("Dr. Kenji Tanaka", "Kenji", "Kenji Tanaka"),
                            ("john_doe_1987@gmail.com", "John", "John Doe"), ("田中健二様", "田中健二", "田中健二")] {
    let got = FillInFinder.recipientName(line)
    check("recipient: \(line)", [got?.first, got?.full], [first, full])
}
check("recipient: a phone number has no name", FillInFinder.recipientName("+62 812-3456-7890")?.first, nil)
check("recipient: a list has no one name", FillInFinder.recipientName("Anna, Tom, Lee")?.first, nil)

// The person or group a conversation is with, from a window title or a header: titles of apps and lists name no one.
for (title, first) in [("Sari Wulandari - Workspace - Slack", "Sari"), ("@sari | Discord", "sari"), ("Sari • Chats", "Sari"), ("Budi Santoso", "Budi"),
                       ("田中健二", "田中健二"), ("Mom", "Mom")] {
    check("chat name: \(title)", FillInFinder.chatName(title)?.first, first)
}
for title in ["Instagram • Chats", "WhatsApp", "Inbox", "Search", "Where is my order A-20481?", "3 unread", "Messages", "+62 812-3456-7890", "", "Untitled"] {
    check("no chat name: \(title)", FillInFinder.chatName(title)?.first, nil)
}

// A name guessed from a header is listed and never fills a blank.
let headerGuess = [FillInCandidate(kind: .name, value: "Sari", quote: "To", rank: 2, route: .structure)]
check("a header's name never fills", FillInFinder.fill([field("Name")], with: headerGuess), [:])
check("a To line's name fills", FillInFinder.fill([field("Name")], with: [FillInCandidate(kind: .name, value: "Sari", quote: "To", route: .structure)]).values.first, "Sari")

// The fill rule.
func field(_ label: String, _ options: [String] = [], suggest: FillInValueKind? = nil) -> Placeholders.Field { .init(label: label, options: options, suggest: suggest) }
func cand(_ kind: FillInValueKind, _ value: String, rank: Int = 0, route: FillInCandidate.Route = .shared) -> FillInCandidate { .init(kind: kind, value: value, quote: "", rank: rank, route: route) }
let blanks = [field("Name"), field("Order number")]
check("fill: one sure value each", FillInFinder.fill(blanks, with: [cand(.name, "Sari"), cand(.order, "A-1234")]), ["name": "Sari", "order number": "A-1234"])
check("fill: two order numbers fill nothing", FillInFinder.fill(blanks, with: [cand(.order, "A-1234"), cand(.order, "B-5678")]), [:])
check("fill: one order number from a picture fills nothing", FillInFinder.fill(blanks, with: [cand(.order, "A-1234", route: .picture)]), [:])
check("fill: a picture value does not block a text value", FillInFinder.fill(blanks, with: [cand(.order, "A-1234"), cand(.order, "B-5678", route: .picture)]), ["order number": "A-1234"])
check("fill: Sari and Sari Wulandari are one name, the short form fills", FillInFinder.fill(blanks, with: [cand(.name, "Sari Wulandari"), cand(.name, "Sari")]), ["name": "Sari"])
check("fill: two different names fill nothing", FillInFinder.fill(blanks, with: [cand(.name, "Sari"), cand(.name, "Budi")]), [:])
check("fill: a weaker reading counts only alone", FillInFinder.fill(blanks, with: [cand(.order, "INV-1"), cand(.order, "0012345678901", rank: 1)]), ["order number": "INV-1"])
check("fill: a weaker reading alone fills", FillInFinder.fill(blanks, with: [cand(.order, "0012345678901", rank: 1)]), ["order number": "0012345678901"])
check("fill: two blanks wanting one kind fill neither", FillInFinder.fill([field("Name"), field("Customer")], with: [cand(.name, "Sari")]), [:])
check("fill: one blank written twice is one blank", FillInFinder.fill([field("Name"), field("name")], with: [cand(.name, "Sari")]), ["name": "Sari"])
check("fill: a choice is never filled", FillInFinder.fill([field("Name", ["a", "b"])], with: [cand(.name, "Sari")]), [:])
check("fill: Nothing is never filled", FillInFinder.fill([field("Name", suggest: FillInValueKind.none)], with: [cand(.name, "Sari")]), [:])
check("fill: a chosen kind beats the label", FillInFinder.fill([field("Reference", suggest: .amount)], with: [cand(.amount, "$5.00"), cand(.order, "A-1234")]), ["reference": "$5.00"])
check("fill: no kind, no fill", FillInFinder.fill([field("Greeting line")], with: [cand(.name, "Sari")]), [:])


// Rows for a blank (FillInSuggestions.swift).
let en = Locale(identifier: "en_US")
let clock = FillInSuggestions.clockDates(now: sunday, locale: en, timeZone: jakarta)
check("clock rows: values", clock.map(\.value), ["Nov 29, 2026", "Nov 30, 2026", "Dec 6, 2026"])
check("clock rows: details", clock.map(\.detail), ["Today · Sunday", "Tomorrow · Monday", "In a Week · Sunday"])
let dateField = field("Delivery date")
let nextFriday = FillInCandidate(kind: .date, value: "Dec 4, 2026", quote: "next Friday", route: .shared, date: Date(timeIntervalSince1970: 1_796_342_400))
let dateRows = FillInSuggestions.rows(for: dateField, candidates: [nextFriday], now: sunday, locale: en, timeZone: jakarta)
check("date rows: found first, then the clock's", dateRows.map(\.value), ["Dec 4, 2026", "Nov 29, 2026", "Nov 30, 2026", "Dec 6, 2026"])
check("date rows: the found one names its weekday and words", dateRows[0].detail, "Friday · “next Friday”")
check("date rows: a found date equal to a clock date is listed once, with its words",
      FillInSuggestions.rows(for: dateField, candidates: [FillInCandidate(kind: .date, value: "Nov 30, 2026", quote: "tomorrow", route: .shared)], now: sunday, locale: en, timeZone: jakarta).filter { $0.value == "Nov 30, 2026" }.map(\.route), [.shared])
check("rows: a name blank lists names, a structure row says its place",
      FillInSuggestions.rows(for: field("Name"), candidates: [FillInCandidate(kind: .name, value: "Sari", quote: "To", route: .structure), FillInCandidate(kind: .order, value: "A-1", quote: "", route: .shared)]).map { [$0.value, $0.detail] }, [["Sari", "To"]])
check("rows: a blank with no kind has none", FillInSuggestions.rows(for: field("Greeting line"), candidates: [cand(.name, "Sari")]), [])
check("rows: a stronger reading sorts first", FillInSuggestions.rows(for: field("Order number"), candidates: [cand(.order, "0012345678901", rank: 1), cand(.order, "INV-1")]).map(\.value), ["INV-1", "0012345678901"])
let two = [field("Name"), field("Order number")]
check("Return: next empty blank", FillInSuggestions.nextEmptyBlank(fields: two, values: ["name": "Sari"], after: 0), 1)
check("Return: nothing empty finishes", FillInSuggestions.nextEmptyBlank(fields: two, values: ["name": "Sari", "order number": "A-1"], after: 0), nil)
check("Return: wraps to an earlier empty blank", FillInSuggestions.nextEmptyBlank(fields: two, values: ["order number": "A-1"], after: 1), 0)
check("Return: a default counts as filled", FillInSuggestions.nextEmptyBlank(fields: [field("City", ["Jakarta"]), field("Name")], values: ["name": "x"], after: 1), nil)

// Cost: the finder on the longest text it reads.
let big = (1...100).map { _ in read("en.txt") }.joined(separator: " ")
let t0 = DispatchTime.now()
let bigFound = await FillInFinder.find(in: big, route: .text, now: sunday, locale: Locale(identifier: "en_US"), timeZone: jakarta)
let ms = Double(DispatchTime.now().uptimeNanoseconds - t0.uptimeNanoseconds) / 1e6
print("time: \(FillInFinder.cut(big).count) characters, \(bigFound.count) candidates, \(String(format: "%.0f", ms)) ms")
let t1 = DispatchTime.now()
_ = await FillInFinder.find(in: read("en.txt"), route: .text, now: sunday, locale: Locale(identifier: "en_US"), timeZone: jakarta)
print("time: one message, \(String(format: "%.1f", Double(DispatchTime.now().uptimeNanoseconds - t1.uptimeNanoseconds) / 1e6)) ms")
print(fails == 0 ? "ALL PASS" : "\(fails) FAILED"); exit(fails == 0 ? 0 : 1)
