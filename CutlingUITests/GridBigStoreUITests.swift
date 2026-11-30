//
//  GridBigStoreUITests.swift
//  CutlingUITests
//
//  The store at its limits (5,000 text and 500 image cutlings): flings through the grid and a search typed, with the grid's own
//  time for each render. It needs its own seed and a launch of minutes, so it is not a step of LibraryJourneyUITests.
//
//    scripts/ui-test.sh GridBigStoreUITests
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class GridBigStoreUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    private func shot(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? screenshot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
    }

    /// The store at its limits (5,000 text and 500 image cutlings): flings through the grid and a search typed.
    @MainActor func testBigGrid() throws {
        let app = XCUIApplication()
        // The grid appends the time of each render() to this file (-GRID_TIMING, Debug builds).
        let timingFile = NSTemporaryDirectory() + "grid-timing-\(UUID().uuidString).txt"
        app.launchArguments += ["-GRID_TIMING", timingFile, "-MEMORY_TEST", "-MEMTEST_TEXT", "5000", "-MEMTEST_IMAGES", "500",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        SystemAlerts.dismiss()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'cutlingCard'")).firstMatch.waitForExistence(timeout: 240), "No cards")
        sleep(3)
        shot("big_rest")
        let start = Date()
        for _ in 0..<12 { app.swipeUp(velocity: .fast) }
        print("BIG 12 flings \(Date().timeIntervalSince(start)) s")
        shot("big_scrolled")
        // Back to the top by flinging down: the status bar is not in the app's element tree (round 2: a tap on it found no match).
        for _ in 0..<12 { app.swipeDown(velocity: .fast) }
        sleep(2)
        let field = app.searchFields.firstMatch
        field.tap()
        let typed = Date()
        field.typeText("Snippet 49")
        print("BIG typed 10 characters \(Date().timeIntervalSince(typed)) s")
        sleep(2)
        shot("big_search")
        // One line per render(): the grid's own time for each update with 5,500 cards, setup and typing included.
        let lines = ((try? String(contentsOfFile: timingFile, encoding: .utf8)) ?? "").split(separator: "\n")
        let millis = lines.compactMap { Double($0.split(separator: " ").dropLast().last ?? "") }
        XCTAssertFalse(millis.isEmpty, "The grid wrote no timing: is -GRID_TIMING read?")
        let sorted = millis.sorted()
        print("BIG render count \(millis.count) median \(sorted[sorted.count / 2]) ms max \(sorted.last ?? 0) ms total \(millis.reduce(0, +)) ms")
        print("BIG render slowest \(lines.sorted { (Double($0.split(separator: " ").dropLast().last ?? "") ?? 0) > (Double($1.split(separator: " ").dropLast().last ?? "") ?? 0) }.prefix(5))")
    }
}
