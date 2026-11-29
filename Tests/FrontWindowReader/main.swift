import AppKit
import Foundation

guard let bundleID = CommandLine.arguments.dropFirst().first,
      let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first else { print("app not running"); exit(1) }
let target = FrontTarget(pid: app.processIdentifier, bundleID: bundleID, name: app.localizedName ?? bundleID)
let t0 = DispatchTime.now()
guard let read = FrontWindowReader.read(target) else { print("nothing read (not trusted, never-read app, or a password field has focus)"); exit(0) }
let readMs = Double(DispatchTime.now().uptimeNanoseconds - t0.uptimeNanoseconds) / 1e6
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
