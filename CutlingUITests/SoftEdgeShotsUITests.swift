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
        // From the second row's middle up past the first row's top: a drag that starts inside the grid and travels more than a row,
        // held at its end so the grid stays part-way, as the mock's mid-scroll. The first try started in the bottom fade and moved
        // 60 pt, which the grid took as a tap.
        let rows = Set(keys.filter { $0.frame.height >= first.height - 1 }.map { $0.frame.midY.rounded() }).sorted()
        let start = rows.count > 1 ? rows[1] : first.midY
        let before = cutlingKeys(in: app)?.first?.frame.minY
        screenPoint(x, start, in: app).press(forDuration: 0.01, thenDragTo: screenPoint(x, first.minY - 30, in: app), withVelocity: 300, thenHoldForDuration: 0.4)
        sleep(1)
        let after = cutlingKeys(in: app)?.first?.frame.minY
        print("SOFTEDGE first card top before \(before ?? -1) after \(after ?? -1)")
        XCTAssertNotEqual(before, after, "The drag did not scroll the grid")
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
