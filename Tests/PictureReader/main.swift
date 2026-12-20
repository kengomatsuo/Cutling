import Foundation

var failed = 0
func check<T: Equatable>(_ what: String, _ got: T, _ want: T) {
    if got == want { print("ok    \(what)") } else { failed += 1; print("FAIL  \(what): got \(got), want \(want)") }
}
func kinds(_ r: PictureReading) -> [String] { r.values.map { "\($0.kind.rawValue)=\($0.value.prefix(40))\($0.unsure ? "?" : "")" } }

let keep = ProcessInfo.processInfo.environment["PICTURES"]
let en = ["en-US"]
// CLASSIFIES=0 reads as the iOS Simulator does, without the classifier and the document edges.
let classifies = ProcessInfo.processInfo.environment["CLASSIFIES"] != "0"
func read(_ name: String, _ data: Data, preferred: [String] = en) async -> PictureReading {
    if let keep { try? data.write(to: URL(fileURLWithPath: keep).appendingPathComponent("\(name).png")) }
    let start = Date()
    let r = await PictureReader.read(data, preferred: preferred, classifies: classifies)
    print("--    \(name): \(r.kind.rawValue) \(String(format: "%.2f", Date().timeIntervalSince(start))) s, \(r.lineCount) lines, name \(r.chatName?.full ?? "-"): \(kinds(r))")
    return r
}

// A real iPhone 15 screenshot (iOS 27.2.1) where the address and the phone number wrap onto the next line of their bubble.
let shotURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("shots/iphone15-wrapped-chat.png")
if let shot = try? Data(contentsOf: shotURL) {
    let r = await read("wrapped", shot)
    // The page has no message box or status line, so it is not named as a chat: only a real chat's header is a name.
    check("wrapped: the order", r.values.first { $0.kind == .order }?.value, "A-20481")
    check("wrapped: the phone keeps its country code", r.candidates.first { $0.kind == .phone }?.value.hasPrefix("+62"), true)
    check("wrapped: the address across two lines", r.candidates.contains { $0.kind == .address && $0.value.contains("Bandung") }, true)
}

let budi = await read("chat", Corpus.budi)
check("chat is a screenshot", budi.kind, .screenshot)
check("chat name", budi.chatName?.full, "Budi Santoso")
check("chat first name", budi.chatName?.first, "Budi")
check("clock is never a value", budi.values.contains { $0.value.contains("9:41") }, false)
check("chat order", budi.values.first { $0.kind == .order }?.value, "A-20517")
check("chat date is the Friday it names", budi.values.first { $0.kind == .date }?.value, DateFormatter.localizedString(from: Corpus.fridayDay, dateStyle: .medium, timeStyle: .none))
check("chat opens on Fill when a cutling fits", budi.opening(fillFits: true), .fill)
check("chat opens on Text when none fits", budi.opening(fillFits: false), .text)
check("chat candidates hold the name", budi.candidates.filter { $0.kind == .name }.map(\.value).sorted(), ["Budi", "Budi Santoso"])
check("order box is on the bubble", (budi.values.first { $0.kind == .order }?.boxes.first?.minY ?? 0) > 0.5, true)

let group = await read("group", Corpus.group)
check("two names give no name", group.chatName == nil, true)

let number = await read("number", Corpus.numberBar)
check("a number in the bar is no name", number.chatName == nil, true)
check("a number in the bar is a phone", number.values.contains { $0.kind == .phone && $0.value.contains("5550") }, true)

let tamil = await read("tamil", Corpus.tamil)
check("Tamil name is not offered", tamil.chatName == nil, true)
check("Tamil phone still reads", tamil.values.contains { $0.kind == .phone && $0.value.filter(\.isNumber) == "919840012345" }, true)
check("Tamil opens on Image", tamil.opening(fillFits: true), .image)
check("Tamil has no All Text", tamil.values.contains { $0.kind == .allText }, false)

let address = await read("address", Corpus.address)
check("address opens on Text", address.opening(fillFits: false), .text)
let addressTick = address.ticked(saved: { _ in false })
check("address ticks the address alone", address.values.filter { addressTick.contains($0.id) }.map(\.kind), [.address])
check("address finds the phone", address.values.contains { $0.kind == .phone }, true)
check("address finds the link", address.values.contains { $0.kind == .link }, true)
check("address has All Text", address.values.last?.kind, .allText)

let order = await read("order", Corpus.order)
check("order opens on Text", order.opening(fillFits: false), .text)
let saved = "Jl. Melati No. 12, Jakarta Selatan 12730"
let orderTick = order.ticked(saved: { FillInFinder.normal($0) == FillInFinder.normal(saved) })
check("a saved address is not ticked; the order number is", order.values.filter { orderTick.contains($0.id) }.map(\.kind), [.order])
check("order finds the amount", order.values.contains { $0.kind == .amount }, true)
check("order finds the tracking number", order.values.contains { $0.kind == .tracking }, true)

let qr = await read("qr", Corpus.qr)
check("QR is a code", qr.kind, .code)
check("QR opens on Image", qr.opening(fillFits: false), .image)
check("QR payload", qr.values.first { $0.kind == .link }?.value, "https://pay.example/sari-bakery")

let photo = await read("photo", Corpus.photo)
check("photo opens on Image", photo.opening(fillFits: true), .image)
check("photo offers no Text", photo.hasText, false)

check("JI. before a street name is read as Jl.", PictureReader.mended("Please send it to JI. Melati 5"), "Please send it to Jl. Melati 5")
check("JI elsewhere stays", PictureReader.mended("JI. 5 and JIRA"), "JI. 5 and JIRA")
check("a name read with its status on one line keeps the name", PictureReader.beforeStatus("Budi Santoso online") ?? "-", "Budi Santoso")
check("a status alone gives no name", PictureReader.beforeStatus("last seen today at 10:02") ?? "-", "-")
// What a code holds, read without any request.
func code(_ payload: String) -> [String] { PictureReader.codeContents(payload).values.map { "\($0.kind.rawValue)=\($0.value)\($0.label.map { " [\($0)]" } ?? "")" } }
check("Wi-Fi code", code("WIFI:T:WPA;S:Sari Bakery;P:roti1234;;"), ["wifi=roti1234 [Wi-Fi · Sari Bakery]"])
check("Wi-Fi code with an escaped semicolon", code("WIFI:S:Cafe\\;Two;T:WPA;P:a\\;b;;"), ["wifi=a;b [Wi-Fi · Cafe;Two]"])
check("MECARD", code("MECARD:N:Santoso,Budi;TEL:+628125550142;EMAIL:budi@nusatekstil.example;;"),
      ["name=Budi Santoso", "phone=+628125550142", "email=budi@nusatekstil.example"])
check("vCard", code("BEGIN:VCARD\nVERSION:3.0\nFN:Budi Santoso\nTEL;TYPE=CELL:+62 812-5550-142\nADR;TYPE=WORK:;;Jl. Asia Afrika No. 8;Bandung;;40111;\nEND:VCARD"),
      ["name=Budi Santoso", "phone=+62 812-5550-142", "address=Jl. Asia Afrika No. 8, Bandung, 40111"])
check("mailto", code("mailto:sari@example.com?subject=Hi"), ["email=sari@example.com"])
check("tel", code("tel:+6281255550142"), ["phone=+6281255550142"])
check("WhatsApp link", code("https://wa.me/6281255550142"), ["phone=+6281255550142 [WhatsApp]"])
check("Maps link", code("https://maps.apple.com/?address=Jl.%20Melati%20No.%2012,%20Jakarta"), ["address=Jl. Melati No. 12, Jakarta", "link=https://maps.apple.com/?address=Jl.%20Melati%20No.%2012,%20Jakarta"])
func tlv(_ tag: String, _ value: String) -> String { tag + String(format: "%02d", value.count) + value }
let qris = tlv("00", "01") + tlv("01", "11") + tlv("26", tlv("00", "ID.CO.QRIS.WWW") + tlv("01", "936009153000000000")) + tlv("52", "5812")
    + tlv("53", "360") + tlv("58", "ID") + tlv("59", "Sari Bakery") + tlv("60", "JAKARTA") + tlv("63", "ABCD")
check("QRIS names its merchant", PictureReader.codeContents(qris).name, "QRIS · Sari Bakery")
check("a plain link is left as it is", code("https://saribakery.example"), [])

print(failed == 0 ? "all passed" : "\(failed) failed")
exit(failed == 0 ? 0 : 1)
