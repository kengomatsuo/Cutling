// Presses a control of a running app through the accessibility API (no pointer): mac-picker-ax <pid> <needle> [press|showmenu]
// Finds the first element (any window) whose title, description, help or value contains <needle> and performs the action.
import ApplicationServices
import Foundation

let pid = pid_t(CommandLine.arguments[1])!
let needle = CommandLine.arguments[2]
let action = CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : "press"
let app = AXUIElementCreateApplication(pid)

func text(_ element: AXUIElement, _ attribute: String) -> String {
    var value: CFTypeRef?
    AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
    return (value as? String) ?? ""
}

func find(_ element: AXUIElement, depth: Int = 0) -> AXUIElement? {
    if depth > 14 { return nil }
    let role = text(element, kAXRoleAttribute)
    if ["AXButton", "AXMenuButton", "AXPopUpButton", "AXGroup", "AXStaticText"].contains(role) || role.isEmpty == false {
        let haystack = [kAXTitleAttribute, kAXDescriptionAttribute, kAXHelpAttribute, kAXValueAttribute].map { text(element, $0) }.joined(separator: "|")
        if haystack.contains(needle), ["AXButton", "AXMenuButton", "AXPopUpButton", "AXGroup"].contains(role) { return element }
    }
    var children: CFTypeRef?
    AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children)
    for child in (children as? [AXUIElement]) ?? [] {
        if let hit = find(child, depth: depth + 1) { return hit }
    }
    return nil
}

var windows: CFTypeRef?
AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &windows)
for window in (windows as? [AXUIElement]) ?? [] {
    if let hit = find(window) {
        let name = action == "showmenu" ? "AXShowMenu" : kAXPressAction
        let result = AXUIElementPerformAction(hit, name as CFString)
        print("found role=\(text(hit, kAXRoleAttribute)) title=\(text(hit, kAXTitleAttribute)) desc=\(text(hit, kAXDescriptionAttribute)) -> \(name) = \(result.rawValue)")
        exit(0)
    }
}
print("not found: \(needle)")
exit(1)
