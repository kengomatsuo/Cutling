import AppKit
import ApplicationServices
let bid = CommandLine.arguments[1]
let app = NSRunningApplication.runningApplications(withBundleIdentifier: bid).first!
app.activate(options: [.activateAllWindows]); Thread.sleep(forTimeInterval: 0.8)
let src = CGEventSource(stateID: .combinedSessionState)
for down in [true, false] { let e = CGEvent(keyboardEventSource: src, virtualKey: 0x00, keyDown: down); e?.flags = .maskCommand; e?.post(tap: .cghidEventTap) }   // cmd-A
Thread.sleep(forTimeInterval: 0.5)
let root = AXUIElementCreateApplication(app.processIdentifier)
func attr(_ e: AXUIElement, _ n: String) -> AnyObject? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v as AnyObject? : nil }
if let f = attr(root, "AXFocusedUIElement") {
    let el = f as! AXUIElement
    let t0 = Date()
    let sel = attr(el, "AXSelectedText") as? String
    print("focused role:", attr(el, "AXRole") as? String ?? "?", "| selected chars:", sel?.count ?? -1, String(format: "| %.1f ms", Date().timeIntervalSince(t0) * 1000))
    if let sel { print("first 80:", sel.prefix(80).replacingOccurrences(of: "\n", with: " ")) }
} else { print("no focused element") }
