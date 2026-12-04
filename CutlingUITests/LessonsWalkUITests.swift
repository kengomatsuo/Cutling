//
//  LessonsWalkUITests.swift
//  CutlingUITests
//
//  One walk of How to Use Cutling's four lessons (REL-69): the library's card at 1 of 4 done, each lesson taught and done by
//  hand on the real keyboard and the real library, a lesson already done elsewhere shown as done, and each state kept after
//  leaving and returning. Shots of every screen go to $FORMAT_TEST_SHOTS, named by the mock's screen ids.
//  The Cutling keyboard must be in iOS's list (TryItFrameUITests.testAddKeyboard, once per simulator).
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class LessonsWalkUITests: SetupMockTestCase {

    private func args(extra: [String] = []) -> [String] {
        ["-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES", "-lessonsOffered", "YES", "-setupTypedOnce", "YES",
         "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-EMPTY_STORE", "-LESSONS_TRYME", "-UITEST"] + extra
    }

    @MainActor private func any(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    @MainActor private func save(_ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
    }

    @MainActor private func row(_ key: String, in app: XCUIApplication) -> XCUIElement { any(app, "lessonRow.lessonDone.\(key)") }

    @MainActor private func openField(in app: XCUIApplication) -> XCUIElement {
        let field = any(app, "keyboardTestField")
        XCTAssertTrue(field.waitForExistence(timeout: 10), "No practice field")
        for _ in 0..<3 {
            field.tap()
            if app.keyboards.firstMatch.waitForExistence(timeout: 5) || cutlingKeys(in: app) != nil { break }
        }
        return field
    }

    @MainActor private func tapKey(_ name: String, in app: XCUIApplication) {
        var frame: CGRect?
        for _ in 0..<10 where frame == nil {
            frame = cutlingKeyFrame(name, in: app)
            if frame == nil { usleep(500_000) }
        }
        guard let frame else { return XCTFail("No '\(name)' key on Cutling's keyboard") }
        // A first tap can only close iOS's AutoFill menu, which a tap on the focused field opens: tapped again if nothing came.
        let field = any(app, "keyboardTestField")
        let before = field.value as? String ?? ""
        for _ in 0..<2 {
            screenPoint(frame.midX, frame.midY, in: app).tap()
            sleep(1)
            if (field.value as? String ?? "") != before { break }
        }
    }

    @MainActor private func cont(_ app: XCUIApplication) {
        let button = any(app, "continueButton").exists ? any(app, "continueButton") : any(app, "sheetPrimaryButton")
        XCTAssertTrue(button.waitForExistence(timeout: 8), "No Continue")
        button.tap()
        sleep(1)
    }

    @MainActor func testFourLessons() throws {
        let app = XCUIApplication()
        app.launchArguments += args(extra: ["-OPEN_LESSONS"])
        app.launch()

        // L0: setup's try is lesson 1, already done.
        XCTAssertTrue(row("use", in: app).waitForExistence(timeout: 20), "How to Use Cutling did not open")
        sleep(2)
        save("L0-how-to-use-cutling")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '1' AND label CONTAINS '4'")).firstMatch.exists, "The count is not 1 of 4")

        // Lesson 1 again: another keyboard is up, then Cutling's, then a cutling is typed.
        row("use", in: app).tap()
        let field = openField(in: app)
        sleep(1)
        save("U1-use-another-keyboard")
        switchToCutlingKeyboard(in: app)
        sleep(1)
        save("U2-use-cutling-up")
        tapKey("Try Me", in: app)
        XCTAssertTrue(any(app, "continueButton").waitForExistence(timeout: 8), "Continue did not arrive after Try Me was typed")
        save("U3-use-typed")
        XCTAssertTrue((field.value as? String ?? "").contains("Cutling typed this for me."), "The field does not hold Try Me")
        cont(app)

        // Lesson 2: On My Way is added, tapped, its blank asked for on the keyboard, answered, inserted.
        row("fill", in: app).tap()
        _ = openField(in: app)
        sleep(1)
        save("F1-fill-cutling-up")
        tapKey("On My Way", in: app)
        sleep(2)
        save("F2-fill-keyboard-asks")
        tapKeyboardElement("in 10 minutes", in: app)
        tapKeyboardElement("Insert", in: app)
        XCTAssertTrue(any(app, "continueButton").waitForExistence(timeout: 8), "Continue did not arrive after the blank was filled")
        save("F3-fill-typed")
        cont(app)

        // Lesson 3: Email, the real editor with the name filled in, a save, then the saved cutling typed.
        row("make", in: app).tap()
        sleep(1)
        save("M1-make-three-starts")
        app.buttons["Email"].firstMatch.tap()
        sleep(2)
        save("M2-make-editor")
        any(app, "textPageRow").tap()
        sleep(1)
        app.typeText("maya@example.com")
        save("M2b-make-text")
        any(app, "textPageDone").tap()
        sleep(1)
        app.buttons["Save"].firstMatch.tap()
        sleep(2)
        _ = openField(in: app)
        save("M3-make-saved")
        switchToCutlingKeyboard(in: app)
        tapKey("Email", in: app)
        XCTAssertTrue(any(app, "continueButton").waitForExistence(timeout: 8), "Continue did not arrive after the new cutling was typed")
        save("M4-make-typed")
        cont(app)

        // Lesson 4: the strip in the real library.
        row("edit", in: app).tap()
        sleep(1)
        save("E1-edit-delete-recover")
        any(app, "sheetPrimaryButton").tap()
        sleep(3)
        save("S1-strip-edit")
        app.staticTexts["Try Me"].firstMatch.tap()
        sleep(2)
        save("S2-strip-editor")
        app.typeText(" Edited.")
        app.navigationBars.buttons.firstMatch.tap()
        sleep(3)
        save("S3-strip-delete")
        app.staticTexts["Try Me"].firstMatch.press(forDuration: 1.2)
        sleep(1)
        app.buttons["Delete"].firstMatch.tap()
        sleep(3)
        save("S4-strip-recover")
        app.buttons["More options"].firstMatch.tap()
        app.buttons["Recently Deleted"].firstMatch.tap()
        sleep(2)
        save("S5-strip-recently-deleted")
        app.staticTexts["Try Me"].firstMatch.press(forDuration: 1.2)
        app.buttons["Recover"].firstMatch.tap()
        sleep(2)
        save("S6-strip-done")
        sleep(4)

        // Leaving and returning keeps each lesson's state: all four are done, so the card is gone.
        app.terminate()
        let again = XCUIApplication()
        again.launchArguments += args(extra: [])
        again.launch()
        sleep(4)
        XCTAssertFalse(any(again, "lessonsCard").exists, "The card stays after all four lessons are done")
        save("C-card-gone")
    }
}
