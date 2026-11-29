import Foundation
// The three small types FrontWindowReader takes from the picker's code (MacPickerSuggest.swift), so the reader builds alone.
enum FillInManaged { static var blocked: Bool { false } }
struct FrontTarget: Equatable, Sendable { let pid: pid_t; let bundleID: String; let name: String }
enum FillInNeverRead {
    static let defaults = ["com.apple.Passwords", "com.1password.1password", "com.apple.keychainaccess", "com.agilebits.onepassword7"]
    static func contains(_ bundleID: String) -> Bool { defaults.contains(bundleID) }
}
enum FillInDefaults { static let store = UserDefaults.standard }
