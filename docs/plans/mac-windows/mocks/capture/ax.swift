import ApplicationServices
import CoreGraphics
import Foundation

let args = CommandLine.arguments
let cmd = args[1]
let pid = pid_t(args[2])!
let app = AXUIElementCreateApplication(pid)

func attr(_ e: AXUIElement, _ name: String) -> AnyObject? {
    var v: AnyObject?
    return AXUIElementCopyAttributeValue(e, name as CFString, &v) == .success ? v : nil
}
func str(_ e: AXUIElement, _ name: String) -> String { (attr(e, name) as? String) ?? "" }
func children(_ e: AXUIElement) -> [AXUIElement] { (attr(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] }
func windows() -> [AXUIElement] { (attr(app, kAXWindowsAttribute) as? [AXUIElement]) ?? [] }

func walk(_ e: AXUIElement, depth: Int = 0, max: Int = 40, _ visit: (AXUIElement, Int) -> Bool) -> Bool {
    if visit(e, depth) { return true }
    if depth >= max { return false }
    for c in children(e) { if walk(c, depth: depth + 1, max: max, visit) { return true } }
    return false
}
func label(_ e: AXUIElement) -> String {
    "\(str(e, kAXRoleAttribute)) t=\(str(e, kAXTitleAttribute)) d=\(str(e, kAXDescriptionAttribute)) id=\(str(e, kAXIdentifierAttribute)) v=\((attr(e, kAXValueAttribute)).map { "\($0)" } ?? "")".prefix(160).description
}
func matches(_ e: AXUIElement, _ want: String) -> Bool {
    str(e, kAXTitleAttribute) == want || str(e, kAXDescriptionAttribute) == want || str(e, kAXIdentifierAttribute) == want
}

switch cmd {
case "wins":
    let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as! [[String: Any]]
    for w in list where (w[kCGWindowOwnerPID as String] as? Int32) == pid {
        let b = w[kCGWindowBounds as String] as! [String: Double]
        let on = (w[kCGWindowIsOnscreen as String] as? Bool) ?? false
        print(w[kCGWindowNumber as String] as! Int, Int(b["Width"]!), Int(b["Height"]!), w[kCGWindowLayer as String] as? Int ?? 0, on ? "on" : "off", Int(b["X"]!), Int(b["Y"]!), (w[kCGWindowName as String] as? String) ?? "")
    }
case "dump":
    let maxDepth = args.count > 3 ? Int(args[3])! : 40
    for w in windows() { _ = walk(w, max: maxDepth) { e, d in print(String(repeating: "  ", count: d) + label(e)); return false } }
case "press":
    let want = args[3]
    let nth = args.count > 4 ? Int(args[4])! : 0
    var seen = 0, done = false
    for w in windows() where !done {
        done = walk(w) { e, _ in
            guard matches(e, want) else { return false }
            var names: CFArray?
            AXUIElementCopyActionNames(e, &names)
            guard let n = names as? [String], n.contains(kAXPressAction as String) else { return false }
            if seen < nth { seen += 1; return false }
            let r = AXUIElementPerformAction(e, kAXPressAction as CFString)
            print("pressed \(label(e)) -> \(r.rawValue)")
            return true
        }
    }
    if !done { print("NOT FOUND \(want)"); exit(1) }
case "pressrole":
    let role = args[3]; let nth = Int(args[4])!
    var seen = 0, done = false
    for w in windows() where !done {
        done = walk(w) { e, _ in
            guard str(e, kAXRoleAttribute) == role else { return false }
            if seen < nth { seen += 1; return false }
            print("pressed \(label(e)) -> \(AXUIElementPerformAction(e, kAXPressAction as CFString).rawValue)"); return true
        }
    }
    if !done { print("NOT FOUND role"); exit(1) }
case "menu":
    guard let bar = attr(app, kAXMenuBarAttribute) else { print("no menu bar"); exit(1) }
    let barEl = bar as! AXUIElement
    if args.count == 3 { for m in children(barEl) { print(str(m, kAXTitleAttribute)); for sub in children(m) { for i in children(sub) { print("   ", str(i, kAXTitleAttribute)) } } }; break }
    for m in children(barEl) where str(m, kAXTitleAttribute) == args[3] {
        for sub in children(m) { for i in children(sub) where str(i, kAXTitleAttribute) == args[4] {
            print("menu -> \(AXUIElementPerformAction(i, kAXPressAction as CFString).rawValue)"); exit(0) } }
    }
    print("NOT FOUND menu"); exit(1)
case "scroll":
    let frac = Double(args[3])!
    var bars: [AXUIElement] = []
    for w in windows() { _ = walk(w) { e, _ in
        if str(e, kAXRoleAttribute) == "AXScrollBar", str(e, kAXOrientationAttribute) == "AXVerticalOrientation" { bars.append(e) }
        return false } }
    guard !bars.isEmpty else { print("no scrollbar"); exit(1) }
    let pick = args.count > 4 ? bars[min(Int(args[4])!, bars.count - 1)] : bars[bars.count - 1]
    print("scroll(\(bars.count)) -> \(AXUIElementSetAttributeValue(pick, kAXValueAttribute as CFString, frac as CFNumber).rawValue)")
case "move":
    var p = CGPoint(x: Double(args[3])!, y: Double(args[4])!)
    for w in windows() { let v = AXValueCreate(.cgPoint, &p)!; print("move -> \(AXUIElementSetAttributeValue(w, kAXPositionAttribute as CFString, v).rawValue)") }
default: print("?")
}
