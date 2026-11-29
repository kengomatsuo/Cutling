// copy-selection-test.swift: two ways to get the selected text out of the front app on macOS, timed.
// A: Accessibility kAXSelectedTextAttribute (needs Accessibility trust; not allowed in a sandbox per Apple DTS).
// B: simulate cmd-C with CGEvent (PostEvent privilege, sandbox-compatible per DTS), read NSPasteboard, put the old clipboard back.
// Also prints NSPasteboard.accessBehavior (macOS 15.4+) for this process. Run with TextEdit frontmost showing a document.
import AppKit
import ApplicationServices

func ms(_ t0: DispatchTime) -> String { String(format: "%.1f ms", Double(DispatchTime.now().uptimeNanoseconds - t0.uptimeNanoseconds) / 1e6) }
let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.TextEdit").first!
let root = AXUIElementCreateApplication(app.processIdentifier)
var f: CFTypeRef?; AXUIElementCopyAttributeValue(root, "AXFocusedUIElement" as CFString, &f)
let el = f as! AXUIElement
var range = CFRange(location: 0, length: 120); AXUIElementSetAttributeValue(el, "AXSelectedTextRange" as CFString, AXValueCreate(.cfRange, &range)!)

print("pasteboard accessBehavior:", NSPasteboard.general.accessBehavior.rawValue, "(0 default, 1 ask, 2 alwaysAllow, 3 alwaysDeny)")
let tA = DispatchTime.now()
var s: CFTypeRef?; let e = AXUIElementCopyAttributeValue(el, "AXSelectedText" as CFString, &s)
print("A  AX selected text (\(ms(tA)), error \(e.rawValue)): \((s as? String)?.prefix(60) ?? "nil")... [\((s as? String)?.count ?? 0) chars]")

// B: save the clipboard, copy, read, restore
let pb = NSPasteboard.general
let saved: [[(NSPasteboard.PasteboardType, Data)]] = (pb.pasteboardItems ?? []).map { item in item.types.compactMap { t in item.data(forType: t).map { (t, $0) } } }
let before = pb.changeCount
let tB = DispatchTime.now()
let src = CGEventSource(stateID: .combinedSessionState)
let down = CGEvent(keyboardEventSource: src, virtualKey: 0x08, keyDown: true); down?.flags = .maskCommand; down?.post(tap: .cghidEventTap)
let up = CGEvent(keyboardEventSource: src, virtualKey: 0x08, keyDown: false); up?.flags = .maskCommand; up?.post(tap: .cghidEventTap)
var waited = 0.0
while pb.changeCount == before && waited < 1.0 { Thread.sleep(forTimeInterval: 0.01); waited += 0.01 }
let copied = pb.string(forType: .string)
print("B  simulated cmd-C (\(ms(tB)), changeCount moved: \(pb.changeCount != before)): \(copied?.prefix(60) ?? "nil")... [\(copied?.count ?? 0) chars]")
pb.clearContents()
for item in saved { let n = NSPasteboardItem(); for (t, d) in item { n.setData(d, forType: t) }; pb.writeObjects([n]) }
print("clipboard restored: \(saved.count) item(s)")
