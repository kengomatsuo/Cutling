//
//  SystemAlerts.swift
//  CutlingUITests
//
//  The iOS 17.2 simulator raises "Sign in with Apple ID" over the app after launch (round 1, ASG276: it sat over the
//  grid in every 17.2 shot, so holds, drags, taps and queries met the alert instead of a card). It belongs to the
//  simulator, not to Cutling: cancelling it is the first thing a grid test does.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

enum SystemAlerts {
    /// Cancels Springboard's alerts (up to three, one after another) and returns once none shows for two seconds.
    @MainActor static func dismiss() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<3 {
            let cancel = springboard.alerts.buttons["Cancel"].firstMatch
            guard cancel.waitForExistence(timeout: 2) else { return }
            cancel.tap()
        }
    }
}
