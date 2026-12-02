//
//  RevampFilmUITests.swift
//  CutlingUITests
//
//  The UI revamp film's iPhone takes (cutling-promo storyboard/revamp.md, T05-T08): the long-press menu on Directions,
//  Pin and the Pinned group's fold, and Bank Account dragged along the grid. The same file builds into the tree before
//  pinning and drag (edceefe3, exported with git archive) and into main, so old and new are filmed by one script on the
//  same seed and scroll. Each test makes its gesture once off camera first (on another card, or there and back), since
//  the first menu or drag in a process hitches, leaves the grid as it was, holds still, and then prints
//  `MARK <wall clock> take <name> start`, a mark before and after each press, and `take <name> end`.
//  scripts/release-film-takes.sh with FILM_CLASS films the run; cutling-promo's takes-app/revamp-ios.sh builds both
//  trees, runs it on the device queue and cuts the takes.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class RevampFilmUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func mark(_ what: String) { print("MARK \(Date().timeIntervalSince1970) \(what)") }

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("revamp_\(name).png"))
        }
    }

    /// The menu takes use the 2.0 film's replies, twelve of them so Directions sits in the fourth row; the drag takes use
    /// the promo set, Bank Account first.
    private enum Seed {
        case replies, promo
        var arguments: [String] {
            switch self {
            case .replies: ["-PROMO_RELEASE", "-PROMO_ROOM", "12", "-PROMO_LANG", "en"]
            case .promo: ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en"]
            }
        }
    }

    @MainActor private func launch(_ seed: Seed) -> XCUIApplication {
        let app = XCUIApplication()
        // On iOS 27.2 XCTest never hears that Cutling's animations have finished and stalls 60 s before and after each
        // gesture (docs/research/grid-drag/cutling-vs-shortcuts.md), which would hold a menu open for minutes in a take.
        // XCUIApplication's own switch for that wait is turned off where it exists; the takes are paced by their sleeps.
        let animationWait = NSSelectorFromString("setIdleAnimationWaitEnabled:")
        if app.responds(to: animationWait) { app.setValue(false, forKey: "idleAnimationWaitEnabled") }
        print("ANIMATION WAIT \(app.responds(to: animationWait) ? "off" : "on, no switch")")
        app.launchArguments += seed.arguments
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        XCUIDevice.shared.appearance = .light
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
        sleep(3)
        return app
    }

    /// Every card on screen. A card's own element merges its children's identifiers ("cutlingCard-cutlingCard-..."), and
    /// its name, icon and ••• button carry "cutlingCard" too, so a card is told by its width: the name runs narrower.
    @MainActor private func cards(_ app: XCUIApplication) -> [XCUIElement] {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'cutlingCard'")).allElementsBoundByIndex
            .filter { $0.frame.width > 180 && $0.frame.minY > 0 }
    }

    @MainActor private func card(_ name: String, in app: XCUIApplication) throws -> XCUIElement {
        let match = cards(app).first { $0.label == name }
        if match == nil { print(app.debugDescription) }
        return try XCTUnwrap(match, "No card \(name)")
    }

    /// The card names in reading order.
    @MainActor private func order(_ app: XCUIApplication) -> [String] {
        var seen = Set<String>()
        return cards(app)
            .sorted { ($0.frame.minY.rounded(), $0.frame.minX) < ($1.frame.minY.rounded(), $1.frame.minX) }
            .map(\.label).filter { seen.insert($0).inserted }
    }

    /// The centre of the card named `name` as a point on the screen, read once, so a gesture on it starts at once
    /// instead of looking the card up again.
    @MainActor private func spot(_ name: String, in app: XCUIApplication) throws -> XCUICoordinate {
        let frame = try card(name, in: app).frame
        return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY))
    }

    /// Long-presses until the card's menu is up and lifts the finger, as a person opening the menu does.
    @MainActor private func openMenu(at spot: XCUICoordinate, in app: XCUIApplication, take: String? = nil) {
        if let take { mark("\(take) press") }
        spot.press(forDuration: 1.2)
        if let take { mark("\(take) lifted") }
        XCTAssertTrue(app.buttons["Copy"].firstMatch.waitForExistence(timeout: 5), "No menu")
    }

    /// Taps the large title, outside the menu, which closes it (a tap on the status bar does not).
    @MainActor private func closeMenu(_ app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.14)).tap()
        sleep(2)
    }

    @MainActor private func button(_ label: String, in app: XCUIApplication) -> XCUIElement {
        let button = app.buttons[label].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), "No \(label)")
        return button
    }

    /// How long a drag holds the card before it moves, REVAMP_LIFT (set as TEST_RUNNER_REVAMP_LIFT) or 0.5 s. On iOS 27.2
    /// a 0.6 s hold, GridDragUITests' own, opens the long-press menu in main before the card moves (the menu shows for
    /// about 0.6 s with two frames held 430-480 ms); 0.5 s and 0.45 s lift the card straight into the drag in both trees.
    private var lift: TimeInterval { ProcessInfo.processInfo.environment["REVAMP_LIFT"].flatMap(Double.init) ?? 0.5 }

    /// Holds a card for `lift`, drags it slowly to `to`, holds a second there and lets go.
    @MainActor private func drag(from: XCUICoordinate, to: XCUICoordinate, take: String? = nil) {
        if let take { mark("\(take) press") }
        from.press(forDuration: lift, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 1.0)
        if let take { mark("\(take) released") }
        sleep(2)
    }

    /// T05 (the build before pinning): the long-press menu on Directions, Copy and Share in its top row, held.
    @MainActor func testMenuHeld() throws {
        let app = launch(.replies)
        openMenu(at: try spot("Booking", in: app), in: app)
        closeMenu(app)
        let rest = order(app)
        let directions = try spot("Directions", in: app)
        sleep(1)

        mark("take menu start")
        sleep(2)
        openMenu(at: directions, in: app, take: "menu")
        sleep(3)
        mark("take menu end")
        sleep(5)
        XCTAssertTrue(app.buttons["Share"].firstMatch.exists, "No Share in the menu")
        print("PIN IN MENU \(app.buttons["Pin"].firstMatch.exists)")
        shot("menu_open")

        closeMenu(app)
        XCTAssertEqual(order(app), rest, "The menu take changed the grid")
    }

    /// T06 (main): the same long-press, Pin from the menu's top row, the card in the Pinned group, the group folded.
    @MainActor func testPinAndFold() throws {
        let app = launch(.replies)
        // Off camera: Booking pinned, the group folded and opened, Booking unpinned, so the grid is as seeded and the
        // group opens unfolded whatever fold a run before left behind.
        openMenu(at: try spot("Booking", in: app), in: app)
        button("Pin", in: app).tap()
        sleep(2)
        let show = app.buttons["Show Pinned"].firstMatch
        if show.exists { show.tap(); sleep(1) }
        button("Hide Pinned", in: app).tap()
        sleep(1)
        button("Show Pinned", in: app).tap()
        sleep(1)
        openMenu(at: try spot("Booking", in: app), in: app)
        button("Unpin", in: app).tap()
        sleep(2)
        XCTAssertFalse(app.staticTexts["Pinned"].exists, "The Pinned group stays after the warm-up")
        let directions = try spot("Directions", in: app)
        sleep(1)

        mark("take pin start")
        sleep(2)
        openMenu(at: directions, in: app, take: "pin")
        sleep(1)
        let pin = button("Pin", in: app)
        mark("pin tap pin")
        pin.tap()
        mark("pin tapped pin")
        XCTAssertTrue(app.staticTexts["Pinned"].waitForExistence(timeout: 5), "No Pinned group after Pin")
        sleep(2)
        let fold = button("Hide Pinned", in: app)
        mark("pin tap fold")
        fold.tap()
        mark("pin tapped fold")
        sleep(3)
        mark("take pin end")
        sleep(5)
        shot("pin_folded")

        // Leave the group open and nothing pinned for the next run.
        button("Show Pinned", in: app).tap()
        sleep(1)
        openMenu(at: try spot("Directions", in: app), in: app)
        button("Unpin", in: app).tap()
        sleep(1)
    }

    /// T07 (the build before drag): Bank Account held and dragged two cards down; it is carried as a system drag item,
    /// no card moves, and on release the grid is as it was.
    @MainActor func testDragTwoDown() throws {
        throw XCTSkip("Films the build before drag reordering; since 2.0 a dragged card reorders the grid (testDragThreePlaces)")
        let app = launch(.promo)
        let rest = order(app)
        drag(from: try spot("Home Address", in: app), to: try spot("Signature", in: app))
        XCTAssertEqual(order(app), rest, "The warm-up drag changed the grid")
        let from = try spot("Bank Account", in: app), to = try spot("Work Email", in: app)
        sleep(1)

        mark("take drag start")
        sleep(2)
        drag(from: from, to: to, take: "drag")
        mark("take drag end")
        sleep(5)
        shot("dragold_after")
        XCTAssertEqual(order(app), rest, "The old drag changed the grid")
    }

    /// T08 (main): Bank Account dragged three places with the cards between sliding out of its way.
    @MainActor func testDragThreePlaces() throws {
        let app = launch(.promo)
        let rest = order(app)
        let from = try spot("Bank Account", in: app), to = try spot("Deploy", in: app)
        drag(from: from, to: to)
        drag(from: to, to: from)
        XCTAssertEqual(order(app), rest, "The warm-up drags did not put the grid back")
        sleep(1)

        mark("take drag start")
        sleep(2)
        drag(from: from, to: to, take: "drag")
        mark("take drag end")
        sleep(5)
        shot("dragnew_after")
        var expected = rest
        expected.insert(expected.remove(at: 0), at: 3)
        let now = order(app)
        let shown = min(now.count, expected.count)
        XCTAssertEqual(Array(now.prefix(shown)), Array(expected.prefix(shown)), "Bank Account did not land three places on")
    }
}
