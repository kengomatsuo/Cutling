import AppKit
import Foundation

// --summary prints only whether a recipient was found, which kinds were found and by which route: no value and no text, for apps holding real conversations.
let summary = CommandLine.arguments.contains("--summary")
guard let bundleID = CommandLine.arguments.dropFirst().first(where: { $0 != "--summary" }),
      let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first else { print("app not running"); exit(1) }
let target = FrontTarget(pid: app.processIdentifier, bundleID: bundleID, name: app.localizedName ?? bundleID)
let t0 = DispatchTime.now()
guard let read = FrontWindowReader.read(target) else { print("nothing read (not trusted, never-read app, or a password field has focus)"); exit(0) }
let readMs = Double(DispatchTime.now().uptimeNanoseconds - t0.uptimeNanoseconds) / 1e6
if summary {
    let sema = DispatchSemaphore(value: 0)
    Task {
        let found = await FillInFinder.find(in: read.text, route: .text, now: Date(), locale: Locale(identifier: "en_US"))
        let toLine = read.recipients.compactMap(FillInFinder.recipientName).first != nil
        let header = (read.header + (read.isWeb ? [] : [read.title].compactMap { $0 })).contains { FillInFinder.chatName($0) != nil }
        let kinds = Dictionary(grouping: found, by: { $0.kind.rawValue }).mapValues(\.count).sorted { $0.key < $1.key }.map { "\($0.key)x\($0.value)" }.joined(separator: ",")
        let titleYes = read.isWeb ? false : read.title.map { FillInFinder.chatName($0) != nil } ?? false
        let headerIndex = read.header.firstIndex { FillInFinder.chatName($0) != nil }
        print("  where: web page \(read.isWeb), window title \(titleYes ? "yes" : "no"), header text #\(headerIndex.map(String.init) ?? "none") of \(read.header.count), name length \((headerIndex.flatMap { FillInFinder.chatName(read.header[$0])?.full.count }) ?? -1)")
        print("\(bundleID): recipient=\(toLine ? "yes (To line)" : header ? "yes (header or title)" : "no") kinds=[\(kinds)] route=accessibility text, \(read.text.count) chars, \(read.header.count) header texts")
        sema.signal()
    }
    sema.wait()
    exit(0)
}
print(String(format: "read in %.0f ms: title=%@ subject=%@ recipients=%@ chars=%d", readMs, read.title ?? "-", read.subject ?? "-", read.recipients.description, read.text.count))
let sema = DispatchSemaphore(value: 0)
Task {
    let t1 = DispatchTime.now()
    let found = await FillInFinder.find(in: read.text, route: .text, now: Date(), locale: Locale(identifier: "en_US"))
    print(String(format: "found %d in %.1f ms", found.count, Double(DispatchTime.now().uptimeNanoseconds - t1.uptimeNanoseconds) / 1e6))
    for c in found { print("  ", c.kind.rawValue, "|", c.value, "| rank", c.rank) }
    if let to = read.recipients.compactMap(FillInFinder.recipientName).first { print("   name from To:", to.first, "/", to.full) }
    sema.signal()
}
sema.wait()
