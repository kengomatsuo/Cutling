// Prints the text of the first text area of a running app's windows (accessibility API): mac-picker-axtext <pid>
import ApplicationServices
import Foundation

func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    AXUIElementCopyAttributeValue(element, name as CFString, &value)
    return value
}
func find(_ element: AXUIElement, depth: Int = 0) -> String? {
    if depth > 14 { return nil }
    if attribute(element, kAXRoleAttribute) as? String == "AXTextArea" {
        var range = CFRange()
        if let raw = attribute(element, kAXSelectedTextRangeAttribute), AXValueGetValue(raw as! AXValue, .cfRange, &range) {
            FileHandle.standardError.write(Data("caret at \(range.location) of \((attribute(element, kAXValueAttribute) as? String ?? "").count) characters\n".utf8))
        }
        return attribute(element, kAXValueAttribute) as? String ?? ""
    }
    for child in (attribute(element, kAXChildrenAttribute) as? [AXUIElement]) ?? [] {
        if let hit = find(child, depth: depth + 1) { return hit }
    }
    return nil
}
let app = AXUIElementCreateApplication(pid_t(CommandLine.arguments[1])!)
for window in (attribute(app, kAXWindowsAttribute) as? [AXUIElement]) ?? [] {
    if let text = find(window) { print(text); exit(0) }
}
print("no text area")
exit(1)
