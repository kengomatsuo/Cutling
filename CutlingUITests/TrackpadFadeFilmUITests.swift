//
//  TrackpadFadeFilmUITests.swift
//  CutlingUITests
//
//  Films the space bar held as a trackpad on Apple's keyboard and then on Cutling's, in the same field, so the run's
//  recording (run.mp4) shows both keyboards going blank and coming back for a frame-by-frame comparison. MARK lines give
//  each hold's wall-clock start.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class TrackpadFadeFilmUITests: XCTestCase {
    private func mark(_ what: String) { print(String(format: "MARK %.6f %@", Date().timeIntervalSince1970, what)) }

    private func hold(_ space: XCUIElement) {
        let start = space.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 1.6, thenDragTo: start.withOffset(CGVector(dx: -30, dy: 0)), withVelocity: .slow, thenHoldForDuration: 1.0)
        sleep(2)
    }

    @MainActor func testBothKeyboardsHoldSpace() throws {
        addCutlingKeyboardInSettings()
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST"]
        app.launch()
        sleep(2)
        let field = openKeyboardTestField(in: app)
        backToEnglish(app)
        app.typeText("The quick brown fox jumps over the lazy dog")
        sleep(1)
        // A simulator's first keyboard shows iOS's slide-to-type introduction over the keys: it is closed first.
        let intro = app.keyboards.buttons["Continue"].firstMatch
        if intro.waitForExistence(timeout: 2) { intro.tap(); sleep(1) }
        let apple = app.keys["space"].firstMatch
        XCTAssertTrue(apple.waitForExistence(timeout: 5), "No space key on Apple's keyboard")
        for round in 1...2 { mark("apple hold \(round)"); hold(apple) }
        switchToCutlingKeyboard(in: app, showing: "Stamp")
        XCTAssertTrue(cutlingKeyboardIsUp(in: app, showing: "Stamp"), "Cutling did not come up")
        let space = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Space'")).firstMatch
        XCTAssertTrue(space.waitForExistence(timeout: 5), "No space key on Cutling's keyboard")
        sleep(1)
        for round in 1...2 { mark("cutling hold \(round)"); hold(space) }
        _ = field
    }

    /// Both keyboards in landscape, in Safari's address field: Cutling's own app stands in portrait on an iPhone, so its
    /// field cannot show a landscape keyboard.
    @MainActor func testBothKeyboardsInSafariLandscape() throws {
        addCutlingKeyboardInSettings()
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        safari.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(2)
        let address = safari.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'TabBarItemTitle' OR label IN {'Address', 'Search or enter website name'}")).firstMatch
        XCTAssertTrue(address.waitForExistence(timeout: 20), "No address field in Safari")
        address.tap()
        sleep(2)
        backToEnglish(safari)
        sleep(1)
        let intro = safari.keyboards.buttons["Continue"].firstMatch
        if intro.waitForExistence(timeout: 2) { intro.tap(); sleep(1) }
        let apple = safari.keys["space"].firstMatch
        XCTAssertTrue(apple.waitForExistence(timeout: 5), "No space key on Apple's keyboard")
        for round in 1...2 { mark("apple hold \(round)"); hold(apple) }
        switchToCutlingKeyboard(in: safari)
        XCTAssertTrue(cutlingKeyboardIsUp(in: safari), "Cutling did not come up")
        let space = safari.descendants(matching: .any).matching(NSPredicate(format: "label == 'Space'")).firstMatch
        XCTAssertTrue(space.waitForExistence(timeout: 5), "No space key on Cutling's keyboard")
        sleep(1)
        for round in 1...2 { mark("cutling hold \(round)"); hold(space) }
        XCUIDevice.shared.orientation = .portrait
    }
}
