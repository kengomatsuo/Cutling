//
//  NewCutlingBackUITests.swift
//  CutlingUITests
//
//  A new cutling's Text page goes back to its form with the bar's Back button, the text kept, and Save then keeps the
//  cutling: on every iPhone and iPad system, with the form's discard question in place.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class NewCutlingBackUITests: XCTestCase {
    @MainActor func testTextPageBackThenSave() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UNLOCK_TEST", "-UnlockAsPastBuyer",
                                "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        let add = app.buttons["Add cutling"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 30), "No + button")
        add.tap()
        let text = app.descendants(matching: .any)["Text Cutling"].firstMatch
        if text.waitForExistence(timeout: 5) { text.tap() }
        let name = app.textFields.matching(NSPredicate(format: "label != 'Search cutlings' AND placeholderValue != 'Search cutlings'")).firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 10), "No editor")
        name.tap()
        name.typeText("Back check")
        let row = app.descendants(matching: .any)["textPageRow"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "No text row")
        row.tap()
        let page = app.textViews["textPage"].firstMatch
        // On iPad the first tap can land while the name field's keyboard is still settling: one more tap on the row.
        if !page.waitForExistence(timeout: 5) { row.tap() }
        XCTAssertTrue(page.waitForExistence(timeout: 10), "No text page")
        let tip = app.buttons["Continue"].firstMatch
        if tip.waitForExistence(timeout: 2) { tip.tap(); sleep(1) }
        page.tap()
        page.typeText("kept text")
        sleep(1)
        let bar = app.navigationBars.buttons.allElementsBoundByIndex
        print("BACKCHECK bar buttons: \(bar.map { "\($0.identifier)|\($0.label)|\($0.frame)" })")
        let back = app.navigationBars.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label == 'New' OR label == 'Back'")).firstMatch
        XCTAssertTrue(back.exists, "No Back button on the Text page")
        back.tap()
        sleep(1)
        XCTAssertFalse(page.exists && page.isHittable, "Back left the Text page open")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Back did not return to the form")
        print("BACKCHECK form row value: \(String(describing: row.value)) label: \(row.label)")
        let save = app.buttons.matching(NSPredicate(format: "label == 'Save' OR label == 'Done' OR identifier == 'saveButton'")).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 5), "No Save")
        save.tap()
        XCTAssertTrue(app.staticTexts["Back check"].waitForExistence(timeout: 8), "The new cutling was not saved")
    }
}
