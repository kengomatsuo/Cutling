//
//  KeyboardTopRowShotsUITests.swift
//  CutlingUITests
//
//  The keyboard's top row, shot in the Try It field with the journey seed: Cutling's grid at rest, a fill-in with its
//  bar in the top row, and the grid after the fill-in is cancelled, which must stand where it stood at rest, with no
//  empty row above it; and Apple's keyboard in the same field, to measure both panels. Shots go to $FORMAT_TEST_SHOTS.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class KeyboardTopRowShotsUITests: SetupMockTestCase {
    /// The first key's top on screen, by the cutling's name.
    @MainActor private func top(of name: String, in app: XCUIApplication) -> CGFloat? {
        cutlingKeyFrame(name, in: app)?.minY
    }

    /// The app with the journey seed, on the setup guide's Try It page with its field focused.
    @MainActor private func launchInTryIt(dark: Bool) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-PROGRAMMABLE", "-SMARTFILL", "-KEYBOARD_JOURNEY",
                                "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES", "-OPEN_TRY_IT",
                                "-SNAPSHOT_DARK", dark ? "YES" : "NO"]
        // CLIPBOARD_TEXT (TEST_RUNNER_CLIPBOARD_TEXT from the shell) puts text on the clipboard, so the fill-in shows Look in Copied Text.
        if let copied = ProcessInfo.processInfo.environment["CLIPBOARD_TEXT"] { app.launchArguments += ["-CLIPBOARD_TEXT", copied] }
        app.launch()
        _ = openKeyboardTestField(in: app)
        sleep(2)
        return app
    }

    @MainActor private func walk(dark: Bool) throws {
        let mode = dark ? "dark" : "light"
        var app = launchInTryIt(dark: dark)
        // The first keyboard of a run on an iPad can stand on screen with nothing in the tree; the next launch's is read.
        if cutlingKeys(in: app) == nil, !app.keyboards.firstMatch.exists {
            app.terminate()
            app = launchInTryIt(dark: dark)
        }
        // The field opens on the keyboard used last. On Apple's, it is shot first and the globe's list leads to Cutling.
        let openedOnCutling = cutlingKeys(in: app) != nil
        if !openedOnCutling {
            shot("apple-\(mode)")
            switchToCutlingKeyboard(in: app)
        }
        XCTAssertTrue(cutlingKeyboardIsUp(in: app), "Cutling keyboard did not come up")
        sleep(3)
        shot("rest-\(mode)")
        let first = "Order shipped"
        let restTop = try XCTUnwrap(top(of: first, in: app), "No \(first) key at rest")

        // A cutling with blanks: its bar takes the top row and the blank's keys the grid's place.
        let key = try XCTUnwrap(cutlingKeyFrame(first, in: app))
        screenPoint(key.midX, key.midY, in: app).tap()
        var cancel: CGRect?
        for _ in 0..<10 where cancel == nil {
            cancel = keyboardElement("Cancel", in: app)
            if cancel == nil { usleep(500_000) }
        }
        sleep(1)
        shot("fill-\(mode)")
        let cancelFrame = try XCTUnwrap(cancel, "The fill-in bar did not show")
        screenPoint(cancelFrame.midX, cancelFrame.midY, in: app).tap()
        sleep(3)
        shot("after-fill-\(mode)")
        let afterTop = try XCTUnwrap(top(of: first, in: app), "No \(first) key after the fill-in")
        XCTAssertEqual(afterTop, restTop, accuracy: 0.5, "The grid did not go back to its place at rest once the top row had nothing to say")

        if openedOnCutling {
            // A tap on the globe goes back to the keyboard used before, Apple's.
            keyboardGlobe(in: app).tap()
            _ = app.keyboards.keys.firstMatch.waitForExistence(timeout: 10)
            sleep(2)
            shot("apple-\(mode)")
        }
    }

    @MainActor func testLight() throws { try walk(dark: false) }
    @MainActor func testDark() throws { try walk(dark: true) }
}
