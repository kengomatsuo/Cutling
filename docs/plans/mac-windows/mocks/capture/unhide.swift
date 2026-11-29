import ApplicationServices
import Foundation
let pid = pid_t(CommandLine.arguments[1])!
let app = AXUIElementCreateApplication(pid)
let hide = CommandLine.arguments.count > 2 && CommandLine.arguments[2] == "hide"
print(AXUIElementSetAttributeValue(app, kAXHiddenAttribute as CFString, (hide ? kCFBooleanTrue : kCFBooleanFalse)).rawValue)
