//
//  PictureShareUITests.swift
//  CutlingUITests
//
//  A picture shared to Cutling opens on Image, Text or Fill, the right one already chosen (docs/plans/iphone-context, IC2 to
//  IC5): an address screenshot on Text with the address ticked, a QR code on Image named QR Code, a photo with no control, a
//  chat screenshot on Fill with Order shipped drawn filled and Copy, a group or a number in the bar with no name, a Tamil chat
//  on Image with only its phone number, and the setup page of Fill from the Screen. Seed: `-PICTURES`. Shots go to
//  $FORMAT_TEST_SHOTS as pictures_<tag><name>.png, the tag being $FILLIN_SHOT_TAG.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class PictureShareUITests: XCTestCase {
    private let env = ProcessInfo.processInfo.environment

    override func setUpWithError() throws { continueAfterFailure = false }

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = env["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("pictures_\(env["FILLIN_SHOT_TAG"] ?? "")\(name).png"))
        }
    }

    /// Seeds the three replies and only `picture`, which keeps the store under the free limit of 5.
    private func launch(_ picture: String = "Chat Budi") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-PICTURES", "-PICTURE_ONLY", picture,
                                "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        return app
    }

    private func card(_ name: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'cutlingCard' AND label CONTAINS %@", name)).firstMatch
    }

    /// Shares the picture cutling `name` to Cutling's own share extension and waits for its sheet.
    @MainActor
    private func share(_ name: String, in app: XCUIApplication) {
        let card = card(name, in: app)
        for _ in 0..<6 where !card.isHittable { app.swipeUp() }
        XCTAssertTrue(card.waitForExistence(timeout: 30), "No \(name) card")
        card.press(forDuration: 1.2)
        let shareButton = app.buttons["Share"].firstMatch
        XCTAssertTrue(shareButton.waitForExistence(timeout: 5), "No Share in the card's menu")
        shareButton.tap()
        let target = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Cutling' AND (elementType == %d OR elementType == %d)",
                                                                           XCUIElement.ElementType.cell.rawValue, XCUIElement.ElementType.button.rawValue)).firstMatch
        XCTAssertTrue(target.waitForExistence(timeout: 25), "No Cutling in the share sheet's app row")
        target.tap()
        // The sheet draws once the picture is read or its 1.2 s budget passes.
        XCTAssertTrue(app.navigationBars["Cutling"].firstMatch.waitForExistence(timeout: 30), "The Cutling sheet did not open")
        sleep(2)
    }

    private func segment(_ label: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    private func isSelected(_ label: String, in app: XCUIApplication) -> Bool {
        let button = segment(label, in: app)
        return button.exists && button.isSelected
    }

    @MainActor
    func testAddressOpensOnText() throws {
        let app = launch("Shop Address")
        share("Shop Address", in: app)
        shot("address-0-text")
        XCTAssertTrue(isSelected("Text", in: app), "An address screenshot did not open on Text")
        let address = app.descendants(matching: .any)["pictureRow-address"].firstMatch
        XCTAssertTrue(address.exists, "No Address row")
        XCTAssertTrue(address.isSelected, "The address is not ticked")
        XCTAssertFalse(app.descendants(matching: .any)["pictureRow-phone"].firstMatch.isSelected, "The phone number is ticked too")
        segment("Image", in: app).tap()
        sleep(1)
        shot("address-1-image")
        segment("Text", in: app).tap()
        app.navigationBars["Cutling"].buttons.element(boundBy: app.navigationBars["Cutling"].buttons.count - 1).tap()
        XCTAssertTrue(card("Address", in: app).waitForExistence(timeout: 15), "The ticked address was not saved as an Address cutling")
        shot("address-2-saved")
    }

    @MainActor
    func testCodeStaysOnImage() throws {
        let app = launch("Pay Code")
        share("Pay Code", in: app)
        shot("code-0-image")
        XCTAssertTrue(isSelected("Image", in: app), "A QR code did not open on Image")
        // The seeded picture's own name, Pay Code, is kept: only a placeholder or a camera file name becomes QR Code.
        XCTAssertTrue(app.textFields.matching(NSPredicate(format: "value == 'Pay Code'")).firstMatch.exists, "The picture's own name was replaced")
        segment("Text", in: app).tap()
        sleep(1)
        shot("code-1-text")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'pay.example/sari-bakery'")).firstMatch.exists, "The code's link is not a row")
    }

    @MainActor
    func testPhotoHasNoControl() throws {
        let app = launch("Coffee")
        share("Coffee", in: app)
        shot("photo-0")
        XCTAssertFalse(segment("Text", in: app).exists, "A photo got the Image or Text control")
    }

    @MainActor
    func testChatOpensOnFill() throws {
        let app = launch("Chat Budi")
        share("Chat Budi", in: app)
        shot("chat-0-fill")
        if UIDevice.current.userInterfaceIdiom == .pad {
            // Nothing is drawn filled from an iPad screenshot, so it opens on Text; Fill lists the cutlings.
            XCTAssertTrue(isSelected("Text", in: app), "An iPad chat screenshot did not open on Text")
            segment("Fill", in: app).tap()
            sleep(1)
        } else {
            XCTAssertTrue(isSelected("Fill", in: app), "A chat screenshot did not open on Fill")
        }
        let row = app.buttons["fillRow-Order shipped"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "No Order shipped row")
        // An iPad screenshot can hold two apps side by side: its values are listed and no row is drawn filled.
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertFalse(row.label.contains("Copy"), "An iPad screenshot drew Order shipped filled")
            return
        }
        XCTAssertTrue(row.label.contains("Budi") && row.label.contains("A-20517"), "Order shipped is not drawn filled: \(row.label)")
        XCTAssertTrue(row.label.contains("Copy"), "Order shipped has no Copy")
        XCTAssertFalse(app.buttons["fillRow-Refund sent"].firstMatch.label.contains("Copy"), "Refund sent has Copy with its Amount blank empty")
        segment("Text", in: app).tap()
        sleep(1)
        shot("chat-1-text")
        segment("Fill", in: app).tap()
        sleep(1)
        row.tap()
        sleep(1)
        shot("chat-2-copied")
        // Copy closes the sheet once the text is on the clipboard.
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: app.navigationBars["Cutling"].firstMatch)
        waitForExpectations(timeout: 5)
    }

    @MainActor
    func testGroupGivesNoName() throws {
        let app = launch("Chat Group")
        share("Chat Group", in: app)
        shot("group-0")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Order shipped' AND label CONTAINS 'Copy'")).firstMatch.exists,
                       "A group chat drew a row filled")
    }

    @MainActor
    func testNumberGivesNoName() throws {
        let app = launch("Chat Number")
        share("Chat Number", in: app)
        shot("number-0")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label == 'Hi +62'")).firstMatch.exists)
    }

    @MainActor
    func testTamilOpensOnImage() throws {
        let app = launch("Chat Tamil")
        share("Chat Tamil", in: app)
        shot("tamil-0-image")
        XCTAssertTrue(isSelected("Image", in: app), "A Tamil chat did not open on Image")
        segment("Text", in: app).tap()
        sleep(1)
        shot("tamil-1-text")
        XCTAssertTrue(app.descendants(matching: .any)["pictureRow-phone"].firstMatch.exists, "The phone number is not offered")
        XCTAssertFalse(app.descendants(matching: .any)["pictureRow-allText"].firstMatch.exists, "All Text is offered for an unreadable script")
    }

    @MainActor
    func testOrderAndSelectText() throws {
        let app = launch("Order Page")
        share("Order Page", in: app)
        shot("order-0-text")
        XCTAssertTrue(isSelected("Text", in: app), "An order confirmation did not open on Text")
        // The address wraps over two lines and is read whole; as a kind the keyboard suggests by field it is the one
        // ticked (PictureReading.ticked), and the order number is offered beside it.
        let address = app.descendants(matching: .any)["pictureRow-address"].firstMatch
        let order = app.descendants(matching: .any)["pictureRow-order"].firstMatch
        XCTAssertTrue(order.exists, "The order number is not offered")
        // Where the address is read (it wraps over two lines) it is ticked; on a wider screen it may not be read, and the
        // order number is.
        XCTAssertTrue(address.exists ? address.isSelected : order.isSelected, "Neither the address nor the order number is ticked")
        let strip = app.buttons["pictureStrip"].firstMatch
        XCTAssertTrue(strip.exists, "No strip")
        strip.tap()
        XCTAssertTrue(app.navigationBars["Select Text"].firstMatch.waitForExistence(timeout: 10), "The strip did not open Select Text")
        sleep(3)
        shot("order-1-select")
    }

    /// IC5: after one press on a chat, the keyboard's fill-in of Order shipped starts with the screen's values in its blanks.
    @MainActor
    func testKeyboardAfterOnePress() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-PICTURES", "-PICTURE_ONLY", "Chat Budi", "-SCREENFILL",
                                "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch(); sleep(45); app.terminate()
        addCutlingKeyboardInSettings()
        app.launchArguments.removeAll { ["-SCREENFILL", "-PICTURES", "-PICTURE_ONLY", "Chat Budi"].contains($0) }
        app.launchArguments += ["-UITEST"]
        app.launch()
        _ = openKeyboardTestField(in: app)
        switchToCutlingKeyboard(in: app, showing: "Order shipped")
        var frame: CGRect?
        for _ in 0..<10 { frame = cutlingKeys(in: app)?.first { $0.label.hasPrefix("Order shipped") }?.frame; if frame != nil { break }; usleep(500_000) }
        XCTAssertNotNil(frame, "No Order shipped key")
        screenPoint(frame?.midX ?? 0, frame?.midY ?? 0, in: app).tap()
        sleep(2)
        let keys = cutlingKeys(in: app)?.map(\.label) ?? []
        print("KEYS after one press: \(keys)")
        shot("kb-0-name")
        XCTAssertTrue(keys.contains { $0.contains("Budi") }, "The screen's name is not offered: \(keys)")
    }

    @MainActor
    func testSetupPage() throws {
        let app = launch()
        XCTAssertTrue(card("Order shipped", in: app).waitForExistence(timeout: 30))
        app.buttons["keyboardToolbarButton"].firstMatch.tap()
        let link = app.buttons["fillInSuggestionsLink"].firstMatch
        if !link.waitForExistence(timeout: 5) { app.swipeUp() }
        link.tap()
        let row = app.buttons["screenFillRow"].firstMatch
        // The page grew rows above it (Suggest for Words): scroll until it shows.
        for _ in 0..<3 where !row.waitForExistence(timeout: 2) { app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: 5), "No Fill from the Screen row")
        shot("setup-0-row")
        row.tap()
        XCTAssertTrue(app.buttons["addShortcutButton"].firstMatch.waitForExistence(timeout: 5), "No Add Shortcut")
        shot("setup-1-page")
        app.buttons["screenFillNotNow"].firstMatch.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Not Now did not go back")
    }
}
