//
//  GridStatesUITests.swift
//  CutlingUITests
//
//  Every state of the main grid, shot in light and dark so a rebuild of the grid can be set beside the build before it
//  (ASG276): rest, scrolled with the large title collapsed, a card held with its menu open, a copy's confirmation,
//  the Pinned group open and folded, Select mode empty and with two cards selected, a search with results and with
//  none, and the empty store. Shots go to $FORMAT_TEST_SHOTS, named by state and look.
//
//    scripts/ui-test.sh GridStatesUITests
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class GridStatesUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    private var look = "light"

    private func shot(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "\(name)_\(look)"
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? screenshot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name)_\(look).png"))
        }
    }

    @MainActor private func launch(seeded: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += seeded ? ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en"] : ["-UITEST"]
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        if seeded {
            XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
        }
        sleep(2)
        return app
    }

    /// The cards on screen, in reading order, whatever element type the grid gives them: the elements whose identifier
    /// starts with cutlingCard and that are card-sized (their icon, name and ••• button carry the plain identifier and are small).
    @MainActor private func cards(_ app: XCUIApplication) -> [XCUIElement] {
        var seen = Set<String>()
        return app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'cutlingCard'")).allElementsBoundByIndex
            .filter { $0.frame.width > 120 && $0.frame.height > 100 && $0.frame.minY > 0 && seen.insert("\($0.frame)").inserted }
            .sorted { ($0.frame.minY.rounded(), $0.frame.minX) < ($1.frame.minY.rounded(), $1.frame.minX) }
    }

    @MainActor private func card(_ index: Int, in app: XCUIApplication) -> XCUIElement { cards(app)[index] }

    /// The frames of what the grid draws, for the build-against-build table: FRAME <look> <state> <what> x y w h.
    @MainActor private func frames(_ state: String, in app: XCUIApplication) {
        for (i, element) in cards(app).enumerated() {
            let f = element.frame
            print("FRAME \(look) \(state) card\(i) \(f.minX) \(f.minY) \(f.width) \(f.height) \(element.label)")
        }
        for name in ["Pinned", "Cutlings"] {
            let header = app.staticTexts[name].firstMatch
            if header.exists { let f = header.frame; print("FRAME \(look) \(state) header-\(name) \(f.minX) \(f.minY) \(f.width) \(f.height)") }
        }
    }

    @MainActor private func menuAction(_ name: String, onCard index: Int, in app: XCUIApplication) {
        card(index, in: app).press(forDuration: 1.2)
        let button = app.buttons[name].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5), "No \(name) in the menu")
        button.tap()
        sleep(2)
    }

    @MainActor private func closeSelect(_ app: XCUIApplication) {
        for name in ["Close", "Cancel", "xmark"] where app.buttons[name].firstMatch.exists {
            app.buttons[name].firstMatch.tap()
            return
        }
    }

    @MainActor private func walk(dark: Bool) {
        XCUIDevice.shared.appearance = dark ? .dark : .light
        look = dark ? "dark" : "light"
        var app = launch()
        shot("01_rest")
        frames("rest", in: app)

        // A copy shows its confirmation on the card.
        card(0, in: app).tap()
        usleep(500_000)
        shot("02_copied")
        sleep(2)

        // A held card, and its menu.
        card(2, in: app).press(forDuration: 1.2)
        _ = app.buttons["Duplicate"].firstMatch.waitForExistence(timeout: 5)
        sleep(1)
        shot("03_menu")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.17)).tap()
        sleep(1)

        // The More menu.
        app.buttons["More options"].firstMatch.tap()
        sleep(1)
        shot("04_more_menu")
        app.buttons["Select Cutlings"].firstMatch.tap()
        sleep(1)
        shot("05_select_empty")
        card(1, in: app).tap()
        card(4, in: app).tap()
        sleep(1)
        shot("06_select_two")
        closeSelect(app)
        sleep(1)

        // Scrolled: the large title collapses.
        app.swipeUp()
        sleep(1)
        shot("07_scrolled")
        frames("scrolled", in: app)
        app.swipeUp()
        sleep(1)
        shot("08_scrolled_end")
        app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast)
        sleep(1)

        // The Pinned group, open and folded.
        menuAction("Pin", onCard: 2, in: app)
        shot("09_pinned_one")
        menuAction("Pin", onCard: 5, in: app)
        shot("10_pinned_two")
        frames("pinned", in: app)
        let hide = app.buttons["Hide Pinned"].firstMatch
        if hide.waitForExistence(timeout: 5) {
            hide.tap(); sleep(1)
            shot("11_pinned_folded")
            frames("folded", in: app)
            app.buttons["Show Pinned"].firstMatch.tap(); sleep(1)
        }

        // Search with results and with none.
        let field = app.searchFields.firstMatch
        field.tap()
        field.typeText("e")
        sleep(1)
        shot("12_search")
        field.typeText("zzzzzz")
        sleep(1)
        shot("13_search_none")
        app.terminate()

        // Nothing stored.
        app = launch(seeded: false)
        shot("14_empty")
        app.terminate()
    }

    /// Select mode by tap and by the two-finger slide across a row of cards.
    @MainActor func testSelectBySlide() throws {
        let app = launch()
        app.buttons["More options"].firstMatch.tap()
        app.buttons["Select Cutlings"].firstMatch.tap()
        sleep(1)
        let all = cards(app)
        let first = all[0].frame, last = all[min(4, all.count - 1)].frame
        let y = first.midY
        print("SLIDE from \(first.midX) to \(last.midX) at \(y)")
        let ok = TwoFingerSlide.slide(from: CGPoint(x: first.midX, y: y - 20), to: CGPoint(x: last.midX, y: y - 20))
        print("SLIDE synthesized=\(ok)")
        sleep(1)
        shot("slide_after")
        let selected = cards(app).enumerated().filter { $0.element.isSelected }.map(\.offset)
        print("SLIDE selected cards \(selected)")
        XCTAssertGreaterThanOrEqual(selected.count, 3, "The two-finger slide selected \(selected.count) cards")
        // A tap on a selected card deselects it.
        cards(app)[1].tap()
        sleep(1)
        print("SLIDE after tap \(cards(app).enumerated().filter { $0.element.isSelected }.map(\.offset))")
        shot("slide_tap_deselect")
    }

    @MainActor func testStatesLight() throws { walk(dark: false) }
    @MainActor func testStatesDark() throws { walk(dark: true) }
}
