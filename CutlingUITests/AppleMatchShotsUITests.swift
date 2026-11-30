//
//  AppleMatchShotsUITests.swift
//  CutlingUITests
//
//  The shots docs/research/apple-match/measurements.md is read from: the setup guide's first page, What's New, and the
//  Try It field with Apple's keyboard and then Cutling's up. Shots go to $FORMAT_TEST_SHOTS.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class AppleMatchShotsUITests: SetupMockTestCase {
    @MainActor private func walk(dark: Bool) throws {
        let mode = dark ? "dark" : "light"
        var app = XCUIApplication()
        app.launchArguments += ["-hasCompletedSetup", "NO", "-hasSeenInteractiveTutorial", "NO", "-SNAPSHOT_DARK", dark ? "YES" : "NO"]
        app.launch()
        sleep(3)
        shot("setup-welcome-\(mode)")
        app.terminate()

        app = XCUIApplication()
        app.launchArguments += ["-WHATSNEW_MOCK", "new", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES",
                                "-SNAPSHOT_DARK", dark ? "YES" : "NO"]
        app.launch()
        sleep(4)
        shot("whatsnew-\(mode)")
        app.terminate()

        app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-SNAPSHOT_DARK", dark ? "YES" : "NO", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        _ = openKeyboardTestField(in: app)
        sleep(2)
        shot("apple-keyboard-\(mode)")
        switchToCutlingKeyboard(in: app)
        XCTAssertTrue(cutlingKeyboardIsUp(in: app), "Cutling keyboard did not come up")
        sleep(3)
        shot("cutling-keyboard-\(mode)")
    }

    @MainActor func testLight() throws { try walk(dark: false) }
    @MainActor func testDark() throws { try walk(dark: true) }
}
