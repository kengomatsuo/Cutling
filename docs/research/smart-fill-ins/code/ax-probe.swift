// ax-probe.swift: structure-only probe of an app's Accessibility tree. Prints roles, subroles, attribute NAMES,
// and the LENGTH of titles and values, never their text (unless --show-text is given, used only on windows made for the test).
// Usage: ax-probe <bundle-id> [--depth N] [--window <substring>] [--show-text]
import AppKit
import ApplicationServices

let args = CommandLine.arguments
guard args.count > 1, let app = NSRunningApplication.runningApplications(withBundleIdentifier: args[1]).first else { print("app not running"); exit(1) }
let depth = args.firstIndex(of: "--depth").flatMap { Int(args[$0 + 1]) } ?? 6
let showText = args.contains("--show-text")
print("trusted:", AXIsProcessTrusted(), "pid:", app.processIdentifier, "name:", app.localizedName ?? "?")
let root = AXUIElementCreateApplication(app.processIdentifier)
AXUIElementSetMessagingTimeout(root, 1.0)

func attr(_ e: AXUIElement, _ name: String) -> AnyObject? {
    var v: CFTypeRef?
    return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? (v as AnyObject?) : nil
}
func names(_ e: AXUIElement) -> [String] {
    var a: CFArray?
    return AXUIElementCopyAttributeNames(e, &a) == .success ? (a as? [String] ?? []) : []
}
func describe(_ e: AXUIElement) -> String {
    var parts: [String] = []
    for key in ["AXRole", "AXSubrole", "AXRoleDescription", "AXIdentifier"] {
        if let s = attr(e, key) as? String, !s.isEmpty { parts.append("\(key.dropFirst(2))=\(s)") }
    }
    for key in ["AXTitle", "AXDescription", "AXValue", "AXSelectedText", "AXPlaceholderValue", "AXHelp"] {
        if let s = attr(e, key) as? String, !s.isEmpty { parts.append("\(key.dropFirst(2)).len=\(s.count)" + (showText ? "[\(s.prefix(60))]" : "")) }
    }
    for key in ["AXDocument", "AXURL"] where attr(e, key) != nil { parts.append("\(key.dropFirst(2))=present") }
    return parts.joined(separator: " ")
}
func walk(_ e: AXUIElement, _ level: Int) {
    print(String(repeating: "  ", count: level) + describe(e))
    guard level < depth, let kids = attr(e, "AXChildren") as? [AXUIElement] else { return }
    for k in kids.prefix(40) { walk(k, level + 1) }
}
print("== application attribute names:", names(root).joined(separator: ","))
let wins = (attr(root, "AXWindows") as? [AXUIElement]) ?? []
print("== windows:", wins.map { (attr($0, "AXIdentifier") as? String ?? "?") + "/title.len=" + String((attr($0, "AXTitle") as? String ?? "").count) })
// --window <substring of AXIdentifier or AXTitle> picks that window (so --show-text only reads a window made for the test).
let wanted = args.firstIndex(of: "--window").map { args[$0 + 1] }
let win: AnyObject? = wanted.flatMap { w in wins.first { ((attr($0, "AXIdentifier") as? String ?? "") + (attr($0, "AXTitle") as? String ?? "")).localizedCaseInsensitiveContains(w) } } ?? attr(root, "AXFocusedWindow") ?? attr(root, "AXMainWindow")
if let w = win { let w = w as! AXUIElement; print("== focused or main window:", describe(w)); print("   window attribute names:", names(w).joined(separator: ",")) } else { print("== no focused window") }
if let f = attr(root, "AXFocusedUIElement") { let f = f as! AXUIElement; print("== focused element:", describe(f)); print("   attribute names:", names(f).joined(separator: ",")) } else { print("== no focused element") }
if let w = win { print("== tree under focused window (depth \(depth))"); walk(w as! AXUIElement, 0) }
