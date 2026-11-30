//
//  PinningUITests.swift
//  CutlingUITests
//
//  Pinning (ASG262) walked end to end on the seeded store: nothing pinned, Pin from the long-press menu, the
//  Pinned group, folding it, Unpin, and the keyboard with a pinned cutling first. Shots go to $FORMAT_TEST_SHOTS.
//
//    scripts/ui-test.sh PinningUITests
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class PinningUITests: SetupMockTestCase {

    /// The index-th card in reading order: a button whose identifier starts with cutlingCard and that is card-sized (its icon,
    /// name and ••• carry the plain identifier; a hold on the ••• button never reaches the card's menu, round 2 on the iPhone).
    @MainActor private func card(_ index: Int, in app: XCUIApplication) -> XCUIElement {
        var seen = Set<String>()
        let all = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'cutlingCard'")).allElementsBoundByIndex
            .filter { $0.frame.width > 120 && $0.frame.height > 100 && seen.insert("\($0.frame)").inserted }
            .sorted { ($0.frame.minY.rounded(), $0.frame.minX) < ($1.frame.minY.rounded(), $1.frame.minX) }
        return index < all.count ? all[index] : app.buttons["no card \(index)"]
    }

    @MainActor private func menuAction(_ name: String, onCard index: Int, in app: XCUIApplication) {
        let target = card(index, in: app)
        XCTAssertTrue(target.waitForExistence(timeout: 10), "No card \(index)")
        let label = target.label
        target.press(forDuration: 1.2)
        let button = app.buttons[name].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), "No \(name) in the menu of \(label)")
        button.tap()
        sleep(2)
    }

    @MainActor func testPinFlow() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        SystemAlerts.dismiss()
        XCTAssertTrue(card(0, in: app).waitForExistence(timeout: 30), "Seeded cards did not appear")
        sleep(2)
        XCTAssertFalse(app.staticTexts["Pinned"].exists, "A Pinned header shows with nothing pinned")
        shot("none_pinned")

        menuAction("Pin", onCard: 2, in: app)
        XCTAssertTrue(app.staticTexts["Pinned"].waitForExistence(timeout: 5), "No Pinned header after Pin")
        shot("one_pinned")

        menuAction("Pin", onCard: 5, in: app)
        shot("two_pinned")

        let hide = app.buttons["Hide Pinned"].firstMatch
        XCTAssertTrue(hide.waitForExistence(timeout: 5), "No fold chevron")
        hide.tap(); sleep(1)
        shot("folded")
        let show = app.buttons["Show Pinned"].firstMatch
        XCTAssertTrue(show.waitForExistence(timeout: 5), "Folded group has no Show Pinned")
        show.tap(); sleep(1)

        // The first pinned card is the first card under the header: unpin it, then the second goes back too.
        menuAction("Unpin", onCard: 0, in: app)
        shot("one_unpinned")
        menuAction("Unpin", onCard: 0, in: app)
        XCTAssertFalse(app.staticTexts["Pinned"].exists, "Pinned header stays after the last Unpin")
        shot("all_unpinned")

        // One pinned again, then the keyboard: that cutling leads, with its pin symbol.
        menuAction("Pin", onCard: 3, in: app)
        _ = openKeyboardTestField(in: app)
        switchToCutlingKeyboard(in: app)
        XCTAssertTrue(cutlingKeyboardIsUp(in: app), "Cutling keyboard did not come up")
        sleep(2)
        shot("keyboard_pinned_first")
    }
}
