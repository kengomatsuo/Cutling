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
        SystemAlerts.dismiss()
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
        // Not one query over every element type: a snapshot of the whole tree crashed the app on iOS 17.2 (XCTAutomationSupport's
        // fault logging). The card is a Button at rest and another type in Select mode (round 2: this query found none there).
        let predicate = NSPredicate(format: "identifier BEGINSWITH 'cutlingCard'")
        let found = [app.buttons, app.cells, app.otherElements].flatMap { $0.matching(predicate).allElementsBoundByIndex }
        return found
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
        let first = all[0].frame, last = all[min(5, all.count - 1)].frame
        print("SLIDE from \(first.midX),\(first.midY) to \(last.midX),\(last.midY)")
        let ok = TwoFingerSlide.slide(from: CGPoint(x: first.midX, y: first.midY - 20), to: CGPoint(x: last.midX, y: last.midY - 20))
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

    /// The editor zooms out of the card's ••• button and back, and the grid keeps its scroll position.
    @MainActor func testEditorRoundTrip() throws {
        let app = launch()
        app.swipeUp()
        sleep(1)
        shot("zoom_0_scrolled")
        let before = cards(app).map { $0.frame }
        let target = cards(app)[2]
        print("ZOOM target \(target.label) \(target.frame)")
        let more = target.buttons["More"].firstMatch
        XCTAssertTrue(more.exists, "No ••• on the card")
        more.tap()
        usleep(150_000); shot("zoom_1_early")
        usleep(150_000); shot("zoom_2_mid")
        sleep(2)
        shot("zoom_3_editor")
        app.navigationBars.buttons.firstMatch.tap()
        usleep(150_000); shot("zoom_4_back_early")
        sleep(2)
        shot("zoom_5_back")
        let after = cards(app).map { $0.frame }
        print("ZOOM before \(before)")
        print("ZOOM after \(after)")
        XCTAssertEqual(before.count, after.count, "The grid shows other cards after the editor")
        for (a, b) in zip(before, after) {
            XCTAssertLessThanOrEqual(abs(a.minY - b.minY), 1, "The grid moved while the editor was open: \(a) then \(b)")
            XCTAssertLessThanOrEqual(abs(a.minX - b.minX), 1, "The grid moved sideways while the editor was open")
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

    /// Select mode with the drag-to-select tip showing above the cards (every tip is forced on).
    @MainActor func testSelectTip() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en", "-SHOW_ALL_TIPS",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        SystemAlerts.dismiss()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
        sleep(2)
        // The More tip's popover takes the first tap.
        app.buttons["More options"].firstMatch.tap()
        if !app.buttons["Select Cutlings"].firstMatch.waitForExistence(timeout: 2) { app.buttons["More options"].firstMatch.tap() }
        app.buttons["Select Cutlings"].firstMatch.tap()
        sleep(2)
        shot("tip_select")
        frames("tip_select", in: app)
        // Dismissed, the tip leaves no gap above the cards.
        let close = app.buttons["Close"].firstMatch
        if close.exists { close.tap(); sleep(2) }
        shot("tip_dismissed")
        frames("tip_dismissed", in: app)
    }

    /// Select two cards by tap, delete them from the bar's trash with its confirmation: the grid shows two fewer and Select ends.
    @MainActor func testSelectDelete() throws {
        let app = launch()
        let before = cards(app).map(\.label)
        app.buttons["More options"].firstMatch.tap()
        app.buttons["Select Cutlings"].firstMatch.tap()
        sleep(1)
        card(1, in: app).tap()
        card(3, in: app).tap()
        sleep(1)
        let trash = app.toolbars.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'delete' OR label CONTAINS[c] 'trash' OR identifier CONTAINS[c] 'trash'")).firstMatch
        XCTAssertTrue(trash.waitForExistence(timeout: 5), "No trash button in Select mode")
        trash.tap()
        sleep(1)
        shot("delete_confirm")
        let confirm = app.buttons["Delete"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "No confirmation")
        confirm.tap()
        sleep(3)
        shot("delete_after")
        let after = cards(app).map(\.label)
        print("DELETE before \(before) after \(after)")
        XCTAssertFalse(after.contains(before[1]) || after.contains(before[3]), "The selected cards are still there")
        XCTAssertTrue(app.buttons["More options"].firstMatch.exists, "Select mode did not end")
    }

    /// The stress seed (docs/stress-test.md): hostile names and pictures in the grid, a card dragged three places, and a
    /// two-finger slide across cards.
    @MainActor func testStressDragAndSelect() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-STRESS_TEST", "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        SystemAlerts.dismiss()
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'cutlingCard'")).firstMatch.waitForExistence(timeout: 120), "No cards")
        sleep(3)
        shot("stress_rest")
        frames("stress_rest", in: app)
        let before = cards(app).map(\.label)
        let from = cards(app)[0].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let to = cards(app)[3].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        from.press(forDuration: 0.6, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 1.0)
        sleep(2)
        shot("stress_dragged")
        let after = cards(app).map(\.label)
        print("STRESS drag before \(before.prefix(5)) after \(after.prefix(5))")
        XCTAssertNotEqual(before, after, "The drag moved nothing")
        app.buttons["More options"].firstMatch.tap()
        app.buttons["Select Cutlings"].firstMatch.tap()
        sleep(1)
        let all = cards(app)
        let a = all[0].frame, b = all[min(5, all.count - 1)].frame
        TwoFingerSlide.slide(from: CGPoint(x: a.midX, y: a.midY - 20), to: CGPoint(x: b.midX, y: b.midY - 20))
        sleep(1)
        let selected = cards(app).enumerated().filter { $0.element.isSelected }.map(\.offset)
        print("STRESS slide selected \(selected)")
        shot("stress_slide")
        XCTAssertGreaterThanOrEqual(selected.count, 3)
    }

    /// A search typed over the seeded grid, then cleared.
    @MainActor func testSearchTyping() throws {
        let app = launch()
        let field = app.searchFields.firstMatch
        field.tap()
        field.typeText("e")
        sleep(1)
        shot("search_e")
        print("SEARCH cards \(cards(app).count)")
        field.typeText("zzzzzz")
        sleep(1)
        shot("search_none")
    }

    @MainActor func testStatesLight() throws { walk(dark: false) }
    @MainActor func testStatesDark() throws { walk(dark: true) }
}
