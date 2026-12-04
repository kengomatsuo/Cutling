//
//  SystemKeyboardHeight.swift
//  Cutling
//
//  Which keyboard is up in the app's own fields: the Cutling keyboard posts Darwin notices as it appears and goes and as
//  its fill-in screen opens and closes, so the setup guide's and the lessons' lines follow the keyboard on screen. The
//  keyboard stands at one fixed height on an iPhone in portrait; nothing here measures Apple's.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

#if os(iOS)
import UIKit
import Observation

enum SystemKeyboardHeight {
    /// Darwin notices the Cutling keyboard posts as it appears and goes.
    nonisolated static let cutlingShownNotice = "com.matsuokengo.Cutling.keyboardShown"
    nonisolated static let cutlingHiddenNotice = "com.matsuokengo.Cutling.keyboardHidden"
    /// Posted as the keyboard's fill-in screen opens and closes, so the lesson's line can follow it (Fill a Blank).
    nonisolated static let fillInShownNotice = "com.matsuokengo.Cutling.fillInShown"
    nonisolated static let fillInHiddenNotice = "com.matsuokengo.Cutling.fillInHidden"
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
/// Follows which keyboard the app's own fields show, from the Cutling keyboard's notices.
@MainActor @Observable final class SystemKeyboardRecorder {
    static let shared = SystemKeyboardRecorder()
    /// Whether Cutling's own keyboard is the one up. Switch to Cutling's line follows it.
    private(set) var cutlingUp = false
    /// Whether Cutling's keyboard is showing its own fill-in screen (the Fill a Blank line follows it).
    private(set) var fillInUp = false
    @ObservationIgnored private var started = false

    func start() {
        guard !started else { return }
        started = true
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
}
#endif
#endif
