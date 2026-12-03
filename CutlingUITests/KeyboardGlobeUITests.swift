//
//  KeyboardGlobeUITests.swift
//  CutlingUITests
//
//  Cutling's own globe key, which the keyboard draws where iOS shows none under it (an iPhone SE, an iPad): found by its
//  name, as VoiceOver finds it, and a tap on it brings the person's own keyboard back.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class KeyboardGlobeUITests: XCTestCase {

    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor func testCutlingsGlobeReturnsToTheSystemKeyboard() throws {
        addCutlingKeyboardInSettings()
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST"]
        app.launch()
        sleep(2)
        _ = openKeyboardTestField(in: app)
        switchToCutlingKeyboard(in: app, showing: "Stamp")
        XCTAssertTrue(cutlingKeyboardIsUp(in: app, showing: "Stamp"), "Cutling did not come up")
        backToEnglish(app)
        XCTAssertTrue(englishIsUp(app), "Cutling's globe did not bring the system keyboard back")
    }
}
