//
//  KeyboardStatus.swift
//  Cutling
//
//  The one reader of whether the Cutling keyboard is added and has Full Access, for every
//  setup screen. "Added" comes from the AppleKeyboards list iOS keeps in the app's defaults
//  (hex, Keyman and voicekey read the same key; docs/research/onboarding/apple/notes.md
//  rows 15-17); Full Access only from the keyboard itself, which writes its
//  `hasFullAccess` into the App Group once it has run.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import SwiftUI

@MainActor @Observable
final class KeyboardStatus {
    private(set) var keyboardAdded = false
    private(set) var fullAccess = false

    @ObservationIgnored private var timer: Timer?

    init() { refresh() }

    func refresh() {
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        let keyboards = UserDefaults.standard.stringArray(forKey: "AppleKeyboards") ?? []
        let added = keyboards.contains { $0.hasPrefix(bundleID) }
        let access = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.bool(forKey: "hasFullAccess") ?? false
        // Assign only on change, so a poll that finds nothing new redraws nothing.
        if added != keyboardAdded { keyboardAdded = added }
        if access != fullAccess { fullAccess = access }
    }

    /// Polls once a second while a setup screen is up: coming back from Settings and the
    /// keyboard's first run both change the answer without any event the app can observe.
    func startPolling() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    func stopPolling() {
        timer?.invalidate()
        timer = nil
    }

    /// The Darwin notice the keyboard posts each time it shows without Full Access. The keyboard cannot record that itself:
    /// without Full Access the App Group takes no write from it, so the `true` it wrote while it had access would stand for
    /// good. The app, in front while its own field shows the keyboard (Try It, search, an editor), records the `false`.
    nonisolated static let withoutFullAccessNotice = "com.matsuokengo.Cutling.keyboardWithoutFullAccess"
    /// Posted in the app after it records the keyboard's lost Full Access, for screens that read the flag on their own.
    static let changed = Notification.Name("KeyboardStatusChanged")

    /// Called once at launch.
    static func listenForLostFullAccess() {
        unsafe CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(), nil,
            { _, _, _, _, _ in
                DispatchQueue.main.async {
                    let defaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
                    guard defaults?.bool(forKey: "hasFullAccess") == true else { return }
                    defaults?.set(false, forKey: "hasFullAccess")
                    NotificationCenter.default.post(name: Notification.Name("KeyboardStatusChanged"), object: nil)
                }
            },
            withoutFullAccessNotice as CFString, nil, .deliverImmediately
        )
    }
}
#endif
