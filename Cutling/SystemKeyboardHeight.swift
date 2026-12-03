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
import os

/// What the recorder saw and kept, at debug level (scripts/keyboard-height-probe.sh reads it).
private let frameLog = Logger(subsystem: "com.matsuokengo.Cutling", category: "launch")

enum SystemKeyboardHeight {
    /// App Group defaults keys, each [screen key: keyboard frame height in points] as the app last saw them in a plain field
    /// with autocorrection on: Apple's keyboard (its predictive row showing) and Cutling's.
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
        // Frame changes, not only showings: switching keyboards in a field already open sends no did-show.
        for name in [UIResponder.keyboardWillChangeFrameNotification, UIResponder.keyboardDidChangeFrameNotification, UIResponder.keyboardDidShowNotification] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { note in
                let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
                MainActor.assumeIsolated { self.consider(frame) }
            }
        }
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        for (name, up) in [(SystemKeyboardHeight.cutlingShownNotice, true), (SystemKeyboardHeight.cutlingHiddenNotice, false)] {
            let observer = Unmanaged.passUnretained(self).toOpaque()
            let callback: CFNotificationCallback = up
                ? { _, observer, _, _, _ in
                    guard let observer else { return }
                    let me = Unmanaged<SystemKeyboardRecorder>.fromOpaque(observer).takeUnretainedValue()
                    DispatchQueue.main.async { me.cutlingUp = true; me.readCutlingFrame() }
                }
                : { _, observer, _, _, _ in
                    guard let observer else { return }
                    let me = Unmanaged<SystemKeyboardRecorder>.fromOpaque(observer).takeUnretainedValue()
                    DispatchQueue.main.async { me.cutlingUp = false }
                }
            CFNotificationCenterAddObserver(center, observer, callback, name as CFString, nil, .deliverImmediately)
        }
    }

    /// Cutling's frame, from the window's keyboard layout guide a moment after the keyboard says it has appeared: a switch
    /// from Apple's keyboard to Cutling's in an open field sent the app no keyboard notification on the iPhone 17 and SE
    /// simulators (iOS 27.2), so the notifications alone never gave Cutling's frame.
    private func readCutlingFrame() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self, self.cutlingUp,
                  let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap(\.windows).first(where: \.isKeyWindow),
                  let screen = window.windowScene?.screen,
                  let field = UIResponder.current, (field as? UITextInputTraits)?.autocorrectionType != .no else { return }
            let guide = window.keyboardLayoutGuide.layoutFrame
            let bar = field.inputAccessoryView?.bounds.height ?? 0
            let height = window.bounds.maxY - guide.minY - bar
            frameLog.log("keyboard frame from guide \(height) cutling \(self.cutlingUp)")
            guard height > 120 else { return }
            self.record(CGRect(x: 0, y: screen.bounds.maxY - height, width: screen.bounds.width, height: height), asCutling: true)
        }
    }

    /// The latest frame, decided a moment later: Cutling's appeared and gone notices can arrive after the frame change of
    /// the switch they belong to. Only a field with autocorrection on (so Apple's predictive row shows, the height Cutling
    /// matches) counts.
    private var pending: CGRect?
    private func consider(_ frame: CGRect?) {
        let responder = UIResponder.current
        frameLog.log("keyboard frame \(String(describing: frame), privacy: .public) field \(String(describing: responder.map { type(of: $0) }), privacy: .public) accessory \(responder?.inputAccessoryView?.bounds.height ?? -1) cutling \(self.cutlingUp)")
        guard var frame, let field = responder as? UITextInput & UIResponder,
              (field as? UITextInputTraits)?.autocorrectionType != .no else { return }
        // A bar the field sets over the keyboard (SwiftUI's multi-line field has one, an editor's toolbar another) is in the
        // frame: taken off, so the frame is the keyboard's alone.
        if let bar = field.inputAccessoryView { frame.origin.y += bar.bounds.height; frame.size.height -= bar.bounds.height }
        pending = frame
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            // Apple's only: a notification during a switch can belong to either keyboard, so Cutling's comes from the guide.
            guard let self, self.pending == frame, !self.cutlingUp else { return }
            self.record(frame, asCutling: false)
        }
    }

    /// Saves the frame of the keyboard the app's field shows, docked across the whole width of the screen (not a floating
    /// or split iPad keyboard, not the strip a hardware keyboard leaves): Apple's or Cutling's.
    private func record(_ frame: CGRect?, asCutling: Bool) {
        guard let frame,
              let screen = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.screen }).first else { return }
        let bounds = screen.bounds
        guard abs(frame.width - bounds.width) < 1, abs(frame.maxY - bounds.maxY) < 1, frame.height > 120 else { return }
        let store = asCutling ? SystemKeyboardHeight.cutlingKey : SystemKeyboardHeight.appleKey
        let defaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        var all = defaults?.dictionary(forKey: store) as? [String: Double] ?? [:]
        let key = SystemKeyboardHeight.key(for: bounds.size)
        let height = Double(frame.height)
        guard all[key] != height else { return }
        all[key] = height
        defaults?.set(all, forKey: store)
        frameLog.log("keyboard frame kept \(height) as \(store, privacy: .public) for \(key, privacy: .public)")
    }
}

extension UIResponder {
    /// The first responder, found by sending an action to nil: UIKit delivers it to the first responder.
    private static weak var found: UIResponder?
    static var current: UIResponder? {
        found = nil
        UIApplication.shared.sendAction(#selector(UIResponder.cutlingFindFirstResponder), to: nil, from: nil, for: nil)
        return found
    }
    @objc private func cutlingFindFirstResponder() { UIResponder.found = self }
}
#endif
#endif
