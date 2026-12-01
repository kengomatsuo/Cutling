//
//  ShortcutsDragComparisonUITests.swift
//  CutlingUITests
//
//  The card drag filmed beside the same gesture on Apple's own Shortcuts tiles (ASG264): three places along, a flick, a release in
//  place, and a drag let go off the grid. A reference for the side-by-side, not part of the journeys; the drag on Cutling's own grid
//  is walked in LibraryJourneyUITests. MARK lines (wall clock, label) map to times in the job's run.mp4.
//
//    scripts/ui-test.sh ShortcutsDragComparisonUITests
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class ShortcutsDragComparisonUITests: XCTestCase {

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

    /// Apple's Shortcuts library with at least `count` tiles (made with the + until there are), in reading order.
    @MainActor private func shortcutsTiles(_ app: XCUIApplication, count needed: Int = 6) throws -> [XCUIElement] {
        func tileList() -> [XCUIElement] {
            let keyboard = app.keyboards.firstMatch
            let keyboardTop = keyboard.exists && !keyboard.frame.isEmpty ? keyboard.frame.minY : app.frame.maxY
            // The tree lists each cell twice, so tiles are told apart by their frames.
            var seen = Set<String>()
            return app.collectionViews.firstMatch.cells.allElementsBoundByIndex
                // Shortcuts' own tiles only: a keyboard's cells (Cutling's cards) sit below its top edge.
                .filter { !$0.frame.isEmpty && $0.frame.width > 150 && $0.frame.maxY <= keyboardTop && seen.insert("\($0.frame)").inserted }
                .sorted { ($0.frame.minY.rounded(), $0.frame.minX) < ($1.frame.minY.rounded(), $1.frame.minX) }
        }
        app.launch()
        sleep(3)
        // Six tiles are made with the + (round 1: the tile's menu offered no Duplicate on the integration seats, which is
        // Shortcuts' own state, so the tiles no longer depend on it; iOS 17's editor closes with its back button).
        var guardCount = 0
        while tileList().count < needed && guardCount < 8 {
            guardCount += 1
            // The iPad's split view puts the + over the detail column under another identifier: found by its label too.
            let plus = app.buttons.matching(NSPredicate(format: "identifier == 'main.button.newshortcut' OR label IN {'New Shortcut', 'Add', 'Create Shortcut'}")).firstMatch
            guard plus.waitForExistence(timeout: 5) else { throw XCTSkip("No + in the Shortcuts library: its state is not the one this comparison needs") }
            plus.tap()
            sleep(2)
            let done = app.buttons["Done"].firstMatch
            if done.waitForExistence(timeout: 3) { done.tap() } else { app.navigationBars.buttons.firstMatch.tap() }
            sleep(2)
        }
        let tiles = tileList()
        // Round 2: the runner trapped on an iPad library with fewer tiles than the tests index.
        guard tiles.count >= needed else { throw XCTSkip("The Shortcuts library shows \(tiles.count) tiles, \(needed) are needed") }
        return tiles
    }

    /// Apple's zoom from a tile into its editor and back, the reference for Cutling's card-to-editor zoom (MARK lines time it).
    @MainActor func testShortcutsOpenAndCloseZoom() throws {
        // The iPad's Shortcuts shows its library beside the open shortcut, so a tile opens in that column with no zoom.
        if UIDevice.current.userInterfaceIdiom == .pad { throw XCTSkip("Shortcuts on iPad opens a shortcut in its detail column, without a zoom") }
        let app = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        let tiles = try shortcutsTiles(app, count: 1)
        sleep(1)
        mark("open tap")
        // The tile's own name opens its editor (its play button runs it).
        tiles[0].coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.75)).tap()
        sleep(3)
        shot("zoom_1_editor")
        mark("close tap")
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 3) { done.tap() } else { app.navigationBars.buttons.firstMatch.tap() }
        sleep(3)
        shot("zoom_2_closed")
    }

    /// Apple's tile menu and its Choose Icon sheet, the reference for Cutling's card menu and icon sheet on each device.
    @MainActor func testShortcutsMenuAndChooseIcon() throws {
        let app = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        let tiles = try shortcutsTiles(app, count: 1)
        shot("ref_0_library")
        mark("menu press")
        centre(tiles[0]).press(forDuration: 1.2)
        sleep(1)
        shot("ref_1_menu")
        let choose = app.buttons["Choose Icon"].firstMatch
        XCTAssertTrue(choose.waitForExistence(timeout: 5), "No Choose Icon in Shortcuts' tile menu")
        mark("choose icon")
        choose.tap()
        sleep(2)
        shot("ref_2_choose_icon")
        app.swipeUp()
        sleep(1)
        shot("ref_3_choose_icon_scrolled")
    }

    /// Apple's keyboard as a trackpad: hold the space bar, slide left and right, let go. The run's recording holds it frame
    /// by frame, the reference for Cutling's space bar.
    @MainActor func testAppleSpaceTrackpad() throws {
        let app = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        app.launch()
        sleep(3)
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 5) { field.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.93)).tap() }
        sleep(2)
        // Safari opens on whichever keyboard was used last, Cutling's on a seat that just ran its tests.
        backToEnglish(app)
        app.typeText("The quick brown fox jumps over the lazy dog")
        sleep(1)
        let space = app.keys["space"].firstMatch
        XCTAssertTrue(space.waitForExistence(timeout: 5), "No space key on Apple's keyboard")
        shot("trackpad_0_before")
        mark("trackpad press")
        let start = centre(space)
        start.press(forDuration: 1.0, thenDragTo: start.withOffset(CGVector(dx: -160, dy: -60)), withVelocity: .slow, thenHoldForDuration: 1.0)
        mark("trackpad released")
        sleep(1)
        shot("trackpad_1_after")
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
