// Checks the label words of every language (Cutling/FillInValueKind.swift, ASG121): each word alone reads as its own kind in its own
// language, and labels people really write read right. Run: bash Tests/FillInLabels/run.sh
import Foundation
var failed = 0
func check(_ name: String, _ got: FillInValueKind?, _ want: FillInValueKind?) {
    if got != want { failed += 1; print("FAIL", name, "got", got.map(\.rawValue) ?? "nil", "want", want.map(\.rawValue) ?? "nil") }
}
var words = 0
for (code, kinds) in FillInValueKind.labelWordsByLanguage.sorted(by: { $0.key < $1.key }) {
    for (kind, list) in kinds { for word in list { words += 1; check("\(code) '\(word)'", FillInValueKind.infer(fromLabel: word, languages: [code]), kind) } }
}
let labels: [(String, String, FillInValueKind?)] = [
    ("en", "Order date", .date), ("en", "Customer name", .name), ("en", "Email address", .email), ("en", "Greeting line", nil),
    ("id", "Nomor resi", .order), ("id", "Tanggal pesanan", .date), ("id", "Nama pelanggan", .name),
    ("ja", "注文番号", .order), ("ja", "お客様のお名前", .name), ("ja", "お届け日", .date),
    ("es", "Fecha del pedido", .date), ("es", "Nombre del cliente", .name), ("es", "Importe del pedido", .amount), ("es", "Dirección del cliente", .address),
    ("fr", "Date de commande", .date), ("fr", "Numéro de commande", .order), ("pt-BR", "Data do pedido", .date), ("it", "Numero ordine", .order),
    ("de", "Bestellnummer", .order), ("de", "Lieferdatum", .date), ("de", "Kundenname", .name),
    ("ms", "Tarikh pesanan", .date), ("fil", "Petsa ng order", .date), ("th", "ชื่อลูกค้า", .name), ("th", "วันที่สั่งซื้อ", .date),
    ("ko", "주문번호", .order), ("ko", "고객 이름", .name), ("zh-Hans", "订单号", .order), ("zh-Hant", "收件人姓名", .name),
    ("pl", "Data zamówienia", .date), ("ru", "Номер заказа", .order), ("ar", "رقم الطلب", .order), ("hi", "ऑर्डर नंबर", .order),
    ("tr", "Sipariş numarası", .order), ("tr", "MÜŞTERİ ADI", .name), ("tr", "İsim", .name), ("el", "ΠΕΛΑΤΗΣ", .name), ("fa", "شماره سفارش", .order), ("fa", "شماره سفارش".replacingOccurrences(of: "ی", with: "ي"), .order), ("vi", "Mã đơn hàng", .order),
]
for (lang, label, kind) in labels { check("\(lang) label '\(label)'", FillInValueKind.infer(fromLabel: label, languages: [lang]), kind) }
print("\(FillInValueKind.labelWordsByLanguage.count) languages, \(words) words, \(labels.count) labels")
print(failed == 0 ? "ALL PASS" : "\(failed) failed"); exit(failed == 0 ? 0 : 1)
