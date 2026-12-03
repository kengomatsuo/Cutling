//
//  SystemKeyboardHeight.swift
//  Cutling
//
//  How tall Apple's keyboard stands on this device, for the Cutling keyboard to stand as tall: recorded by the app from its
//  own fields (iOS reports the keyboard's frame to the app that shows it, never to a keyboard extension), per screen size
//  and orientation, in the App Group. The keyboard reads it. docs/research/keyboard-height.md.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import UIKit

enum SystemKeyboardHeight {
    /// App Group defaults keys, each [screen key: keyboard frame height in points] as the app saw them: Apple's keyboard,
    /// its tallest (the predictive row on), and Cutling's, its latest.
    nonisolated static let appleKey = "systemKeyboardHeights"
    nonisolated static let cutlingKey = "cutlingKeyboardFrameHeights"
    /// Darwin notices the Cutling keyboard posts as it appears and goes, so the app knows which keyboard each frame is.
    nonisolated static let cutlingShownNotice = "com.matsuokengo.Cutling.keyboardShown"
    nonisolated static let cutlingHiddenNotice = "com.matsuokengo.Cutling.keyboardHidden"

    /// One key per screen size and orientation: width by height in points, as the screen stands now.
    nonisolated static func key(for size: CGSize) -> String { "\(Int(size.width.rounded()))x\(Int(size.height.rounded()))" }

    nonisolated static func recorded(_ store: String, for size: CGSize) -> CGFloat? {
        let all = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.dictionary(forKey: store) as? [String: Double]
        return all?[key(for: size)].map { CGFloat($0) }
    }
}

#if MAIN_APP
/// Watches the keyboard the app's own fields show and saves Apple's height for this screen and orientation.
@MainActor final class SystemKeyboardRecorder {
    static let shared = SystemKeyboardRecorder()
    /// Whether Cutling's own keyboard is the one up (its Darwin notices).
    private var cutlingUp = false
    private var started = false

    func start() {
        guard !started else { return }
        started = true
        NotificationCenter.default.addObserver(forName: UIResponder.keyboardDidShowNotification, object: nil, queue: .main) { note in
            let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
            MainActor.assumeIsolated { self.record(frame) }
        }
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        for (name, up) in [(SystemKeyboardHeight.cutlingShownNotice, true), (SystemKeyboardHeight.cutlingHiddenNotice, false)] {
            let observer = Unmanaged.passUnretained(self).toOpaque()
            let callback: CFNotificationCallback = up
                ? { _, observer, _, _, _ in
                    guard let observer else { return }
                    let me = Unmanaged<SystemKeyboardRecorder>.fromOpaque(observer).takeUnretainedValue()
                    DispatchQueue.main.async { me.cutlingUp = true }
                }
                : { _, observer, _, _, _ in
                    guard let observer else { return }
                    let me = Unmanaged<SystemKeyboardRecorder>.fromOpaque(observer).takeUnretainedValue()
                    DispatchQueue.main.async { me.cutlingUp = false }
                }
            CFNotificationCenterAddObserver(center, observer, callback, name as CFString, nil, .deliverImmediately)
        }
    }

    /// Saves the frame of the keyboard the app's field shows, docked across the whole width of the screen (not a floating
    /// or split iPad keyboard, not the strip a hardware keyboard leaves): Apple's, keeping its tallest, or Cutling's.
    private func record(_ frame: CGRect?) {
        guard let frame,
              let screen = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.screen }).first else { return }
        let bounds = screen.bounds
        guard abs(frame.width - bounds.width) < 1, abs(frame.maxY - bounds.maxY) < 1, frame.height > 120 else { return }
        let store = cutlingUp ? SystemKeyboardHeight.cutlingKey : SystemKeyboardHeight.appleKey
        let defaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        var all = defaults?.dictionary(forKey: store) as? [String: Double] ?? [:]
        let key = SystemKeyboardHeight.key(for: bounds.size)
        let height = Double(frame.height)
        if !cutlingUp, let kept = all[key], kept >= height { return }
        guard all[key] != height else { return }
        all[key] = height
        defaults?.set(all, forKey: store)
    }
}
#endif
#endif
