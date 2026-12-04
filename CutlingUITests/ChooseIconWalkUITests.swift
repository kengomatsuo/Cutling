//
//  ChooseIconWalkUITests.swift
//  CutlingUITests
//
//  Shortcuts' Choose Icon and Cutling's, walked the same way for a page-by-page comparison: the sheet opened from a
//  tile's or card's menu, each page down to the end screenshotted with the section titles and symbol buttons it shows
//  printed in order (ICONWALK lines), then the search: the field tapped, a word typed, the results, and the field
//  cleared. Screenshots go to $FORMAT_TEST_SHOTS as shortcuts_NN_* and cutling_NN_*.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

@MainActor
final class ChooseIconWalkUITests: XCTestCase {
    private var count = 0

    override func setUp() async throws { continueAfterFailure = true }

    private func shot(_ name: String) {
        count += 1
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent(String(format: "%@_%02d.png", name, count)))
        }
        print(String(format: "MARK %.6f %@", Date().timeIntervalSince1970, name))
    }

    /// The section titles and symbol buttons on screen, top to bottom, left to right, read from one snapshot of the
    /// tree (a query per element took minutes a page). Returns the page's button labels, to tell when nothing moved.
    @discardableResult
    private func listPage(_ app: XCUIApplication, _ who: String, page: Int) -> String {
        guard let root = try? app.snapshot() else { return "" }
        let screen = root.frame
        var items: [(String, XCUIElementSnapshot)] = []
        func visit(_ node: XCUIElementSnapshot) {
            let f = node.frame
            // Section titles run the row's width, so only buttons are held to less than a row.
            if (node.elementType == .button && f.width < screen.width * 0.6 || node.elementType == .staticText || node.elementType == .other && !node.label.isEmpty),
               !f.isEmpty, f.minY >= 0, f.maxY <= screen.maxY {
                items.append((node.elementType == .button ? "B" : node.elementType == .staticText ? "T" : "O", node))
            }
            node.children.forEach(visit)
        }
        visit(root)
        items.sort { ($0.1.frame.minY.rounded(), $0.1.frame.minX) < ($1.1.frame.minY.rounded(), $1.1.frame.minX) }
        for (kind, node) in items {
            let f = node.frame
            print("ICONWALK \(who) page \(page) \(kind) id=\(node.identifier) label=\(node.label) frame=\(Int(f.minX)),\(Int(f.minY)),\(Int(f.width)),\(Int(f.height))")
        }
        return items.filter { $0.0 == "B" }.map { "\($0.1.label)@\(Int($0.1.frame.minY))" }.joined(separator: "|")
    }

    /// The page's buttons and where they sit, without printing: two alike mean the page has stopped moving.
    private func listQuiet(_ app: XCUIApplication) -> String {
        guard let root = try? app.snapshot() else { return "" }
        var parts: [String] = []
        func visit(_ n: XCUIElementSnapshot) { if n.elementType == .button { parts.append("\(n.label)@\(Int(n.frame.minY))") }; n.children.forEach(visit) }
        visit(root)
        return parts.joined(separator: "|")
    }

    /// Down the sheet a page at a time until nothing moves, then the search. Each page is read only once it has come to
    /// rest (two reads alike), and screenshotted at that moment, so titles, buttons and picture describe the same screen.
    private func walk(_ app: XCUIApplication, _ who: String, searchField: XCUIElement) {
        // The search first, at the top, as a person uses it (scrolling back up afterwards can pull the sheet away).
        searchField.tap()
        usleep(300_000)
        shot("\(who)_search_focus_early")
        sleep(1)
        shot("\(who)_search_focus")
        searchField.typeText("star")
        sleep(1)
        shot("\(who)_search_typed")
        listPage(app, "\(who)-search", page: 0)
        let clear = app.buttons.matching(NSPredicate(format: "label IN {'Clear text', 'Clear'}")).firstMatch
        if clear.exists { clear.tap(); sleep(1); shot("\(who)_search_cleared") }
        let cancel = app.buttons["Cancel"].firstMatch
        if cancel.exists { cancel.tap(); sleep(1); shot("\(who)_search_cancelled") }
        // The keyboard's Search key.
        searchField.tap()
        searchField.typeText("heart\n")
        sleep(1)
        shot("\(who)_search_submitted")
        // More words, to hold the two apps' answers side by side: a word's beginning, two words, a word neither names.
        for word in ["wal", "arrow up", "bike", "st"] {
            // The clear button ends the search in both apps; the keyboard is gone once it has settled.
            if clear.exists { clear.tap(); sleep(1) }
            if !app.keyboards.firstMatch.exists { searchField.tap(); sleep(1) }
            searchField.typeText(word)
            sleep(1)
            shot("\(who)_search_\(word.replacingOccurrences(of: " ", with: "-"))")
            listPage(app, "\(who)-search-\(word.replacingOccurrences(of: " ", with: "-"))", page: 0)
        }
        // Leave the field empty and the keyboard down before the pages: the round x beside the field ends a search in
        // both apps; the field's own clear button is the way only where no x shows.
        if cancel.exists { cancel.tap() } else if clear.exists { clear.tap() }
        sleep(1)
        if app.keyboards.firstMatch.exists { app.typeText("\n"); sleep(1) }
        var last = ""
        for page in 0..<60 {
            var now = listQuiet(app)
            for _ in 0..<6 { usleep(300_000); let again = listQuiet(app); if again == now { break }; now = again }
            if now == last { break }
            last = now
            shot("\(who)_page")
            listPage(app, who, page: page)
            app.swipeUp(velocity: .slow)
        }

    }

    func testAShortcutsChooseIcon() throws {
        let app = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        app.launch()
        sleep(3)
        let tile = app.collectionViews.firstMatch.cells.allElementsBoundByIndex.first { $0.frame.width > 150 && !$0.frame.isEmpty }
        guard let tile else { throw XCTSkip("No tile in the Shortcuts library") }
        tile.press(forDuration: 1.2)
        let choose = app.buttons["Choose Icon"].firstMatch
        XCTAssertTrue(choose.waitForExistence(timeout: 5), "No Choose Icon in Shortcuts' tile menu")
        choose.tap()
        sleep(2)
        // The sheet's own field, not the library's search bar behind it.
        let search = app.descendants(matching: .any).matching(NSPredicate(format: "placeholderValue == 'Search Symbols'")).firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5), "No Search Symbols field")
        walk(app, "shortcuts", searchField: search)
    }

    func testBCutlingChooseIcon() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en", "-hasSeenInteractiveTutorial", "YES",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 60), "No cards")
        sleep(2)
        card.press(forDuration: 1.2)
        let choose = app.buttons["Choose Icon"].firstMatch
        XCTAssertTrue(choose.waitForExistence(timeout: 5), "No Choose Icon in the card's menu")
        choose.tap()
        sleep(2)
        let search = app.descendants(matching: .any)["iconSearch"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5), "No Search Symbols field")
        walk(app, "cutling", searchField: search)
    }
}
