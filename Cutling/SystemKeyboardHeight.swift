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
import Observation
import os

/// What the recorder saw and kept, at debug level (scripts/keyboard-height-probe.sh reads it).
private let frameLog = Logger(subsystem: "com.matsuokengo.Cutling", category: "launch")

enum SystemKeyboardHeight {
    /// App Group defaults key, [screen key: Apple's keyboard frame height in points], its tallest seen in a field with
    /// autocorrection on (the predictive row showing its suggestions), its letters keyboard only (not emoji, which stands
    /// taller).
    nonisolated static let appleKey = "appleLetterKeyboardFrames"
    /// [screen key: what Cutling's frame holds below and above its own view], read by the app as Cutling's frame less the
    /// view height the keyboard stood at: the row iOS draws under a custom keyboard, which differs by device (92 pt on an
    /// iPhone 17, 37 on the iPhone Duo's outer screen, 17 on an SE, iOS 27.2).
    nonisolated static let aroundKey = "customKeyboardFrameAroundView"
    /// Posted by the app when it records a new height, so a keyboard on the screen stands at it at once.
    nonisolated static let changedNotice = "com.matsuokengo.Cutling.keyboardHeightsChanged"
    /// [screen key: the bottom safe-area inset of the app's window there]: above 0 on a phone with a home indicator.
    nonisolated static let insetKey = "screenBottomInsets"
    /// Darwin notices the Cutling keyboard posts as it appears and goes, so the app knows which keyboard each frame is.
    nonisolated static let cutlingShownNotice = "com.matsuokengo.Cutling.keyboardShown"
    nonisolated static let cutlingHiddenNotice = "com.matsuokengo.Cutling.keyboardHidden"
    /// Posted as the keyboard's fill-in screen opens and closes, so the lesson's line can follow it (Fill a Blank).
    nonisolated static let fillInShownNotice = "com.matsuokengo.Cutling.fillInShown"
    nonisolated static let fillInHiddenNotice = "com.matsuokengo.Cutling.fillInHidden"

    /// One key per screen size and orientation: width by height in points, as the screen stands now.
    nonisolated static func key(for size: CGSize) -> String { "\(Int(size.width.rounded()))x\(Int(size.height.rounded()))" }

    /// Before the app has seen Cutling's frame on a screen, what its frame holds around the view by kind of phone, as
    /// filmed against Apple's keyboard: on iOS 26 and later 92 with a home indicator, 17 with a home button; before, 75 and
    /// 0 (Apple's frame there is its panel alone).
    nonisolated static func defaultAround(homeIndicator: Bool) -> CGFloat {
        if #available(iOS 26, *) { return homeIndicator ? 92 : 17 }
        return homeIndicator ? 75 : 0
    }

    /// The height Cutling's view stands at on an iPhone in portrait: its whole frame, the view and what iOS puts around
    /// it, as tall as Apple's keyboard frame, so its panel's top meets Apple's.
    nonisolated static func viewHeight(appleFrame: CGFloat, inset: CGFloat, around: CGFloat?) -> CGFloat {
        appleFrame - (around ?? defaultAround(homeIndicator: inset > 0))
    }

    nonisolated static func recorded(_ store: String, for size: CGSize) -> CGFloat? {
        let all = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")?.dictionary(forKey: store) as? [String: Double]
        return all?[key(for: size)].map { CGFloat($0) }
    }
}

/// What the keyboard did, left as empty files in the App Group's lists folder (a file is written without Full Access, a shared
/// default is not), so a lesson done on the keyboard in any app shows as done in the app.
enum LessonMarks {
    nonisolated static let tapped = "keyboardTapped"
    nonisolated static let filled = "keyboardFilled"

    nonisolated static func write(_ name: String, in lists: URL) {
        let url = lists.appendingPathComponent(name)
        guard !FileManager.default.fileExists(atPath: url.path) else { return }
        FileManager.default.createFile(atPath: url.path, contents: Data())
    }

    nonisolated static func exists(_ name: String, in lists: URL) -> Bool {
        FileManager.default.fileExists(atPath: lists.appendingPathComponent(name).path)
    }
}

#if MAIN_APP
/// Watches the keyboard the app's own fields show and saves Apple's height for this screen and orientation.
@MainActor @Observable final class SystemKeyboardRecorder {
    static let shared = SystemKeyboardRecorder()
    /// Whether Cutling's own keyboard is the one up (its Darwin notices). Switch to Cutling's line follows it.
    private(set) var cutlingUp = false
    /// Whether Cutling's keyboard is showing its own fill-in screen (the Fill a Blank line follows it).
    private(set) var fillInUp = false
    @ObservationIgnored private var started = false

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
        let observer = Unmanaged.passUnretained(self).toOpaque()
        let callback: CFNotificationCallback = { _, observer, name, _, _ in
            guard let observer, let name = name?.rawValue as String? else { return }
            let me = Unmanaged<SystemKeyboardRecorder>.fromOpaque(observer).takeUnretainedValue()
            DispatchQueue.main.async { me.heard(name) }
        }
        for name in [SystemKeyboardHeight.cutlingShownNotice, SystemKeyboardHeight.cutlingHiddenNotice,
                     SystemKeyboardHeight.fillInShownNotice, SystemKeyboardHeight.fillInHiddenNotice] {
            CFNotificationCenterAddObserver(center, observer, callback, name as CFString, nil, .deliverImmediately)
        }
    }

    private func heard(_ name: String) {
        switch name {
        case SystemKeyboardHeight.cutlingShownNotice: cutlingUp = true
        case SystemKeyboardHeight.cutlingHiddenNotice: cutlingUp = false; fillInUp = false
        case SystemKeyboardHeight.fillInShownNotice: fillInUp = true
        case SystemKeyboardHeight.fillInHiddenNotice: fillInUp = false
        default: break
        }
    }

    /// The latest frame, decided a moment later: Cutling's appeared and gone notices can arrive after the frame change of
    /// the switch they belong to. Only a field with autocorrection on (so Apple's predictive row shows, the height Cutling
    /// matches) counts.
    @ObservationIgnored private var pending: CGRect?
    private func consider(_ frame: CGRect?) {
        let responder = UIResponder.current
        frameLog.log("keyboard frame \(String(describing: frame), privacy: .public) field \(String(describing: responder.map { type(of: $0) }), privacy: .public) accessory \(responder?.inputAccessoryView?.bounds.height ?? -1) cutling \(self.cutlingUp)")
        guard var frame, let field = responder as? UITextInput & UIResponder,
              (field as? UITextInputTraits)?.autocorrectionType != .no,
              // Apple's emoji keyboard stands taller than its letters and dictation shows none: neither is the height matched.
              !["emoji", "dictation"].contains(field.textInputMode?.primaryLanguage ?? "") else { return }
        // A bar the field sets over the keyboard (SwiftUI's multi-line field has one, an editor's toolbar another) is in the
        // frame: taken off, so the frame is the keyboard's alone.
        if let bar = field.inputAccessoryView { frame.origin.y += bar.bounds.height; frame.size.height -= bar.bounds.height }
        pending = frame
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            // Which keyboard is up is known only now: a notification during a switch can belong to either.
            guard let self, self.pending == frame else { return }
            if self.cutlingUp { self.recordCutling(frame) } else { self.record(frame) }
        }
    }

    /// Saves Apple's keyboard frame, its tallest on this screen, and the window's bottom inset there.
    private func record(_ frame: CGRect) {
        guard let (window, bounds) = docked(frame) else { return }
        let defaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        let key = SystemKeyboardHeight.key(for: bounds.size)
        var insets = defaults?.dictionary(forKey: SystemKeyboardHeight.insetKey) as? [String: Double] ?? [:]
        if insets[key] != Double(window.safeAreaInsets.bottom) {
            insets[key] = Double(window.safeAreaInsets.bottom)
            defaults?.set(insets, forKey: SystemKeyboardHeight.insetKey)
        }
        var all = defaults?.dictionary(forKey: SystemKeyboardHeight.appleKey) as? [String: Double] ?? [:]
        let height = Double(frame.height)
        // Cutling's own frame, should its appeared notice come late, is never taken for Apple's: kept as Apple's, it would
        // raise Cutling's height, and so its frame, again on the next showing.
        if let apple = all[key], let inset = insets[key],
           let around = (defaults?.dictionary(forKey: SystemKeyboardHeight.aroundKey) as? [String: Double])?[key],
           abs(Double(SystemKeyboardHeight.viewHeight(appleFrame: CGFloat(apple), inset: CGFloat(inset), around: CGFloat(around))) + around - height) < 0.5,
           height != apple { return }
        // The tallest: Apple's frame is 10 pt shorter while its predictive row has no suggestions to show.
        if let kept = all[key], kept >= height { return }
        all[key] = height
        defaults?.set(all, forKey: SystemKeyboardHeight.appleKey)
        frameLog.log("keyboard frame kept \(height) for \(key, privacy: .public), inset \(window.safeAreaInsets.bottom)")
        announce()
    }

    /// Cutling's own frame: less the view height the keyboard stood at (worked out as the keyboard does, from the same
    /// records), what iOS puts around its view on this screen. Only an iPhone in portrait, where the keyboard's height
    /// follows Apple's; a wrong first reading (a keyboard that had not read the records yet) corrects itself on the next.
    private func recordCutling(_ frame: CGRect) {
        guard let (window, bounds) = docked(frame), UIDevice.current.userInterfaceIdiom == .phone, bounds.height > bounds.width,
              window.traitCollection.horizontalSizeClass == .compact else { return }
        let defaults = UserDefaults(suiteName: "group.com.matsuokengo.Cutling")
        let key = SystemKeyboardHeight.key(for: bounds.size)
        guard let apple = (defaults?.dictionary(forKey: SystemKeyboardHeight.appleKey) as? [String: Double])?[key],
              let inset = (defaults?.dictionary(forKey: SystemKeyboardHeight.insetKey) as? [String: Double])?[key] else { return }
        var all = defaults?.dictionary(forKey: SystemKeyboardHeight.aroundKey) as? [String: Double] ?? [:]
        let view = SystemKeyboardHeight.viewHeight(appleFrame: apple, inset: inset, around: all[key].map { CGFloat($0) })
        let around = Double(frame.height - view)
        guard around >= 0, around < 150, all[key] != around else { return }
        all[key] = around
        defaults?.set(all, forKey: SystemKeyboardHeight.aroundKey)
        frameLog.log("cutling frame \(frame.height) around its view \(around) for \(key, privacy: .public)")
        announce()
    }

    /// The key window and its screen's bounds when `frame` is a keyboard docked across the whole width of the screen's
    /// bottom (not a floating or split iPad keyboard, not the strip a hardware keyboard leaves).
    private func docked(_ frame: CGRect) -> (UIWindow, CGRect)? {
        guard let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap(\.windows).first(where: \.isKeyWindow),
              let bounds = window.windowScene?.screen.bounds,
              abs(frame.width - bounds.width) < 1, abs(frame.maxY - bounds.maxY) < 1, frame.height > 120 else { return nil }
        return (window, bounds)
    }

    private func announce() {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(SystemKeyboardHeight.changedNotice as CFString), nil, nil, true)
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
