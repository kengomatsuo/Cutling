import AppKit
import ApplicationServices
let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Safari").first!
let root = AXUIElementCreateApplication(app.processIdentifier)
var f: CFTypeRef?; AXUIElementCopyAttributeValue(root, "AXFocusedUIElement" as CFString, &f)
let el = f as! AXUIElement
var r: CFTypeRef?
let e1 = AXUIElementCopyAttributeValue(el, "AXSelectedTextMarkerRange" as CFString, &r)
print("AXSelectedTextMarkerRange error:", e1.rawValue)
if e1 == .success, let range = r {
    var s: CFTypeRef?
    let t0 = Date()
    let e2 = AXUIElementCopyParameterizedAttributeValue(el, "AXStringForTextMarkerRange" as CFString, range, &s)
    print("AXStringForTextMarkerRange error:", e2.rawValue, String(format: "%.1f ms", Date().timeIntervalSince(t0) * 1000), "chars:", (s as? String)?.count ?? -1, "|", ((s as? String) ?? "").prefix(70).replacingOccurrences(of: "\n", with: " "))
}
