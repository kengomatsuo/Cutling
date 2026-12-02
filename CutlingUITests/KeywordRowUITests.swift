//
//  KeywordRowUITests.swift
//  CutlingUITests
//
//  The editor's Keywords row is one field, as Mail's To line: a tap anywhere in the row past the pills, or in the space
//  above and below them, puts the cursor in "Add Keyword", not only a tap on the placeholder's words.
//  Shots go to $FORMAT_TEST_SHOTS.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class KeywordRowUITests: XCTestCase {
    private var count = 0

    override func setUpWithError() throws { continueAfterFailure = false }

    private func shot(_ name: String) {
        count += 1
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent(String(format: "%02d_%@.png", count, name)))
        }
    }

    private func focused(_ field: XCUIElement) -> Bool { (field.value(forKey: "hasKeyboardFocus") as? Bool) ?? false }

    @MainActor func testWholeRowTakesTheCursor() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-FILLIN_TEST", "-hasSeenInteractiveTutorial", "YES",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 60), "No cards")
        sleep(2)
        let tipClose = app.buttons.matching(NSPredicate(format: "label IN {'Close', 'Dismiss'} OR identifier == 'xmark'")).firstMatch
        if tipClose.waitForExistence(timeout: 3) { tipClose.tap(); sleep(1) }

        // A tap on a card opens its editor (2.0); the card's whole element, not its icon or name, which carry its identifier too.
        let whole = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'cutlingCard'")).allElementsBoundByIndex
            .first { $0.frame.height > 100 && $0.isHittable }
        (whole ?? card).tap()
        XCTAssertTrue(app.descendants(matching: .any)["textPageRow"].waitForExistence(timeout: 10), "No editor")
        let closeTip = app.buttons["Close"].firstMatch
        if closeTip.waitForExistence(timeout: 2) { closeTip.tap() }
        sleep(1)
        let field = app.textFields["addKeywordField"]
        for _ in 0..<8 where !(field.exists && field.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(field.isHittable, "No Add Keyword field")
        sleep(1)
        shot("row")

        // The field runs to the row's end, as Mail's To line does: wider than its placeholder's 120 pt.
        let window = app.windows.firstMatch.frame
        XCTAssertGreaterThanOrEqual(field.frame.maxX, window.width - 41, "The field stops at \(field.frame.maxX) of \(window.width)")
        print("KEYWORD field frame \(field.frame) window \(window)")

        // A tap at the row's far right, past the placeholder's words, puts the cursor in the field.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5))
            .withOffset(CGVector(dx: window.width - 30 - field.frame.minX, dy: 0)).tap()
        sleep(1)
        shot("tap-row-end")
        XCTAssertTrue(focused(field), "A tap at the row's end left the field without the cursor")
        field.typeText("hello\n")
        sleep(1)
        XCTAssertTrue(app.staticTexts["hello"].exists || app.buttons["hello"].exists, "Typed keyword did not become a pill")
        shot("pill-added")

        // Close the keyboard, then tap the row's top edge, in its own 9 pt above the pills.
        // A short drag down the list closes the keyboard (the editor's list dismisses it on scroll) and keeps the row in view.
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -60)))
        sleep(2)
        XCTAssertTrue(field.exists, "The keyword row left the screen")
        XCTAssertFalse(focused(field), "The field kept the cursor after the keyboard closed")
        let pill = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'hello'")).firstMatch
        // The pill's top less 4 pt: inside the row's own 9 pt above the pills, outside every pill and the text field's line.
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: window.width - 60, dy: pill.frame.minY - 4)).tap()
        sleep(1)
        shot("tap-row-top")
        XCTAssertTrue(focused(field), "A tap in the row's top edge left the field without the cursor")
    }
}
