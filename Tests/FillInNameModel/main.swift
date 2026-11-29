import Foundation
let corpus = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../docs/research/smart-fill-ins/code/corpus").standardized
print("available:", FillInNameModel.available)
guard FillInNameModel.available else { print("model unavailable on this Mac: nothing to check"); exit(0) }
var fails = 0
// The first request of a process is the slow one (the app prewarms when a fill-in opens): it is not timed here.
FillInNameModel.prewarm()
_ = await FillInNameModel.names(in: "Hi Anna, this is Tom.")
for (file, want) in [("en.txt", "Sari"), ("id.txt", "Andi"), ("ja.txt", "田中健二")] {
    let text = try! String(contentsOf: corpus.appendingPathComponent(file), encoding: .utf8)
    let t0 = Date()
    let got = await FillInNameModel.names(in: text)
    print(file, String(format: "%.1f s", Date().timeIntervalSince(t0)), "addressed=\(got?.addressed ?? "nil") sender=\(got?.sender ?? "nil")")
    if got?.addressed != want { fails += 1; print("FAIL \(file): addressed should be \(want)") }
}
print(fails == 0 ? "ALL PASS" : "\(fails) FAILED"); exit(fails == 0 ? 0 : 1)
