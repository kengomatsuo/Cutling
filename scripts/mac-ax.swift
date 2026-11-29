// Reads and presses the elements of a running app through Accessibility, without taking focus:
//   mac-ax dump <pid>                      every element: role, title, description, value, identifier, frame (x y w h, screen points)
//   mac-ax press <pid> <name> [n]          press the nth element (default 0) whose title, description or identifier is <name>
//   mac-ax wins <pid>                      the app's windows: id, x, y, w, h, layer, on screen
// Build once: swiftc -O scripts/mac-ax.swift -o /tmp/mac-ax
import ApplicationServices
import CoreGraphics
import Foundation

let args = CommandLine.arguments
guard args.count >= 3, let pid = pid_t(args[2]) else { print("usage: mac-ax dump|press|wins <pid> ..."); exit(2) }
let app = AXUIElementCreateApplication(pid)

func attr(_ e: AXUIElement, _ name: String) -> AnyObject? {
    var v: AnyObject?
    return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
}
func str(_ e: AXUIElement, _ name: String) -> String { (attr(e, name) as? String) ?? "" }
func children(_ e: AXUIElement) -> [AXUIElement] { (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] }
func frame(_ e: AXUIElement) -> String {
    var p = CGPoint.zero, s = CGSize.zero
    if let v = attr(e, kAXPositionAttribute), AXValueGetValue(v as! AXValue, .cgPoint, &p),
       let w = attr(e, kAXSizeAttribute), AXValueGetValue(w as! AXValue, .cgSize, &s) {
        return String(format: "%.1f %.1f %.1f %.1f", p.x, p.y, s.width, s.height)
    }
    return "-"
}
func roots() -> [AXUIElement] {
    var all = (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? []
    // Popovers and menus are children of the app, not always of its windows.
    for c in children(app) where !all.contains(where: { CFEqual($0, c) }) { all.append(c) }
    return all
}
@discardableResult
func walk(_ e: AXUIElement, _ depth: Int = 0, _ visit: (AXUIElement, Int) -> Bool) -> Bool {
    if visit(e, depth) { return true }
    if depth >= 40 { return false }
    for c in children(e) { if walk(c, depth + 1, visit) { return true } }
    return false
}
func matches(_ e: AXUIElement, _ want: String) -> Bool {
    str(e, kAXTitleAttribute) == want || str(e, kAXDescriptionAttribute) == want || str(e, kAXIdentifierAttribute) == want
        || ((attr(e, kAXValueAttribute) as? String) == want)
}

switch args[1] {
case "dump":
    for r in roots() {
        print("--- \(str(r, kAXRoleAttribute)) \(str(r, kAXTitleAttribute))")
        walk(r) { e, d in
            let v = (attr(e, kAXValueAttribute)).map { "\($0)" } ?? ""
            print("\(String(repeating: " ", count: d))\(str(e, kAXRoleAttribute)) | \(str(e, kAXTitleAttribute)) | \(str(e, kAXDescriptionAttribute)) | \(v.prefix(60)) | \(str(e, kAXIdentifierAttribute)) | \(frame(e))")
            return false
        }
    }
case "press":
    let want = args[3]
    let nth = args.count > 4 ? Int(args[4])! : 0
    var seen = 0
    var done = false
    for r in roots() where !done {
        done = walk(r) { e, _ in
            guard matches(e, want) else { return false }
            var names: CFArray?
            AXUIElementCopyActionNames(e, &names)
            guard let n = names as? [String], n.contains(kAXPressAction as String) else { return false }
            if seen < nth { seen += 1; return false }
            print("pressed \(str(e, kAXRoleAttribute)) \(want) -> \(AXUIElementPerformAction(e, kAXPressAction as CFString).rawValue)")
            return true
        }
    }
    if !done { print("NOT FOUND \(want)"); exit(1) }
case "wins":
    let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]]
    for w in list where (w[kCGWindowOwnerPID as String] as? Int32) == pid {
        let b = w[kCGWindowBounds as String] as! [String: Double]
        let on = (w[kCGWindowIsOnscreen as String] as? Bool) ?? false
        if on, b["Width"]! > 20, b["Height"]! > 10 {
            print(w[kCGWindowNumber as String] as! Int, Int(b["X"]!), Int(b["Y"]!), Int(b["Width"]!), Int(b["Height"]!), w[kCGWindowLayer as String] as? Int ?? 0)
        }
    }
default: exit(2)
}
