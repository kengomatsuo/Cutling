//
//  SearchFieldFilmUITests.swift
//  CutlingUITests
//
//  Films Choose Icon's search field in Shortcuts and then in Cutling doing the same things, for scripts/film-shots.sh's
//  screenshot burst: the field pressed (the end-search x appears beside it), a letter typed (the clear button appears in
//  the field), the clear button tapped, then the x. Each move prints "MARK <epoch> <who> <move>" so the frames line up.
//  Two more tests hold the icon's shrinking into the bar still at eight scroll positions in each app.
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

    private var count = 0

    private func shot(_ name: String) {
        count += 1
        let data = XCUIScreen.main.screenshot().pngRepresentation
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name)_\(count < 10 ? "0" : "")\(count).png"))
        }
        mark(name)
    }

    /// The icon shrinking into the bar as the content scrolls: the content dragged up a little at a time and held, a
    /// screenshot at each stop, where the icon has come to rest. (How it follows a moving scroll is in the recording of
    /// ChooseIconWalkUITests' first page swipe.)
    private func collapse(_ app: XCUIApplication, _ who: String, field: XCUIElement) {
        sleep(2)
        shot("\(who)_collapse_rest")
        let f = field.frame
        let window = app.coordinate(withNormalizedOffset: .zero)
        // A point in the card's margin left of the symbols, under the field: a drag that starts on a symbol scrolls nothing
        // in Shortcuts (filmed on iPad). The content moves under the point, the point stays.
        let x = f.minX - 8, y = min(f.maxY + 90, app.frame.maxY - 80)
        let from = window.withOffset(CGVector(dx: x, dy: y))
        for step in 1...8 {
            let to = window.withOffset(CGVector(dx: x, dy: y - 34))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.6)
            sleep(1)
            shot("\(who)_collapse_step\(step)")
        }
    }

    func testCShortcutsIconCollapse() throws {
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
        collapse(app, "shortcuts", field: field)
    }

    func testDCutlingIconCollapse() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en", "-hasSeenInteractiveTutorial", "YES",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 60), "No cards")
        sleep(2)
        let tipClose = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if tipClose.waitForExistence(timeout: 3) { tipClose.tap(); sleep(1) }
        card.press(forDuration: 1.2)
        let choose = app.buttons["Choose Icon"].firstMatch
        XCTAssertTrue(choose.waitForExistence(timeout: 5), "No Choose Icon in the card's menu")
        choose.tap()
        let field = app.descendants(matching: .any)["iconSearch"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "No Search Symbols field")
        collapse(app, "cutling", field: field)
    }

    /// Choose Icon over the editor, a sheet on a sheet, as a person opens it from a card's Edit: the icon at rest on its
    /// place under the close button, then shrinking into the bar; then a symbol of Cutling's own picked and the library
    /// card that shows it, which must draw it as the picker did.
    func testECutlingIconFromEditor() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en", "-hasSeenInteractiveTutorial", "YES",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 60), "No cards")
        sleep(2)
        let tipClose = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        if tipClose.waitForExistence(timeout: 3) { tipClose.tap(); sleep(1) }
        card.press(forDuration: 1.2)
        let edit = app.buttons.matching(NSPredicate(format: "identifier == 'editButton' OR label == 'Edit'")).firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 5), "No Edit in the card's menu")
        edit.tap()
        let row = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Choose Icon'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "No Choose Icon row in the editor")
        row.tap()
        let field = app.descendants(matching: .any)["iconSearch"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "No Search Symbols field")
        collapse(app, "editor", field: field)
        // Home, which the on-device naming gives in outline, is offered and saved filled; the card must draw it so.
        field.tap(); field.typeText("home"); sleep(2)
        shot("editor_search_home")
        let house = app.buttons["house.fill"].firstMatch
        XCTAssertTrue(house.waitForExistence(timeout: 3), "No Home symbol in the results")
        house.tap(); sleep(1)
        shot("editor_picked")
        app.buttons["iconPickerClose"].firstMatch.tap(); sleep(1)
        shot("editor_after_pick")
        // A pushed editor saves as it goes and goes back; a sheet editor has Save.
        let save = app.buttons.matching(NSPredicate(format: "label == 'Save' OR label == 'Done'")).firstMatch
        if save.waitForExistence(timeout: 2) { save.tap() } else { app.navigationBars.buttons.firstMatch.tap() }
        sleep(2)
        shot("editor_library_card")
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
