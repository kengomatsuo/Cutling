// Asks Apple's on-device model (this Mac) to read real cutlings: words, a name and an icon, and a label's kind. Run: bash Tests/CutlingSense/run.sh
import Foundation
@main struct Main { static func main() async {
    print("model available:", CutlingSense.available)
    let samples = [
        ("en", "Hi {Name}, thanks for your message. I've checked order {Order number}: it left our warehouse today and should reach you within three days."),
        ("es", "Gracias por su compra. Su pedido sale mañana y llega en 2 a 3 días hábiles."),
        ("de", "Wir haben an Feiertagen geschlossen und öffnen am nächsten Werktag wieder um 9 Uhr."),
        ("ja", "ご注文ありがとうございます。商品は本日発送いたしました。"),
        ("id", "Terima kasih sudah berbelanja di Toko Melati. Pesanan kakak sudah kami kirim hari ini."),
        ("en", "melati-guest / kopi-susu-24"),
    ]
    for (lang, text) in samples {
        let t = Date()
        let reading = await CutlingSense.read(text, wantsName: true)
        print(lang, "supports:", CutlingSense.supports(text), String(format: "%.1f s", Date().timeIntervalSince(t)))
        if let reading { print("   name:", reading.name ?? "-", "| icon:", reading.icon ?? "-", "| words:", reading.words.joined(separator: ", ")) }
    }
    for label in ["Kundennummer der Bestellung", "Rechnungsbetrag", "Gast", "Greeting", "Patient’s birthday", "Nomor rekening tujuan", "Tanggal lahir"] {
        print("label:", label, "->", await CutlingSense.kind(ofLabel: label).map(\.rawValue) ?? "nil")
    }
}}
