//
//  GridDragUITests.swift
//  CutlingUITests
//
//  Dragging a card to a new place in the main grid (ASG264): hold a card, drag it three places along, the others
//  slide out of the way while it is held, it settles on release, the order survives a relaunch, a hold without a
//  move still opens the menu, and a drag let go off the cards moves nothing. The same gesture on a Shortcuts tile is
//  filmed beside it. MARK lines (wall clock, label) map to times in the job's run.mp4.
//
//    scripts/ui-test.sh GridDragUITests/testDragThreePlaces
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class GridDragUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    private func mark(_ what: String) { print("MARK \(Date().timeIntervalSince1970) \(what)") }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
    }

    /// The first launch seeds the promo set (eleven cutlings); a relaunch keeps what the first one stored.
    /// `stress` launches with the stress seed (43 cutlings, docs/stress-test.md): more cards than any screen shows, so the
    /// grid scrolls on an iPad too.
    @MainActor private func launch(seeded: Bool, stress: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += stress ? ["-STRESS_TEST"] : (seeded ? ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en"] : ["-UITEST"])
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        SystemAlerts.dismiss()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
        sleep(2)
        return app
    }

    /// The visible cards, in reading order. The tree lists a card as one button labelled with its name whose identifier starts with cutlingCard (the icon,
    /// the ••• button and the name inside it carry the plain identifier and are small).
    @MainActor private func cards(_ app: XCUIApplication) -> [XCUIElement] {
        var seen = Set<String>()
        return app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'cutlingCard'")).allElementsBoundByIndex
            .filter { $0.frame.width > 120 && $0.frame.height > 100 && $0.frame.minY > 0 && $0.frame.minX >= 0 && seen.insert("\($0.frame)").inserted }
            .sorted { ($0.frame.minY.rounded(), $0.frame.minX) < ($1.frame.minY.rounded(), $1.frame.minX) }
    }

    @MainActor private func names(_ app: XCUIApplication) -> [String] { cards(app).prefix(8).map(\.label) }

    @MainActor func testDragThreePlaces() throws {
        var app = launch(seeded: true)
        let before = names(app)
        XCTAssertGreaterThanOrEqual(before.count, 6)
        shot("drag_0_rest")

        let all = cards(app)
        let from = all[0].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let to = all[3].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        mark("press")
        from.press(forDuration: 0.45, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 1.0)
        mark("released")
        sleep(1)
        shot("drag_1_settled")

        var expected = before
        expected.insert(expected.remove(at: 0), at: 3)
        XCTAssertEqual(names(app), expected, "The card did not land three places along")

        // The order is saved: a relaunch with no reseeding shows it again.
        app.terminate()
        app = launch(seeded: false)
        XCTAssertEqual(names(app), expected, "The order did not survive a relaunch")
        shot("drag_2_relaunched")
    }

    /// A hold with no move opens the menu and moves nothing.
    @MainActor func testHoldStillOpensMenu() throws {
        let app = launch(seeded: true)
        let before = names(app)
        cards(app)[1].press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["Duplicate"].firstMatch.waitForExistence(timeout: 5), "No menu after a hold")
        shot("hold_menu")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap()
        sleep(1)
        XCTAssertEqual(Array(names(app).prefix(before.count)), before, "A hold changed the order")
    }

    /// A card dragged onto the search field lands nowhere: the grid's drop interaction spans the screen under the bars and
    /// refuses a drop outside the cards, so nothing moves and no text is typed (dragging to other apps is not driven here).
    @MainActor func testDragToSearchFieldMovesNothing() throws {
        let app = launch(seeded: true)
        let before = names(app)
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "No search field")
        cards(app)[0].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.6, thenDragTo: field.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), withVelocity: .slow, thenHoldForDuration: 1.0)
        sleep(1)
        shot("dragout_search")
        XCTAssertEqual(names(app), before, "A drag let go on the search field changed the order")
    }

    @MainActor private func centre(_ element: XCUIElement) -> XCUICoordinate {
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
    }

    /// Holds the card at `from` for `lift` seconds, drags it to `to` and holds there for a second before letting go.
    @MainActor private func drag(_ from: XCUIElement, to: XCUICoordinate, velocity: XCUIGestureVelocity = .slow, hold: TimeInterval = 1.0, lift: TimeInterval = 0.45) {
        mark("press")
        centre(from).press(forDuration: lift, thenDragTo: to, withVelocity: velocity, thenHoldForDuration: hold)
        mark("released")
        sleep(1)
    }

    /// A fast flick lands the card where it is let go, like the slow drag.
    @MainActor func testFlick() throws {
        let app = launch(seeded: true)
        let before = names(app)
        drag(cards(app)[0], to: centre(cards(app)[5]), velocity: .fast, hold: 0.3)
        var expected = before
        expected.insert(expected.remove(at: 0), at: 5)
        shot("flick_settled")
        XCTAssertEqual(names(app), expected, "A flick did not land the card five places along")
    }

    /// Across one row: the card trades places with its neighbour.
    @MainActor func testAcrossRow() throws {
        let app = launch(seeded: true)
        let before = names(app)
        drag(cards(app)[0], to: centre(cards(app)[1]))
        var expected = before
        expected.swapAt(0, 1)
        XCTAssertEqual(names(app), expected, "The card did not trade places with its neighbour")
    }

    /// Let go without leaving the card: nothing moves.
    @MainActor func testReleaseInPlace() throws {
        let app = launch(seeded: true)
        let before = names(app)
        let card = cards(app)[2]
        drag(card, to: card.coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.55)), hold: 0.5)
        XCTAssertEqual(names(app), before, "A release in place moved a card")
    }

    /// Dragged up over the title and let go outside the cards: nothing moves, and no card stays dimmed.
    @MainActor func testCancelOffTheGrid() throws {
        let app = launch(seeded: true)
        let before = names(app)
        let top = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.02))
        drag(cards(app)[3], to: top)
        shot("cancel_after")
        XCTAssertEqual(names(app), before, "A drag let go off the grid changed the order")
    }

    /// Held at the bottom edge the grid scrolls.
    @MainActor func testEdgeScroll() throws {
        // The stress seed's 43 cards scroll on every screen; the eleven of the promo seed fit an iPad.
        let app = launch(seeded: true, stress: true)
        let firstBefore = cards(app)[0].frame.minY
        // The edge zone is a fixed distance from the bottom: 0.9 of an iPhone is 96 pt away, of an iPad 136 pt, outside it.
        let bottom = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 1 - 60 / app.frame.height))
        drag(cards(app)[0], to: bottom, hold: 4.0)
        shot("edge_scroll_after")
        XCTAssertNotEqual(cards(app).first?.frame.minY, firstBefore, "Held at the bottom edge the grid did not scroll")
    }

    /// While a search is typed the cards still drag out but never reorder.
    @MainActor func testSearchBlocksReorder() throws {
        let app = launch(seeded: true)
        let field = app.searchFields.firstMatch
        field.tap()
        field.typeText("e")
        sleep(1)
        let before = names(app)
        XCTAssertGreaterThanOrEqual(before.count, 3)
        drag(cards(app)[0], to: centre(cards(app)[2]))
        XCTAssertEqual(names(app), before, "A drag reordered the cards while searching")
    }

    /// Pinned cards trade places only with pinned cards: a pinned card dropped on an unpinned one changes nothing.
    @MainActor func testPinnedBoundary() throws {
        let app = launch(seeded: true)
        let target = cards(app)[2]
        target.press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["Pin"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["Pin"].firstMatch.tap()
        sleep(2)
        let before = names(app)
        shot("pinned_before")
        // The pinned card first, then an unpinned one two rows down.
        drag(cards(app)[0], to: centre(cards(app)[3]))
        shot("pinned_after")
        XCTAssertEqual(names(app), before, "A pinned card moved across the group boundary")
    }

    /// What keeps the app from idling: the seconds the first element query takes after a launch, per launch mode.
    @MainActor func testIdleProbe() throws {
        let modes: [(String, [String])] = [
            ("promo-seed", ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en"]),
            ("plain-seed", ["-SNAPSHOT_MODE"]),
            ("uitest-empty", ["-UITEST"]),
        ]
        for (label, args) in modes {
            let app = XCUIApplication()
            app.launchArguments += args + ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
            app.launch()
            sleep(4)
            let start = Date()
            _ = app.staticTexts.firstMatch.exists
            print("IDLE \(label) first query \(String(format: "%.1f", Date().timeIntervalSince(start))) s")
            app.terminate()
        }
    }

    /// Apple's Shortcuts library with six tiles (Duplicate in a tile's menu until there are six), in reading order.
    @MainActor private func shortcutsTiles(_ app: XCUIApplication) throws -> [XCUIElement] {
        func tileList() -> [XCUIElement] {
            // The tree lists each cell twice, so tiles are told apart by their frames.
            var seen = Set<String>()
            return app.collectionViews.firstMatch.cells.allElementsBoundByIndex
                .filter { !$0.frame.isEmpty && $0.frame.width > 150 && seen.insert("\($0.frame)").inserted }
                .sorted { ($0.frame.minY.rounded(), $0.frame.minX) < ($1.frame.minY.rounded(), $1.frame.minX) }
        }
        app.launch()
        sleep(3)
        // Six tiles are made with the + (round 1: the tile's menu offered no Duplicate on the integration seats, which is
        // Shortcuts' own state, so the tiles no longer depend on it; iOS 17's editor closes with its back button).
        var guardCount = 0
        while tileList().count < 6 && guardCount < 8 {
            guardCount += 1
            let plus = app.buttons["main.button.newshortcut"].firstMatch
            guard plus.waitForExistence(timeout: 5) else { throw XCTSkip("No + in the Shortcuts library: its state is not the one this comparison needs") }
            plus.tap()
            sleep(2)
            let done = app.buttons["Done"].firstMatch
            if done.waitForExistence(timeout: 3) { done.tap() } else { app.navigationBars.buttons.firstMatch.tap() }
            sleep(2)
        }
        let tiles = tileList()
        // Round 2: the runner trapped on an iPad library with fewer tiles than the tests index.
        guard tiles.count >= 6 else { throw XCTSkip("The Shortcuts library shows \(tiles.count) tiles, six are needed") }
        return tiles
    }

    /// The same gesture on Apple's own tiles, for the side-by-side.
    @MainActor func testShortcutsDragThreePlaces() throws {
        let app = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        let tiles = try shortcutsTiles(app)
        shot("shortcuts_0_rest")
        XCTAssertGreaterThanOrEqual(tiles.count, 4)
        drag(tiles[0], to: centre(tiles[3]), lift: 0.45)
        shot("shortcuts_1_settled")
    }

    @MainActor func testShortcutsFlick() throws {
        let app = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        let tiles = try shortcutsTiles(app)
        drag(tiles[0], to: centre(tiles[5]), velocity: .fast, hold: 0.3, lift: 0.45)
        shot("shortcuts_flick_settled")
    }

    @MainActor func testShortcutsReleaseInPlace() throws {
        let app = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        let tiles = try shortcutsTiles(app)
        drag(tiles[2], to: tiles[2].coordinate(withNormalizedOffset: CGVector(dx: 0.55, dy: 0.55)), hold: 0.5, lift: 0.45)
        shot("shortcuts_inplace_after")
    }

    @MainActor func testShortcutsCancelOffTheGrid() throws {
        let app = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        let tiles = try shortcutsTiles(app)
        drag(tiles[3], to: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.02)), lift: 0.45)
        shot("shortcuts_cancel_after")
    }
}
