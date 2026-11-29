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

/// The app that was in front, noted when the shortcut was pressed. Nothing of its window is read until a fill-in opens.
struct FrontTarget: Equatable, Sendable {
    let pid: pid_t
    let bundleID: String
    let name: String
}

/// What one window held, split the way the finder wants it.
struct WindowRead: Sendable {
    var title: String?
    var subject: String?
    /// The To field's entries, for a name.
    var recipients: [String] = []
    var selection: String?
    var text = ""
    /// Chromium and Electron apps build their tree only after being asked, and the first read may be thin.
    var askedForTree = false
}

enum FrontWindowReader {
    static let nodeCap = 3_000
    static let deadline: TimeInterval = 0.3
    static let characterCap = FillInFinder.maxCharacters

    /// Apps that never get read, by bundle ID: the person's list in Settings, and these.
    static let alwaysNever: Set<String> = ["com.apple.Passwords", "com.1password.1password", "com.apple.keychainaccess", "com.agilebits.onepassword7"]
    static let neverKey = "fillInNeverRead"

    static func neverRead(_ bundleID: String) -> Bool {
        alwaysNever.contains(bundleID) || (UserDefaults.standard.stringArray(forKey: neverKey) ?? []).contains(bundleID)
    }

    /// Reading needs the person's yes (the question card) and Accessibility.
    static let enabledKey = "suggestFromFrontApp"
    static var enabled: Bool { UserDefaults.standard.bool(forKey: enabledKey) }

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
            out.askedForTree = AXUIElementSetAttributeValue(root, "AXManualAccessibility" as CFString, kCFBooleanTrue) == .success
        }
        if let focused = attribute(root, kAXFocusedUIElementAttribute) {
            let element = focused as! AXUIElement
            if isSecure(element) { return nil }
            out.selection = string(element, [kAXSelectedTextAttribute])
        }
        guard let window = (attribute(root, kAXFocusedWindowAttribute) ?? attribute(root, kAXMainWindowAttribute)) else { return nil }
        let windowElement = window as! AXUIElement
        out.title = string(windowElement, [kAXTitleAttribute])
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
            let identifier = attribute(element, kAXIdentifierAttribute) as? String ?? ""
            // Mail's compose window names its fields: the To line gives the name, the subject names the window.
            if identifier == "Mail.toField" { recipients(in: element); return }
            if identifier == "Mail.ccField" || identifier == "Mail.bccField" || identifier == "Mail.fromField" { return }
            if identifier == "Mail.subjectField" { out.subject = string(element, [kAXValueAttribute]); return }
            if textRoles.contains(role), let text = string(element, [kAXValueAttribute, kAXTitleAttribute, kAXDescriptionAttribute]), seen.insert(text).inserted {
                pieces.append(text)
            }
            for child in (attribute(element, kAXChildrenAttribute) as? [AXUIElement]) ?? [] { walk(child, depth + 1) }
        }
        walk(windowElement, 0)
        out.text = String(pieces.joined(separator: "\n").prefix(characterCap))
        return out
    }

    private static func isSecure(_ element: AXUIElement) -> Bool {
        (attribute(element, kAXRoleAttribute) as? String) == "AXSecureTextField" || (attribute(element, kAXSubroleAttribute) as? String) == "AXSecureTextField"
    }
}
#endif
