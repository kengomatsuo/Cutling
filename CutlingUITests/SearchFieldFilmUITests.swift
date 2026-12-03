//
//  SearchFieldFilmUITests.swift
//  CutlingUITests
//
//  Films Choose Icon's search field in Shortcuts and then in Cutling doing the same things, for scripts/film-shots.sh's
//  screenshot burst: the field pressed (the end-search x appears beside it), a letter typed (the clear button appears in
//  the field), the clear button tapped, then the x. Each move prints "MARK <epoch> <who> <move>" so the frames line up.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class SearchFieldFilmUITests: XCTestCase {

    override func setUpWithError() throws { continueAfterFailure = false }

    private func mark(_ label: String) { print("MARK \(Date().timeIntervalSince1970) \(label)") }

    private func film(_ app: XCUIApplication, _ who: String, field: XCUIElement) {
        sleep(2)
        print("FILM \(who) rest field \(field.frame)")
        mark("\(who) press"); field.tap(); sleep(2)
        // The end-search x: the button level with the field, right of it (found by place, whatever each app names it).
        let f = field.frame
        let endFrame = (try? app.snapshot()).map { root -> CGRect? in
            var found: CGRect?
            func visit(_ n: XCUIElementSnapshot) {
                if n.elementType == .button, abs(n.frame.midY - f.midY) < 12, n.frame.minX >= f.maxX - 2, n.frame.width < 70 { found = n.frame }
                n.children.forEach(visit)
            }
            visit(root); return found
        } ?? nil
        print("FILM \(who) field \(f) end \(String(describing: endFrame))")
        mark("\(who) type"); field.typeText("s"); sleep(2)
        let clear = app.buttons.matching(NSPredicate(format: "label IN {'Clear text', 'Clear'}")).firstMatch
        if clear.exists { mark("\(who) clear"); clear.tap(); sleep(2) }
        if let e = endFrame {
            mark("\(who) end")
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: e.midX, dy: e.midY)).tap(); sleep(2)
        }
        mark("\(who) done")
    }

    func testAShortcuts() throws {
        let app = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        app.launch()
        sleep(3)
        let tile = app.collectionViews.firstMatch.cells.allElementsBoundByIndex.first { $0.frame.width > 150 && !$0.frame.isEmpty }
        guard let tile else { throw XCTSkip("No tile in the Shortcuts library") }
        tile.press(forDuration: 1.2)
        let choose = app.buttons["Choose Icon"].firstMatch
        XCTAssertTrue(choose.waitForExistence(timeout: 5), "No Choose Icon in Shortcuts' tile menu")
        choose.tap()
        let field = app.descendants(matching: .any).matching(NSPredicate(format: "placeholderValue == 'Search Symbols'")).firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "No Search Symbols field")
        film(app, "shortcuts", field: field)
    }

    func testBCutling() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en", "-hasSeenInteractiveTutorial", "YES",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 60), "No cards")
        sleep(2)
        // The launch's More options tip takes the first touch as its dismissal: closed first.
        let tipClose = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if tipClose.waitForExistence(timeout: 3) { tipClose.tap(); sleep(1) }
        card.press(forDuration: 1.2)
        // Choose Icon from the card's menu, or from the editor's Choose Icon row when the menu shows it under Edit only.
        let choose = app.buttons["Choose Icon"].firstMatch
        if choose.waitForExistence(timeout: 5) { choose.tap() } else {
            let edit = app.buttons.matching(NSPredicate(format: "identifier == 'editButton' OR label == 'Edit'")).firstMatch
            XCTAssertTrue(edit.waitForExistence(timeout: 5), "No Choose Icon or Edit in the card's menu")
            edit.tap()
            let row = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Choose Icon'")).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 5), "No Choose Icon row in the editor")
            row.tap()
        }
        let field = app.descendants(matching: .any)["iconSearch"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "No Search Symbols field")
        film(app, "cutling", field: field)
    }
}
