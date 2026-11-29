import ApplicationServices
import Foundation
let pid = pid_t(CommandLine.arguments[1])!
let app = AXUIElementCreateApplication(pid)
var extras: CFTypeRef?
let r = AXUIElementCopyAttributeValue(app, "AXExtrasMenuBar" as CFString, &extras)
print("extras result:", r.rawValue)
guard r == .success, let bar = extras else { exit(1) }
var kids: CFTypeRef?
AXUIElementCopyAttributeValue(bar as! AXUIElement, kAXChildrenAttribute as CFString, &kids)
let items = (kids as? [AXUIElement]) ?? []
print("items:", items.count)
for item in items {
    var title: CFTypeRef?; AXUIElementCopyAttributeValue(item, kAXTitleAttribute as CFString, &title)
    var pos: CFTypeRef?; AXUIElementCopyAttributeValue(item, kAXPositionAttribute as CFString, &pos)
    print("item title:", title ?? "nil", "pos:", pos ?? "nil")
    print("press:", AXUIElementPerformAction(item, kAXPressAction as CFString).rawValue)
}
