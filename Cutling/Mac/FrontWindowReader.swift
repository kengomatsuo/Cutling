//
//  FrontWindowReader.swift
//  Cutling: the direct download reads the text of the window that was in front when a fill-in opens, through Accessibility.
//
//  Compiled only into `Cutling (Direct)` (DIRECT_BUILD): the App Store build is sandboxed and holds no code that reads another
//  app's interface (docs/plans/smart-fill-ins/engineering-review.md, 2.4.5). Nothing here runs at the shortcut or at launch:
//  the model calls `read` when a fill-in opens on a cutling with a blank of a known kind, for the one app noted at the shortcut.
//  Bounded to 3,000 elements, 300 ms and 8,000 characters; a field marked as a password is never read and, when focused, stops the read.
//  Full account: docs/plans/smart-fill-ins/README.md, SF4
//

#if os(macOS) && DIRECT_BUILD
import AppKit
import ApplicationServices

/// What one window held, split the way the finder wants it.
struct WindowRead: Sendable {
    var title: String?
    var subject: String?
    /// The To field's entries, for a name.
    var recipients: [String] = []
    var selection: String?
    var text = ""
    /// Short texts near the top of the window (a conversation's header), for the person or group a chat is with.
    var header: [String] = []
    /// The window holds a web page: its title is the page's, not a conversation's, and its header is read inside the page only.
    var isWeb = false
}

enum FrontWindowReader {
    static let nodeCap = 3_000
    static let deadline: TimeInterval = 0.3
    static let characterCap = FillInFinder.maxCharacters

    static func neverRead(_ bundleID: String) -> Bool { FillInNeverRead.contains(bundleID) }

    /// Reading needs the person's yes (the question card) and Accessibility.
    static let enabledKey = "suggestFromFrontApp"
    static var enabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) && !FillInManaged.blocked }

    /// The SF Symbol the app's row and line wear.
    static func glyph(_ bundleID: String) -> String {
        switch bundleID {
        case "com.apple.mail": "envelope"
        case "com.apple.Safari", "com.apple.SafariTechnologyPreview": "safari"
        case "com.apple.Notes": "note.text"
        case "com.apple.MobileSMS": "message"
        case "com.apple.TextEdit": "doc.text"
        default: "macwindow"
        }
    }

    /// Chromium, and apps built on Electron, expose a window's contents only when told to (AXManualAccessibility).
    static func buildsTreeOnRequest(pid: pid_t) -> Bool {
        NSRunningApplication(processIdentifier: pid).map(buildsTreeOnRequest) ?? false
    }

    private static func buildsTreeOnRequest(_ app: NSRunningApplication) -> Bool {
        if ["com.google.Chrome", "com.microsoft.edgemac", "com.brave.Browser", "company.thebrowser.Browser"].contains(app.bundleIdentifier ?? "") { return true }
        guard let url = app.bundleURL else { return false }
        return FileManager.default.fileExists(atPath: url.appendingPathComponent("Contents/Frameworks/Electron Framework.framework").path)
    }

    private static func attribute(_ element: AXUIElement, _ name: String) -> AnyObject? {
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success ? value as AnyObject? : nil
    }

    private static func string(_ element: AXUIElement, _ names: [String]) -> String? {
        for name in names {
            if let text = attribute(element, name) as? String, !text.isEmpty { return text }
        }
        return nil
    }

    /// The window's text, or nil when nothing may be read: the app is on the Never Read list, Accessibility is off, the
    /// window cannot be found, or a password field has the cursor. Runs off the main thread: Accessibility calls wait on the other app.
    nonisolated static func read(_ target: FrontTarget) -> WindowRead? {
        guard AXIsProcessTrusted(), !neverRead(target.bundleID) else { return nil }
        let root = AXUIElementCreateApplication(target.pid)
        AXUIElementSetMessagingTimeout(root, Float(deadline))
        var out = WindowRead()
        if let app = NSRunningApplication(processIdentifier: target.pid), buildsTreeOnRequest(app) {
            _ = AXUIElementSetAttributeValue(root, "AXManualAccessibility" as CFString, kCFBooleanTrue)
        }
        if let focused = attribute(root, kAXFocusedUIElementAttribute) {
            let element = focused as! AXUIElement
            if isSecure(element) { return nil }
            out.selection = string(element, [kAXSelectedTextAttribute])
        }
        guard let window = (attribute(root, kAXFocusedWindowAttribute) ?? attribute(root, kAXMainWindowAttribute)) else { return nil }
        let windowElement = window as! AXUIElement
        out.title = string(windowElement, [kAXTitleAttribute])
        var windowTop: CGFloat = 0, windowHeight: CGFloat = 0
        if let position = attribute(windowElement, kAXPositionAttribute), let size = attribute(windowElement, kAXSizeAttribute) {
            var point = CGPoint.zero, extent = CGSize.zero
            if AXValueGetValue(position as! AXValue, .cgPoint, &point), AXValueGetValue(size as! AXValue, .cgSize, &extent) { windowTop = point.y; windowHeight = extent.height }
        }
        // Inside a web page the header is measured from the page's top, not the window's (the tab strip and toolbar sit above it).
        var regionTop = windowTop, regionHeight = windowHeight
        var webHeader: [String] = [], windowHeader: [String] = []
        var nodes = 0
        var seen = Set<String>()
        var pieces: [String] = []
        let stop = Date().addingTimeInterval(deadline)
        let textRoles: Set<String> = [kAXStaticTextRole, kAXTextFieldRole, kAXTextAreaRole, "AXLink", "AXHeading", kAXComboBoxRole, kAXCellRole]

        func recipients(in element: AXUIElement) {
            var depth = 0
            func gather(_ e: AXUIElement) {
                depth += 1; defer { depth -= 1 }
                guard depth < 8, nodes < nodeCap else { return }
                nodes += 1
                for name in [kAXValueAttribute, kAXTitleAttribute, kAXDescriptionAttribute] {
                    if let text = attribute(e, name) as? String {
                        let cleaned = text.replacingOccurrences(of: "\u{FFFC}", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                        if !cleaned.isEmpty, !cleaned.hasSuffix(":"), !out.recipients.contains(cleaned) { out.recipients.append(cleaned); break }
                    }
                }
                for child in (attribute(e, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { gather(child) }
            }
            gather(element)
        }

        func walk(_ element: AXUIElement, _ depth: Int) {
            guard nodes < nodeCap, Date() < stop, depth < 60 else { return }
            nodes += 1
            let role = attribute(element, kAXRoleAttribute) as? String ?? ""
            if role == "AXSecureTextField" || (attribute(element, kAXSubroleAttribute) as? String) == "AXSecureTextField" { return }
            if role == "AXWebArea", !out.isWeb, let position = attribute(element, kAXPositionAttribute), let size = attribute(element, kAXSizeAttribute) {
                var point = CGPoint.zero, extent = CGSize.zero
                if AXValueGetValue(position as! AXValue, .cgPoint, &point), AXValueGetValue(size as! AXValue, .cgSize, &extent), extent.height > 100 {
                    out.isWeb = true; regionTop = point.y; regionHeight = extent.height
                }
            }
            let identifier = attribute(element, kAXIdentifierAttribute) as? String ?? ""
            // Mail's compose window names its fields: the To line gives the name, the subject names the window.
            if identifier == "Mail.toField" { recipients(in: element); return }
            if identifier == "Mail.ccField" || identifier == "Mail.bccField" || identifier == "Mail.fromField" { return }
            if identifier == "Mail.subjectField" { out.subject = string(element, [kAXValueAttribute]); return }
            if textRoles.contains(role), let text = string(element, [kAXValueAttribute, kAXTitleAttribute, kAXDescriptionAttribute]), seen.insert(text).inserted {
                pieces.append(text)
                // A short text in the top sixth of the window may be the conversation's header.
                if text.count <= 40, regionHeight > 0, (out.isWeb ? webHeader : windowHeader).count < 8, let position = attribute(element, kAXPositionAttribute) {
                    var point = CGPoint.zero
                    if AXValueGetValue(position as! AXValue, .cgPoint, &point), point.y >= regionTop, point.y - regionTop < regionHeight / 6 {
                        if out.isWeb { webHeader.append(text) } else { windowHeader.append(text) }
                    }
                }
            }
            for child in (attribute(element, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { walk(child, depth + 1) }
        }
        walk(windowElement, 0)
        out.header = out.isWeb ? webHeader : windowHeader
        out.text = String(pieces.joined(separator: "\n").prefix(characterCap))
        return out
    }

    /// Whether the app's focused element is a password field: a picture of that window is then never taken.
    nonisolated static func passwordFieldFocused(pid: pid_t) -> Bool {
        guard AXIsProcessTrusted() else { return false }
        let root = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(root, Float(deadline))
        guard let focused = attribute(root, kAXFocusedUIElementAttribute) else { return false }
        return isSecure(focused as! AXUIElement)
    }

    private static func isSecure(_ element: AXUIElement) -> Bool {
        (attribute(element, kAXRoleAttribute) as? String) == "AXSecureTextField" || (attribute(element, kAXSubroleAttribute) as? String) == "AXSecureTextField"
    }
}
#endif
