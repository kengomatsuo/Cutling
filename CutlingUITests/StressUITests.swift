//
//  StressUITests.swift
//  CutlingUITests
//
//  Walks every iOS surface that draws a cutling with the stress seed (-STRESS_TEST, StressSeedData.swift): the grid and
//  list a page at a time, select and reorder modes, and the editors of the cases that break layouts. One screenshot a
//  state in $STRESS_SHOTS as <surface>_<tag>.png. Environment: STRESS_TAG (light or dark, set by the caller),
//  STRESS_MAX=1 seeds up to the store's caps.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class StressUITests: XCTestCase {

    private let environment = ProcessInfo.processInfo.environment
    private var tag: String { environment["STRESS_TAG"] ?? "light" }

    override func setUpWithError() throws {
        continueAfterFailure = true
        MainActor.assumeIsolated { dismissesSystemPrompts() }
    }

    override func tearDown() {
        XCUIDevice.shared.appearance = .light
    }

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        if let dir = environment["STRESS_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name)_\(tag).png"))
        }
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-STRESS_TEST", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        if environment["STRESS_MAX"] == "1" { app.launchArguments += ["-STRESS_MAX"] }
        for argument in (environment["STRESS_ARGS"] ?? "").split(separator: " ") { app.launchArguments.append(String(argument)) }
        XCUIDevice.shared.appearance = tag == "dark" ? .dark : .light
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 120), "No cards")
        sleep(2)
        return app
    }

    /// The grid or list from the top, one screenshot a page.
    @MainActor
    private func pages(_ app: XCUIApplication, _ name: String, count: Int) {
        for page in 0..<count {
            shot("\(name)\(page)")
            app.swipeUp(velocity: .slow)
            sleep(1)
        }
    }

    @MainActor
    func testGridAndModes() {
        let app = launch()
        pages(app, "grid", count: Int(environment["STRESS_PAGES"] ?? "") ?? 10)
        // Select mode over the same content.
        let more = app.buttons["Select Cutlings"].firstMatch
        for _ in 0..<12 where !more.exists { app.swipeDown() }
        let menu = app.buttons.matching(NSPredicate(format: "label CONTAINS 'More' OR identifier == 'moreMenu'")).firstMatch
        if menu.exists && !more.exists { menu.tap() }
        if more.waitForExistence(timeout: 3) {
            more.tap()
            sleep(1)
            shot("select0")
            app.swipeUp(velocity: .slow)
            sleep(1)
            shot("select1")
        }
    }

    /// Opens the first card a search finds and photographs its editor.
    @MainActor
    private func editor(_ app: XCUIApplication, query: String, name: String) {
        let search = app.searchFields.firstMatch
        for _ in 0..<12 where !search.exists { app.swipeDown() }
        guard search.exists else { XCTFail("No search field"); return }
        clearSearch(app)
        search.tap()
        search.typeText(query)
        // The card the query names (a card's label is its name): the list can still show the unfiltered grid just after typing.
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard")
            .matching(NSPredicate(format: "label CONTAINS[c] %@", query)).firstMatch
        guard card.waitForExistence(timeout: 15) else { shot("editor_\(name)_nocard"); clearSearch(app); return }
        shot("results_\(name)")
        let edit = app.buttons.matching(NSPredicate(format: "identifier == 'editButton' OR label == 'Edit'")).firstMatch
        for _ in 0..<3 where !edit.exists {
            card.press(forDuration: 1.4)
            _ = edit.waitForExistence(timeout: 6)
        }
        if edit.exists {
            edit.tap()
            sleep(3)
            shot("editor_\(name)")
            // The text page, where one exists, is the full-screen editor.
            let row = app.descendants(matching: .any)["textPageRow"].firstMatch
            if row.exists { row.tap(); sleep(2); shot("textpage_\(name)"); app.buttons["Done"].firstMatch.tapIfExists(); sleep(1) }
            app.swipeUp(velocity: .slow)
            sleep(1)
            shot("editor2_\(name)")
            returnToGrid(app)
        } else {
            shot("editor_\(name)_noedit")
            app.tap()
        }
        clearSearch(app)
    }

    /// Back out of an editor (a pushed page or a sheet) until the grid's search field shows again.
    @MainActor
    private func returnToGrid(_ app: XCUIApplication) {
        let search = app.searchFields.firstMatch
        for _ in 0..<4 where !search.exists {
            let back = app.navigationBars.buttons.element(boundBy: 0)
            if back.exists { back.tap() } else { app.swipeDown(velocity: .fast) }
            sleep(1)
            if !search.exists { app.swipeDown() }
        }
    }

    /// Empties the search field with its own clear button, as a person does (the field may hold the last query).
    @MainActor
    private func clearSearch(_ app: XCUIApplication) {
        let clear = app.buttons["Clear text"].firstMatch
        if clear.exists { clear.tap() }
    }

    @MainActor
    func testTextEditors() {
        let app = launch()
        for (query, name) in [("Ten thousand", "long"), ("unbroken word", "word"), ("unbroken URL", "url"), ("Thousands of", "newlines"),
                              ("Zalgo", "zalgo"), ("override", "rtl"), ("Mixed bidi", "bidi"), ("ZWJ", "zwj"), ("Tibetan", "tibetan"),
                              ("Hundreds of blanks", "blanks"), ("Malformed", "malformed"), ("Rich markdown", "rich"), ("Code line", "code"),
                              ("Control", "control"), ("A very long name", "longname"), ("NoSpaces", "nospaces")] {
            editor(app, query: query, name: name)
        }
    }

    @MainActor
    func testImageEditors() {
        let app = launch()
        for (query, name) in [("1 by 20000", "tall1"), ("20000 by 1", "wide1"), ("Screenshot 1170", "screenshot"), ("Panorama", "panorama"),
                              ("Huge 12000", "huge"), ("Transparent", "transparent"), ("HEIC", "heic"), ("GIF", "gif"), ("Corrupt", "corrupt"),
                              ("Empty file", "empty"), ("missing", "missing"), ("1 by 1", "pixel")] {
            editor(app, query: query, name: name)
        }
    }

    @MainActor
    func testReorderAndRecentlyDeleted() {
        let app = launch()
        let sort = app.buttons["Sort"].firstMatch
        if sort.exists { sort.tap(); sleep(1); shot("sortmenu"); app.tap() }
        // Delete a few of the nastiest into Recently Deleted through the card menu, then open it.
        for query in ["Ten thousand", "unbroken word", "Zalgo", "Screenshot 1170", "Panorama", "Corrupt", "Hundreds of blanks"] {
            let search = app.searchFields.firstMatch
            for _ in 0..<12 where !search.exists { app.swipeDown() }
            clearSearch(app)
            search.tap(); search.typeText(query)
            let card = app.descendants(matching: .any)["cutlingCard"].firstMatch
            if card.waitForExistence(timeout: 8) {
                card.press(forDuration: 1.4)
                let delete = app.buttons["Delete"].firstMatch
                if delete.waitForExistence(timeout: 5) { delete.tap(); sleep(1) }
                let confirm = app.alerts.buttons["Delete"].firstMatch
                if confirm.exists { confirm.tap() }
            }
            clearSearch(app)
        }
        let deleted = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Recently Deleted'")).firstMatch
        if !deleted.exists { app.buttons["moreMenu"].firstMatch.tapIfExists() }
        if deleted.waitForExistence(timeout: 4) { deleted.tap(); sleep(2); shot("deleted0"); app.swipeUp(velocity: .slow); sleep(1); shot("deleted1") }
    }
}

private extension XCUIElement {
    func tapIfExists() { if exists { tap() } }
}
