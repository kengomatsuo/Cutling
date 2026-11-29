//
//  LegacyPrefsMigration.swift
//  Cutling: carries the sandboxed direct download's settings over once, when the build stops being sandboxed.
//
//  An unsandboxed app reads `~/Library/Preferences`, not its container's copy, so Paste Directly, History, iCloud sync,
//  the hotkey and the Welcome state would reset on update. The cutlings themselves live in the App Group and are untouched.
//  Replay-safe: a key the new domain already holds is never overwritten, and a done flag stops later launches.
//  Full account: docs/plans/smart-fill-ins/README.md, SF11.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(macOS) && DIRECT_BUILD
import Foundation

enum LegacyPrefsMigration {
    static let doneKey = "legacySandboxPrefsMigrated"

    /// The container's preferences file of an app with this bundle ID, in the person's real home folder.
    static func containerPlist(bundleID: String, home: String) -> URL {
        URL(fileURLWithPath: home).appendingPathComponent("Library/Containers/\(bundleID)/Data/Library/Preferences/\(bundleID).plist")
    }

    /// The old values worth carrying: the app's own keys, not the system's (`Apple…`, `NS…`) and not what the new domain holds.
    static func keysToCopy(old: [String: Any], has: (String) -> Bool) -> [String: Any] {
        old.filter { key, _ in !key.hasPrefix("Apple") && !key.hasPrefix("NS") && !has(key) }
    }

    /// Run at launch of the unsandboxed build. Returns how many keys were copied (nil: nothing to do, or already done).
    @discardableResult
    static func runIfNeeded(defaults: UserDefaults = .standard, bundleID: String = Bundle.main.bundleIdentifier ?? "",
                            home: String = NSHomeDirectory(), sandboxed: Bool = ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil) -> Int? {
        guard !sandboxed, !defaults.bool(forKey: doneKey) else { return nil }
        defer { defaults.set(true, forKey: doneKey) }
        let url = containerPlist(bundleID: bundleID, home: home)
        guard let data = try? Data(contentsOf: url),
              let old = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return 0 }
        let copy = keysToCopy(old: old) { defaults.object(forKey: $0) != nil }
        for (key, value) in copy { defaults.set(value, forKey: key) }
        return copy.count
    }
}
#endif
