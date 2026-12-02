//
//  SmartFillInUITests.swift
//  CutlingUITests
//
//  The smart fill-ins on the iPhone and iPad (docs/plans/smart-fill-ins, SF7 to SF9): the keyboard's dates and Look in
//  Copied Text, the app's fill-in sheet chips, the Fill-In Suggestions page, and Fill a Cutling from shared text and a
//  screenshot. Seed: `-FILLIN_TEST -SMARTFILL`. Shots go to $FORMAT_TEST_SHOTS as smart_<tag><name>.png, the tag being
//  $FILLIN_SHOT_TAG (light, dark, ...). Every state the test passes is a shot; assertions name what the card promises.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class SmartFillInUITests: XCTestCase {
    private let env = ProcessInfo.processInfo.environment
    private static let message = "Hi, this is Sari Wulandari. Where is my order A-20481? I need it by 4 December 2026."

    override func setUpWithError() throws { continueAfterFailure = false }

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = env["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("smart_\(env["FILLIN_SHOT_TAG"] ?? "")\(name).png"))
        }
    }

    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-SMARTFILL", "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES",
                                "-hasSeenInteractiveTutorial", "YES"] + extra
        app.launch()
        return app
    }

    private func card(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'cutlingCard' AND label CONTAINS %@", name)).firstMatch
    }

    /// Taps an iOS paste prompt if one covers the screen (the keyboard's read of the copied text raises it).
    private func allowPaste() {
        let inApp = XCUIApplication().alerts.buttons["Allow Paste"].firstMatch
        if inApp.waitForExistence(timeout: 2) { inApp.tap(); return }
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for label in ["Allow Paste", "Allow"] {
            let button = springboard.buttons[label].firstMatch
            if button.waitForExistence(timeout: 2) { button.tap(); return }
        }
    }

    /// SF9: the app's fill-in sheet lists the clock's dates first on a Date blank.
    @MainActor
    func testAppSheetChips() throws {
        let app = launch()
        let order = card("Order shipped", in: app)
        XCTAssertTrue(order.waitForExistence(timeout: 30), "No Order shipped card")
        // The card's own corner button copies it (its menu has no Copy).
        order.tapCardCopyButton()
        let fields = app.textFields.matching(identifier: "fillInField")
        XCTAssertTrue(fields.firstMatch.waitForExistence(timeout: 10), "No fill-in sheet")
        shot("app-1-sheet")
        let date = fields.element(boundBy: 2)
        XCTAssertTrue(date.exists, "No third blank")
        date.tap()
        sleep(1)
        shot("app-2-date")
        // The chips are the clock's dates written out, each with the calendar mark; the first is today's.
        let today = app.buttons.matching(NSPredicate(format: "label CONTAINS '2026'")).firstMatch
        XCTAssertTrue(today.exists, "No date chip on the Date blank")
        today.tap()
        sleep(1)
        shot("app-3-filled")
    }

    /// SF9: the Settings page holds the four switches; Look in Copied Text Automatically starts off (it reads the clipboard
    /// unasked) and Offer Shared Values starts on, as 2.0's features do.
    @MainActor
    func testSettingsPage() throws {
        let app = launch()
        XCTAssertTrue(card("Order shipped", in: app).waitForExistence(timeout: 30))
        app.buttons["keyboardToolbarButton"].firstMatch.tap()
        let link = app.buttons["fillInSuggestionsLink"].firstMatch
        // The page is a lazy list in a short sheet on an iPad: scroll in small steps until the row is below the title bar,
        // since a swipe that overshoots leaves it under the bar, where a tap lands on the bar.
        for _ in 0..<8 where !(link.exists && link.isHittable) {
            if link.exists { app.swipeDown(velocity: .slow) } else { app.swipeUp(velocity: .slow) }
        }
        XCTAssertTrue(link.isHittable, "No Fill-In Suggestions row")
        shot("set-1-keyboard-page")
        link.tap()
        XCTAssertTrue(app.switches["Suggest Dates"].firstMatch.waitForExistence(timeout: 5), "No Suggest Dates switch")
        XCTAssertEqual(app.switches["Suggest Dates"].firstMatch.value as? String, "1")
        XCTAssertEqual(app.switches["Look in Copied Text Automatically"].firstMatch.value as? String, "0")
        XCTAssertEqual(app.switches["Offer Shared Values in the Keyboard"].firstMatch.value as? String, "1")
        shot("set-2-page")
    }

    /// SF8: share a cutling's text to Fill a Cutling; with a name, order and date in it, the sheet shows chips and the fill.
    @MainActor
    func testFillACutlingFromText() throws {
        let app = launch()
        XCTAssertTrue(card("Message", in: app).waitForExistence(timeout: 90))
        openFillACutling(from: "Message", in: app, shotName: "share-text")
    }

    /// SF8: share a screenshot of the chat.
    @MainActor
    func testFillACutlingFromScreenshot() throws {
        let app = launch()
        XCTAssertTrue(card("Message", in: app).waitForExistence(timeout: 90))
        // The grid builds only the cards on screen: on a smaller iPhone the Chat card is below them.
        for _ in 0..<4 where !card("Chat", in: app).exists { app.swipeUp(); sleep(1) }
        XCTAssertTrue(card("Chat", in: app).waitForExistence(timeout: 10))
        openFillACutling(from: "Chat", in: app, shotName: "share-screenshot")
    }

    @MainActor
    private func openFillACutling(from name: String, in app: XCUIApplication, shotName: String) {
        // A first launch's More options tip takes the first touch for its own dismissal (a popover on iOS 17).
        let tipClose = app.buttons.matching(NSPredicate(format: "label == 'Close' OR identifier == 'Close'")).firstMatch
        if tipClose.waitForExistence(timeout: 3) { tipClose.tap(); sleep(1) }
        // The card's own element (card-sized), not its name label, which may sit under the floating search field.
        let whole = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'cutlingCard' AND label CONTAINS %@", name))
            .allElementsBoundByIndex.first { $0.frame.height > 100 && $0.isHittable }
        (whole ?? card(name, in: app)).press(forDuration: 1.2)
        let share = app.buttons["Share"].firstMatch
        XCTAssertTrue(share.waitForExistence(timeout: 5), "No Share in the card's menu")
        share.tap()
        // The sheet loads its previews first: an image's takes several seconds, so the action row is waited for.
        let action = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Fill a Cutling'")).firstMatch
        _ = action.waitForExistence(timeout: 25)
        // For a picture the actions sit under View More.
        if !action.exists {
            // The share sheet is another process's view: its "View More" is not always a Button in the app's tree.
            let more = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'View More'")).firstMatch
            if more.exists { more.tap(); sleep(2) }
            // The list of actions is long for a picture: scroll it until Fill a Cutling shows (the sheet's own list first, then the page).
            for _ in 0..<6 where !action.exists {
                let list = app.collectionViews.element(boundBy: app.collectionViews.count > 1 ? app.collectionViews.count - 1 : 0)
                if list.exists { list.swipeUp() } else { app.swipeUp() }
                sleep(1)
            }
        }
        shot("\(shotName)-0-sheet")
        XCTAssertTrue(action.exists, "No Fill a Cutling in the share sheet")
        action.tap()
        sleep(10)
        shot("\(shotName)-1-fill")
        if shotName == "share-screenshot" {
            // A screenshot's values are only listed: the cutling shows as a row with a chevron, and its form offers them as chips.
            let row = app.buttons["fillRow-Order shipped"].firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 30), "A screenshot's values gave no row")
            row.tap()
            sleep(3)
            shot("\(shotName)-2-form")
            XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'A-20481'")).firstMatch.exists, "The order number is not offered as a chip")
        }
    }
}
