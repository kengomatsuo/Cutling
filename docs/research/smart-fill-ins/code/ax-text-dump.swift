// ax-text-dump.swift: collects every piece of text an app exposes in one window through Accessibility, so a detector can run on it.
// Usage: ax-text-dump <bundle-id> [--window <substring of title or identifier>] [--manual-ax] [--stats-only]
// --manual-ax sets AXManualAccessibility=true on the app first (Chromium and Electron build their tree only then).
// --only-matching a|b|c prints only the text pieces that contain one of the markers, for windows that also hold the person's own data (a chat list).
// --stats-only prints counts and elapsed time but not the text (use on windows that are not made for the test).
import AppKit
import ApplicationServices

let args = CommandLine.arguments
guard args.count > 1, let app = NSRunningApplication.runningApplications(withBundleIdentifier: args[1]).first else { print("app not running"); exit(1) }
let statsOnly = args.contains("--stats-only")
let markers = args.firstIndex(of: "--only-matching").map { args[$0 + 1].components(separatedBy: "|") }
let root = AXUIElementCreateApplication(app.processIdentifier)
AXUIElementSetMessagingTimeout(root, 1.5)
if args.contains("--manual-ax") { print("set AXManualAccessibility:", AXUIElementSetAttributeValue(root, "AXManualAccessibility" as CFString, kCFBooleanTrue).rawValue) }

func attr(_ e: AXUIElement, _ n: String) -> AnyObject? { var v: CFTypeRef?; return AXUIElementCopyAttributeValue(e, n as CFString, &v) == .success ? v as AnyObject? : nil }
let wins = (attr(root, "AXWindows") as? [AXUIElement]) ?? []
let wanted = args.firstIndex(of: "--window").map { args[$0 + 1] }
let win = (wanted.flatMap { w in wins.first { ((attr($0, "AXIdentifier") as? String ?? "") + "|" + (attr($0, "AXTitle") as? String ?? "")).localizedCaseInsensitiveContains(w) } } ?? (attr(root, "AXFocusedWindow") ?? attr(root, "AXMainWindow")) as! AXUIElement?)
guard let window = win else { print("no window; windows:", wins.count); exit(0) }

let textRoles: Set<String> = ["AXStaticText", "AXTextField", "AXTextArea", "AXLink", "AXHeading", "AXComboBox", "AXWebArea", "AXCell"]
var nodes = 0, textNodes = 0, roles: [String: Int] = [:]
var seen = Set<String>(); var pieces: [String] = []
let t0 = Date(); let deadline = t0.addingTimeInterval(10)
func walk(_ e: AXUIElement, _ depth: Int) {
    guard nodes < 30000, Date() < deadline, depth < 60 else { return }
    nodes += 1
    let role = attr(e, "AXRole") as? String ?? "?"
    roles[role, default: 0] += 1
    if role == "AXSecureTextField" || (attr(e, "AXSubrole") as? String) == "AXSecureTextField" { return }
    if textRoles.contains(role) {
        for key in ["AXValue", "AXTitle", "AXDescription"] {
            if let s = attr(e, key) as? String, !s.isEmpty, seen.insert(s).inserted { pieces.append(s); textNodes += 1; break }
        }
    }
    if let kids = attr(e, "AXChildren") as? [AXUIElement] { for k in kids { walk(k, depth + 1) } }
}
walk(window, 0)
let elapsed = Date().timeIntervalSince(t0)
let kept = markers.map { m in pieces.filter { p in m.contains { p.localizedCaseInsensitiveContains($0) } } } ?? pieces
let joined = kept.joined(separator: "\n")
print(markers != nil ? "(only pieces containing a marker are printed; \(kept.count) of \(pieces.count))" : "")
print(String(format: "nodes=%d textNodes=%d chars=%d elapsed=%.2fs%@", nodes, textNodes, joined.count, elapsed, Date() >= deadline ? " (stopped at 10 s deadline)" : ""))
print("roles:", roles.sorted { $0.value > $1.value }.prefix(8).map { "\($0.key)=\($0.value)" }.joined(separator: " "))
if !statsOnly { print("---- text ----"); print(joined) }
