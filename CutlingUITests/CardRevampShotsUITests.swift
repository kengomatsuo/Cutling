//
//  CardRevampShotsUITests.swift
//  CutlingUITests
//
//  Shots of the card's Shortcuts-style menu, Choose Icon opened from it and from the editor, Edit's zoom out of the
//  card (the run's recording holds its frames), and the editor's keyword list. Shots go to $FORMAT_TEST_SHOTS.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class CardRevampShotsUITests: XCTestCase {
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

    /// A wall-clock line in the log, to find a moment in the run's recording.
    private func mark(_ what: String) { print(String(format: "MARK %.6f %@", Date().timeIntervalSince1970, what)) }

    @MainActor func testCardMenuIconAndEditor() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en", "-hasSeenInteractiveTutorial", "YES",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 60), "No cards")
        sleep(2)

        // A tip can pop up over the grid a moment after launch, and a press then only closes it: close it first.
        let tipClose = app.buttons.matching(NSPredicate(format: "label IN {'Close', 'Dismiss'} OR identifier == 'xmark'")).firstMatch
        if tipClose.waitForExistence(timeout: 3) { tipClose.tap(); sleep(1) }

        // The menu, as Shortcuts lays out a shortcut's.
        card.press(forDuration: 1.2)
        let rename = app.buttons["Rename"].firstMatch
        if !rename.waitForExistence(timeout: 10) { shot("menu-missing") }
        XCTAssertTrue(rename.exists, "No Rename in the card's menu")
        sleep(1)
        shot("menu")

        // Choose Icon from the menu: colour and symbol change the preview, the sheet stays open.
        app.buttons["Choose Icon"].tap()
        XCTAssertTrue(app.otherElements["iconPreview"].waitForExistence(timeout: 5) || app.images["iconPreview"].waitForExistence(timeout: 2), "No Choose Icon sheet")
        sleep(1)
        shot("choose-icon")
        let search = app.descendants(matching: .any)["iconSearch"].firstMatch
        if search.waitForExistence(timeout: 3) {
            search.tap()
            search.typeText("star\n")  // Search closes the keyboard, so the sheet stops moving before the tap
            sleep(1)
            shot("choose-icon-search")
            let star = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'star'")).firstMatch
            XCTAssertTrue(star.waitForExistence(timeout: 3), "No star in the search results")
            star.tap()
        }
        sleep(1)
        shot("choose-icon-picked")
        app.buttons["iconPickerClose"].tap()
        sleep(2)
        shot("grid-after-icon")

        // Edit zooms out of the card; the recording holds the frames.
        card.press(forDuration: 1.2)
        mark("menu for edit")
        XCTAssertTrue(app.buttons["editButton"].waitForExistence(timeout: 10))
        mark("edit tap")
        app.buttons["editButton"].tap()
        XCTAssertTrue(app.otherElements["detailView"].waitForExistence(timeout: 5) || app.collectionViews["detailView"].waitForExistence(timeout: 2), "No editor")
        sleep(2)
        shot("editor")
        // Back zooms the editor into the card; then it opens again for the rest.
        let back = app.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label == 'Back' OR label == 'Cutlings'")).firstMatch
        mark("close tap")
        if back.waitForExistence(timeout: 3) { back.tap() } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)))
        }
        sleep(2)
        shot("grid-after-close")
        card.press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["editButton"].waitForExistence(timeout: 10))
        app.buttons["editButton"].tap()
        sleep(2)
        let iconRow = app.buttons["chooseIconRow"]
        if iconRow.waitForExistence(timeout: 3) {
            iconRow.tap()
            sleep(2)
            shot("editor-choose-icon")
            // A new symbol, so the closing zoom must land on the card with the new icon.
            let search = app.descendants(matching: .any)["iconSearch"].firstMatch
            if search.waitForExistence(timeout: 3) {
                search.tap()
                search.typeText("heart\n")  // Search closes the keyboard, so the sheet stops moving before the tap
                sleep(1)
                let heart = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'heart'")).firstMatch
                XCTAssertTrue(heart.waitForExistence(timeout: 3), "No heart in the search results")
                heart.tap()
                sleep(1)
            }
            app.buttons["iconPickerClose"].tap()
            sleep(1)
        }
        let keyword = app.textFields["addKeywordField"]
        for _ in 0..<6 where !keyword.isHittable { app.swipeUp() }
        if keyword.exists {
            keyword.tap()
            keyword.typeText("hello\n")
            sleep(1)
            shot("editor-keywords")
        }
        // Back: the zoom lands on the card as it now is, its new icon (the recording holds the frames).
        mark("close after icon change")
        let backAgain = app.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label == 'Back' OR label == 'Cutlings'")).firstMatch
        if backAgain.waitForExistence(timeout: 3) { backAgain.tap() }
        sleep(2)
        shot("grid-after-icon-change")
    }
}
