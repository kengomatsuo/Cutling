import AppKit
import ApplicationServices
let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.TextEdit").first!
let root = AXUIElementCreateApplication(app.processIdentifier)
var f: CFTypeRef?; AXUIElementCopyAttributeValue(root, "AXFocusedUIElement" as CFString, &f)
let el = f as! AXUIElement
var r = CFRange(location: 5, length: 4)
let v = AXValueCreate(.cfRange, &r)!
print("set:", AXUIElementSetAttributeValue(el, "AXSelectedTextRange" as CFString, v).rawValue)
var s: CFTypeRef?; print("get:", AXUIElementCopyAttributeValue(el, "AXSelectedText" as CFString, &s).rawValue, s as? String ?? "nil")
var str: CFTypeRef?; var r2 = CFRange(location: 0, length: 10); let rv = AXValueCreate(.cfRange, &r2)!
print("stringForRange:", AXUIElementCopyParameterizedAttributeValue(el, "AXStringForRange" as CFString, rv, &str).rawValue, str as? String ?? "nil")
