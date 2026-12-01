//
//  DictationProbeUITests.swift
//  CutlingUITests
//
//  The debug dictation probe (`-DICTATION_PROBE`) screenshotted with each control's buttons listed: which native search
//  control iOS gives its Dictate button in the running app.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class DictationProbeUITests: XCTestCase {
    @MainActor func testWhichSearchControlDictates() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-DICTATION_PROBE", "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        XCTAssertTrue(app.navigationBars["Dictation probe"].waitForExistence(timeout: 30), "No probe sheet")
        sleep(2)
        let data = XCUIScreen.main.screenshot().pngRepresentation
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] { try? data.write(to: URL(fileURLWithPath: dir + "/dictation-probe.png")) }
        for b in app.buttons.allElementsBoundByIndex where b.identifier == "Dictate" || b.label == "Dictate" {
            print("DICTATE at \(b.frame)")
        }
        for f in app.searchFields.allElementsBoundByIndex { print("SEARCHFIELD \(f.placeholderValue ?? "") at \(f.frame)") }
    }
}
