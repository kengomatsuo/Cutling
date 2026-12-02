//
//  PinnedKeyboardUITests.swift
//  CutlingUITests
//
//  A pinned cutling leads in the keyboard, with its pin symbol (ASG262). The rest of pinning (the menu, the Pinned group, folding,
//  Unpin, drag across the group's edge) is walked in LibraryJourneyUITests; this one needs the keyboard opened on a seeded grid.
//
//    scripts/ui-test.sh PinnedKeyboardUITests
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class PinnedKeyboardUITests: SetupMockTestCase {

    @MainActor func testPinnedCutlingLeadsInTheKeyboard() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        SystemAlerts.dismiss()
        // The fourth card in reading order (a card's icon, name and ••• carry the plain identifier: only the card-sized button is a card).
        var seen = Set<String>()
        let cards = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'cutlingCard'"))
        XCTAssertTrue(cards.firstMatch.waitForExistence(timeout: 30), "Seeded cards did not appear")
        let card = cards.allElementsBoundByIndex
            .filter { $0.frame.width > 120 && $0.frame.height > 100 && seen.insert("\($0.frame)").inserted }
            .sorted { ($0.frame.minY.rounded(), $0.frame.minX) < ($1.frame.minY.rounded(), $1.frame.minX) }[3]
        card.press(forDuration: 1.2)
        let pin = app.buttons["Pin"].firstMatch
        let unpin = app.buttons["Unpin"].firstMatch
        // A walk run before this on the simulator may have left the card pinned; its menu then offers Unpin.
        if pin.waitForExistence(timeout: 5) { pin.tap() }
        else if unpin.exists { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap() } else { XCTFail("No Pin in the card's menu") }
        XCTAssertTrue(app.staticTexts["Pinned"].waitForExistence(timeout: 5), "No Pinned header after Pin")
        _ = openKeyboardTestField(in: app)
        switchToCutlingKeyboard(in: app)
        XCTAssertTrue(cutlingKeyboardIsUp(in: app), "Cutling keyboard did not come up")
        shot("keyboard_pinned_first")
    }
}
