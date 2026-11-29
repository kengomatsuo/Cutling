// datadetector-test.swift: can NSDataDetector find "nearby dates" in text that a chat or selection hands us, in the person's language?
// Reference date is fixed (Sunday 2026-11-29 10:00, Asia/Jakarta). Run: swiftc datadetector-test.swift -o dd && ./dd
import Foundation
let tz = TimeZone(identifier: "Asia/Jakarta")!
var cal = Calendar(identifier: .gregorian); cal.timeZone = tz
let ref = cal.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 10))!
let detector = try! NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
let out = DateFormatter(); out.dateFormat = "EEE yyyy-MM-dd HH:mm"; out.timeZone = tz; out.locale = Locale(identifier: "en_US_POSIX")
let samples = ["Let's meet next Friday at 3pm", "See you on 3 Dec", "Besok jam 3 sore ya", "Jumat depan jam 10", "Rapat tanggal 5 Desember 2026", "Call me tomorrow morning", "Invoice due in 2 weeks", "Treffen wir uns am Montag um 9 Uhr?", "明日の午後3時に会いましょう"]
for s in samples {
    let t0 = DispatchTime.now()
    let matches = detector.matches(in: s, options: [], range: NSRange(s.startIndex..., in: s))
    let ms = Double(DispatchTime.now().uptimeNanoseconds - t0.uptimeNanoseconds) / 1e6
    let found = matches.compactMap { m in m.date.map { out.string(from: $0) } }
    print(String(format: "%-40@ -> %@  (%.1f ms)", s as NSString, (found.isEmpty ? "none" : found.joined(separator: " | ")) as NSString, ms))
}
print("note: NSDataDetector.matches has no referenceDate option; relative words resolve against the real clock (", out.string(from: Date()), ")")
