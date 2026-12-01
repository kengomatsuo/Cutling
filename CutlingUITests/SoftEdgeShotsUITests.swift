//
//  SoftEdgeShotsUITests.swift
//  CutlingUITests
//
//  Shots of the keyboard grid's soft edges in the Try It field with the journey seed: at rest, mid-scroll (the
//  Suggestions title scrolled out of the top), and scrolled a few seconds for a memory and frame readout.
//  Shots go to $FORMAT_TEST_SHOTS as <name>.png.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class SoftEdgeShotsUITests: SetupMockTestCase {
    @MainActor private func walk(dark: Bool) throws {
        let mode = dark ? "dark" : "light"
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-PROGRAMMABLE", "-SMARTFILL", "-KEYBOARD_JOURNEY",
                                "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES", "-OPEN_TRY_IT",
                                "-SNAPSHOT_DARK", dark ? "YES" : "NO"]
        app.launch()
        _ = openKeyboardTestField(in: app)
        sleep(2)
        if cutlingKeys(in: app) == nil, !app.keyboards.firstMatch.exists {
            app.terminate()
            app.launch()
            _ = openKeyboardTestField(in: app)
            sleep(2)
        }
        if cutlingKeys(in: app) == nil { switchToCutlingKeyboard(in: app) }
        XCTAssertTrue(cutlingKeyboardIsUp(in: app), "Cutling keyboard did not come up")
        sleep(3)
        shot("rest-\(mode)")
        let keys = try XCTUnwrap(cutlingKeys(in: app))
        let first = try XCTUnwrap(keys.first?.frame)
        let x = first.midX
        // The lowest card, not the bottom row of keys: a drag that starts on the Add key opens its menu.
        let bottom = keys.filter { $0.frame.minX >= first.minX - 1 && $0.frame.height >= first.height - 1 }.map { $0.frame.maxY }.max() ?? first.maxY
        // A slow drag leaves the grid part-way, as the mock's mid-scroll.
        let from = screenPoint(x, bottom - 20, in: app)
        from.press(forDuration: 0.05, thenDragTo: screenPoint(x, bottom - 20 - 60, in: app), withVelocity: 150, thenHoldForDuration: 0.5)
        sleep(1)
        shot("mid-\(mode)")
        // Scrolling for the readout: the marker file tells the shell to sample the keyboard's memory.
        for _ in 0..<6 {
            screenPoint(x, bottom - 20, in: app).press(forDuration: 0.05, thenDragTo: screenPoint(x, first.minY + 10, in: app), withVelocity: 800, thenHoldForDuration: 0)
            screenPoint(x, first.minY + 10, in: app).press(forDuration: 0.05, thenDragTo: screenPoint(x, bottom - 20, in: app), withVelocity: 800, thenHoldForDuration: 0)
        }
        sleep(1)
        shot("after-\(mode)")
    }

    @MainActor func testLight() throws { try walk(dark: false) }
    @MainActor func testDark() throws { try walk(dark: true) }
}
