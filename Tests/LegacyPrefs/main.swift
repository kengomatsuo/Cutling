import Foundation
var fails = 0
func check<T: Equatable>(_ name: String, _ got: T, _ want: T) {
    if got == want { print("ok  ", name) } else { fails += 1; print("FAIL", name, "\n   got: \(got)\n  want: \(want)") }
}
let suite = "cutling.legacy-prefs-test.\(UUID().uuidString)"
let defaults = UserDefaults(suiteName: suite)!
defer { defaults.removePersistentDomain(forName: suite) }
let home = NSTemporaryDirectory() + "legacy-home-\(UUID().uuidString)"
let bundle = "com.example.cutling"
let plist = LegacyPrefsMigration.containerPlist(bundleID: bundle, home: home)
try! FileManager.default.createDirectory(at: plist.deletingLastPathComponent(), withIntermediateDirectories: true)
let old: [String: Any] = ["pasteDirectly": true, "captureClipboardHistory": false, "iCloudSyncEnabled": true, "hotkey": ["key": 9, "mods": 768],
                          "hasOnboarded": true, "AppleLanguages": ["ja"], "NSWindow Frame x": "1 2 3 4"]
try! PropertyListSerialization.data(fromPropertyList: old, format: .binary, options: 0).write(to: plist)

defaults.set(false, forKey: "captureClipboardHistory")
defaults.set("kept", forKey: "hasOnboarded")
check("sandboxed build copies nothing", LegacyPrefsMigration.runIfNeeded(defaults: defaults, bundleID: bundle, home: home, sandboxed: true), nil)
check("unsandboxed copies the app's keys it lacks", LegacyPrefsMigration.runIfNeeded(defaults: defaults, bundleID: bundle, home: home, sandboxed: false), 3)
check("Paste Directly carried", defaults.bool(forKey: "pasteDirectly"), true)
check("iCloud sync carried", defaults.bool(forKey: "iCloudSyncEnabled"), true)
check("the hotkey carried", (defaults.dictionary(forKey: "hotkey") as? [String: Int]) ?? [:], ["key": 9, "mods": 768])
check("a value already there is not overwritten", defaults.string(forKey: "hasOnboarded"), "kept")
check("system keys stay behind", defaults.persistentDomain(forName: suite)?["AppleLanguages"] == nil && defaults.persistentDomain(forName: suite)?["NSWindow Frame x"] == nil, true)
defaults.set(false, forKey: "pasteDirectly")
check("a second launch does nothing", LegacyPrefsMigration.runIfNeeded(defaults: defaults, bundleID: bundle, home: home, sandboxed: false), nil)
check("and changes nothing", defaults.bool(forKey: "pasteDirectly"), false)
let fresh = UserDefaults(suiteName: suite + ".fresh")!
defer { fresh.removePersistentDomain(forName: suite + ".fresh") }
check("a fresh install has no container: nothing to copy", LegacyPrefsMigration.runIfNeeded(defaults: fresh, bundleID: "com.example.none", home: home, sandboxed: false), 0)
check("and is marked done", fresh.bool(forKey: LegacyPrefsMigration.doneKey), true)
print(fails == 0 ? "ALL PASS" : "\(fails) FAILED"); exit(fails == 0 ? 0 : 1)
