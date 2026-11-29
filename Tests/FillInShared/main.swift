import Foundation
var fails = 0
func check<T: Equatable>(_ name: String, _ got: T, _ want: T) {
    if got == want { print("ok  ", name) } else { fails += 1; print("FAIL", name, "\n   got: \(got)\n  want: \(want)") }
}
let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("shared-\(UUID().uuidString).json")
let now = Date(timeIntervalSince1970: 1_795_928_400)
let entries = [FillInSharedValues.Entry(kind: .name, value: "Sari"), .init(kind: .order, value: "A-20481")]
check("switch off writes nothing", FillInShared.write(entries, now: now, enabled: false, to: url), false)
check("and leaves no file", FileManager.default.fileExists(atPath: url.path), false)
check("switch on writes", FillInShared.write(entries, now: now, enabled: true, to: url), true)
check("read within 10 minutes", FillInShared.read(now: now.addingTimeInterval(599), enabled: true, from: url), entries)
check("read after 10 minutes is nil", FillInShared.read(now: now.addingTimeInterval(601), enabled: true, from: url), nil)
check("read with the switch off is nil", FillInShared.read(now: now, enabled: false, from: url), nil)
let file = String(data: try! Data(contentsOf: url), encoding: .utf8)!
check("the file holds values and an expiry, nothing else", file.contains("A-20481") && file.contains("expires") && !file.contains("text"), true)
check("excluded from backup", (try? url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup) ?? false, true)
FillInShared.deleteIfExpired(now: now.addingTimeInterval(120), at: url)
check("not expired: kept", FileManager.default.fileExists(atPath: url.path), true)
FillInShared.deleteIfExpired(now: now.addingTimeInterval(700), at: url)
check("expired: deleted", FileManager.default.fileExists(atPath: url.path), false)
FillInShared.write(entries, now: now, enabled: true, to: url)
FillInShared.write([], now: now, enabled: true, to: url)
check("a use that found nothing leaves no old file", FileManager.default.fileExists(atPath: url.path), false)
print(fails == 0 ? "ALL PASS" : "\(fails) FAILED"); exit(fails == 0 ? 0 : 1)
