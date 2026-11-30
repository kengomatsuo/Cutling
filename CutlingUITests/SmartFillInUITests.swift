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
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-SMARTFILL", "-hasCompletedSetup", "YES",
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

    /// SF7: Date blank starts with Today, Tomorrow and In a Week with the calendar mark; Look in Copied Text reads only on its tap.
    @MainActor
    func testKeyboardDatesAndLook() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-SMARTFILL"]
        app.launch(); app.terminate()
        addCutlingKeyboardInSettings()
        app.launch()
        UIPasteboard.general.string = Self.message
        let field = openKeyboardTestField(in: app)
        continueAfterFailure = true
        switchToCutlingKeyboard(in: app, showing: "Order shipped")
        continueAfterFailure = false
        if !cutlingKeyboardIsUp(in: app, showing: "Order shipped") {
            app.terminate(); app.launch(); _ = openKeyboardTestField(in: app)
            switchToCutlingKeyboard(in: app, showing: "Order shipped")
        }
        func tap(_ label: String) {
            var frame: CGRect?
            // An exact label first: "Next" also starts "Next keyboard", the globe, which a prefix match tapped on the iPad.
            for _ in 0..<10 {
                let keys = cutlingKeys(in: app)
                frame = (keys?.first { $0.label == label } ?? keys?.first { $0.label.hasPrefix(label + ",") })?.frame
                if frame != nil { break }
                usleep(500_000)
            }
            XCTAssertNotNil(frame, "No \(label) key (keys: \(cutlingKeys(in: app)?.map(\.label) ?? []))")
            sleep(2)
            let f = frame ?? .zero
            screenPoint(f.midX, f.midY, in: app).tap()
        }
        tap("Order shipped")
        sleep(2)
        let nameKeys = cutlingKeys(in: app)?.map(\.label) ?? []
        print("KEYS name step: \(nameKeys)")
        XCTAssertTrue(nameKeys.contains { $0.hasPrefix("Look in Copied Text") }, "Look key missing with a message copied: \(nameKeys)")
        shot("kb-1-name")
        tap("Look in Copied Text")
        allowPaste()
        sleep(3)
        let afterLook = cutlingKeys(in: app)?.map(\.label) ?? []
        print("KEYS after Look: \(afterLook)")
        XCTAssertFalse(afterLook.contains { $0.hasPrefix("Look in Copied Text") }, "Look key stays after its tap")
        shot("kb-2-looked")
        tap("Next")
        sleep(1)
        let orderKeys = cutlingKeys(in: app)?.map(\.label) ?? []
        print("KEYS order step: \(orderKeys)")
        shot("kb-3-order")
        tap("Next")
        sleep(1)
        let dateKeys = cutlingKeys(in: app)?.map(\.label) ?? []
        print("KEYS date step: \(dateKeys)")
        // The clock's dates are keys named by the date each types (today, tomorrow, in a week), after any date found in the copied text.
        XCTAssertGreaterThanOrEqual(dateKeys.filter { $0.contains("2026") }.count, 3, "Fewer than three date keys: \(dateKeys)")
        shot("kb-4-date")
        _ = field
    }

    /// SF7 neighbour: with nothing copied the Look key is absent.
    @MainActor
    func testKeyboardWithNothingCopied() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-SMARTFILL"]
        app.launch(); app.terminate()
        addCutlingKeyboardInSettings()
        app.launch()
        UIPasteboard.general.items = []
        _ = openKeyboardTestField(in: app)
        continueAfterFailure = true
        switchToCutlingKeyboard(in: app, showing: "Order shipped")
        continueAfterFailure = false
        let frame = cutlingKeys(in: app)?.first { $0.label.hasPrefix("Order shipped") }?.frame ?? .zero
        sleep(2)
        screenPoint(frame.midX, frame.midY, in: app).tap()
        sleep(2)
        let keys = cutlingKeys(in: app)?.map(\.label) ?? []
        XCTAssertFalse(keys.contains { $0.hasPrefix("Look in Copied Text") }, "Look key with nothing copied: \(keys)")
        shot("kb-5-nothing-copied")
    }

    /// The keyboard's read of `conversationContext` (iOS 18.4), in a field that sets one: the keyboard logs booleans and counts (look.log).
    @MainActor
    func testConversationContextInTestField() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-SMARTFILL", "-CONTEXT_TEST"]
        app.launch(); app.terminate()
        addCutlingKeyboardInSettings()
        app.launch()
        _ = openKeyboardTestField(in: app)
        continueAfterFailure = true
        switchToCutlingKeyboard(in: app, showing: "Order shipped")
        continueAfterFailure = false
        sleep(3)
        shot("context-test-field")
    }

    /// The same read in Messages' compose field (no account on a simulator, so no conversation may exist): best effort.
    @MainActor
    func testConversationContextInMessages() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-SMARTFILL"]
        app.launch(); app.terminate()
        addCutlingKeyboardInSettings()
        let messages = XCUIApplication(bundleIdentifier: "com.apple.MobileSMS")
        messages.launch()
        sleep(3)
        shot("context-messages-1")
        let compose = messages.buttons["composeButton"].firstMatch
        if compose.waitForExistence(timeout: 5) { compose.tap(); sleep(2) }
        let body = messages.textViews.firstMatch
        if body.waitForExistence(timeout: 5) { body.tap(); sleep(2) }
        shot("context-messages-2")
        // A simulator has no Messages account, so no conversation and often no keyboard: that is the simulator, not the keyboard.
        guard messages.keyboards.firstMatch.waitForExistence(timeout: 10), keyboardGlobe(in: messages).exists else {
            throw XCTSkip("Messages shows no keyboard with a globe key on this simulator (no account, no conversation)")
        }
        continueAfterFailure = true
        switchToCutlingKeyboard(in: messages)
        continueAfterFailure = false
        sleep(3)
        shot("context-messages-3")
    }

    /// SF9: the app's fill-in sheet lists the clock's dates first on a Date blank.
    @MainActor
    func testAppSheetChips() throws {
        let app = launch()
        let order = card("Order shipped", in: app)
        XCTAssertTrue(order.waitForExistence(timeout: 30), "No Order shipped card")
        order.press(forDuration: 1.2)
        let copy = app.buttons["Copy"].firstMatch
        XCTAssertTrue(copy.waitForExistence(timeout: 5), "No Copy in the card's menu")
        copy.tap()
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

    /// SF9: the Settings page holds the four switches; Look in Copied Text Automatically and Offer Shared Values start off.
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
        XCTAssertEqual(app.switches["Offer Shared Values in the Keyboard"].firstMatch.value as? String, "0")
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
        XCTAssertTrue(card("Chat", in: app).waitForExistence(timeout: 90))
        openFillACutling(from: "Chat", in: app, shotName: "share-screenshot")
    }

    @MainActor
    private func openFillACutling(from name: String, in app: XCUIApplication, shotName: String) {
        card(name, in: app).press(forDuration: 1.2)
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
