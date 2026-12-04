//
//  CardProofFilmUITests.swift
//  CutlingUITests
//
//  The card's copy button and its editor zoom filmed beside what they are held against: the play button on a tile of
//  Apple's Shortcuts and the zoom of a tile into its editor (REL-3, 17, 18, 21). A film for the proof sheets, not part
//  of the journeys. MARK lines (wall clock, label) map to times in the job's run.mp4; the recording holds a frame for
//  every change of the screen, so each press, check and zoom is read frame by frame from it.
//
//    scripts/ui-test.sh CardProofFilmUITests
//
//  Running a shortcut needs the simulator's Siri services (`simslim enable <udid> siri` on the queue's slim seats).
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class CardProofFilmUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = true
        // An earlier film can leave the seat on its side; both apps are filmed upright.
        XCUIDevice.shared.orientation = .portrait
    }

    private func mark(_ what: String) { print("MARK \(Date().timeIntervalSince1970.formatted(.number.precision(.fractionLength(6)).grouping(.never).locale(Locale(identifier: "en_US_POSIX")))) \(what)") }

    /// Where a tile or card is, in points, so the sheets' scripts find its button in the recording.
    private func markFrame(_ name: String, _ f: CGRect) {
        mark("\(name) frame " + [f.minX, f.minY, f.width, f.height].map { (v: CGFloat) in Double(v) }.map { $0.formatted(.number.precision(.fractionLength(1)).grouping(.never).locale(Locale(identifier: "en_US_POSIX"))) }.joined(separator: " "))
    }

    /// A point of the screen. Every tile and card is found in one read of the screen (`Page`) and pressed by its place:
    /// asking each element for its frame costs a round trip apiece, minutes on a loaded Mac.
    @MainActor private func point(_ app: XCUIApplication, _ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
    }

    /// The round button in a tile's or a card's top right corner: its centre is 30 pt in from the top and the right edge
    /// in both apps (a 29 pt circle whose edge is 15.5 to 16 pt from each).
    @MainActor private func cornerButton(_ app: XCUIApplication, of frame: CGRect) -> XCUICoordinate {
        point(app, frame.maxX - 30, frame.minY + 30)
    }

    /// The tile's or card's name, clear of its button: a tap there opens the editor in both apps.
    @MainActor private func nameArea(_ app: XCUIApplication, of frame: CGRect) -> XCUICoordinate {
        point(app, frame.minX + frame.width * 0.3, frame.minY + frame.height * 0.75)
    }

    // MARK: - Shortcuts

    /// Shortcuts' library tiles in reading order (the tree lists each cell twice, so they are told apart by frame).
    @MainActor private func tiles(_ app: XCUIApplication) -> [CGRect] {
        guard let tree = try? app.snapshot() else { return [] }
        var seen = Set<String>()
        return Page(tree).nodes
            .filter { $0.elementType == .cell && $0.frame.width > 120 && $0.frame.height > 80 && $0.frame.height < 200 && seen.insert("\($0.frame)").inserted }
            .map(\.frame)
            .sorted { ($0.minY.rounded(), $0.minX) < ($1.minY.rounded(), $1.minX) }
    }

    @MainActor private func closeEditor(_ app: XCUIApplication) {
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 3) { done.tap() } else if app.navigationBars.buttons.firstMatch.exists { app.navigationBars.buttons.firstMatch.tap() }
        sleep(2)
    }

    /// An alert Shortcuts shows instead of running (an empty shortcut, or no Siri services): closed, and said so.
    @MainActor private func closeAlert(_ app: XCUIApplication, after what: String) -> Bool {
        let alert = app.alerts.firstMatch
        guard alert.waitForExistence(timeout: 3) else { return false }
        mark("shortcuts alert after \(what): \(alert.label) | \(alert.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: " | "))")
        shot("s_alert_\(what)")
        alert.buttons.firstMatch.tap()
        sleep(1)
        return true
    }

    /// A new shortcut holding one action, Wait (one second), which runs long enough to show the ring and ends in a check.
    @MainActor private func makeWaitShortcut(_ app: XCUIApplication) {
        let plus = app.buttons.matching(NSPredicate(format: "identifier == 'main.button.newshortcut' OR label IN {'New Shortcut', 'Add', 'Create Shortcut'}")).firstMatch
        guard plus.waitForExistence(timeout: 5) else { mark("no + in Shortcuts"); shot("s_make_no_plus"); return }
        plus.tap()
        sleep(3)
        let search = app.searchFields.firstMatch.exists ? app.searchFields.firstMatch
            : app.textFields.matching(NSPredicate(format: "placeholderValue CONTAINS[c] 'Search' OR label CONTAINS[c] 'Search'")).firstMatch
        guard search.waitForExistence(timeout: 5) else {
            mark("no action search in the new shortcut"); shot("s_make_no_search"); print(app.debugDescription.prefix(6000)); closeEditor(app); return
        }
        search.tap()
        sleep(1)
        search.typeText("Wait")
        sleep(3)
        shot("s_make_search")
        let row = app.cells.containing(NSPredicate(format: "label ==[c] 'Wait'")).firstMatch
        let text = app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Wait'")).firstMatch
        let button = app.buttons.matching(NSPredicate(format: "label ==[c] 'Wait'")).firstMatch
        if button.exists { button.tap() } else if row.exists { row.tap() } else if text.waitForExistence(timeout: 3) { text.tap() } else {
            mark("no Wait action in the results"); print(app.debugDescription.prefix(6000))
        }
        sleep(2)
        shot("s_make_added")
        closeEditor(app)
        // A search left open keeps the editor from closing with the first Done.
        if app.buttons["Done"].firstMatch.exists || app.buttons["Cancel"].firstMatch.exists { closeEditor(app) }
        shot("s_make_library")
    }

    /// Shortcuts' play button on a tile: held a quarter of a second and let go, then tapped, each followed by its run and
    /// check (the reference for the copy button's press, colours and confirmation).
    @MainActor func testA_ShortcutsPlayButton() throws {
        let app = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        app.launch()
        sleep(4)
        var list = tiles(app)
        if list.isEmpty { makeWaitShortcut(app); list = tiles(app) }
        guard !list.isEmpty else { shot("s_no_tiles"); print(app.debugDescription.prefix(6000)); throw XCTSkip("No tile in the Shortcuts library") }
        shot("s_rest")
        markFrame("s tile", list[0])

        mark("s tap 0")
        cornerButton(app, of: list[0]).tap()
        if closeAlert(app, after: "tap0") {
            // The first tile cannot run (it is empty): a Wait shortcut is made, which is then the first tile.
            makeWaitShortcut(app)
            list = tiles(app)
            guard !list.isEmpty else { throw XCTSkip("No tile after making a shortcut") }
            shot("s_rest")
            markFrame("s tile", list[0])
        } else {
            sleep(5)
        }

        mark("s hold")
        cornerButton(app, of: list[0]).press(forDuration: 0.25)
        mark("s hold lifted")
        _ = closeAlert(app, after: "hold")
        sleep(5)
        shot("s_after_hold")

        mark("s tap")
        cornerButton(app, of: list[0]).tap()
        mark("s tap done")
        _ = closeAlert(app, after: "tap")
        sleep(5)
        shot("s_after_tap")

        mark("s tap 2")
        cornerButton(app, of: list[0]).tap()
        _ = closeAlert(app, after: "tap2")
        sleep(5)
        mark("s end")
    }

    /// Apple's zoom from a tile into its editor and back, twice (the reference for the card-to-editor zoom).
    @MainActor func testB_ShortcutsZoom() throws {
        // The iPad's Shortcuts shows its library beside the open shortcut, so a tile opens in that column with no zoom.
        if UIDevice.current.userInterfaceIdiom == .pad { throw XCTSkip("Shortcuts on iPad opens a shortcut in its detail column, without a zoom") }
        let app = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        app.launch()
        sleep(4)
        let list = tiles(app)
        guard !list.isEmpty else { throw XCTSkip("No tile in the Shortcuts library") }
        markFrame("s tile", list[0])
        for round in 1...2 {
            mark("s open tap \(round)")
            // The tile's own name opens its editor (its play button runs it).
            nameArea(app, of: list[0]).tap()
            mark("s open tapped \(round)")
            sleep(3)
            if round == 1 { shot("s_zoom_editor") }
            mark("s close tap \(round)")
            let done = app.buttons["Done"].firstMatch
            if done.waitForExistence(timeout: 3) { done.tap() } else { app.navigationBars.buttons.firstMatch.tap() }
            mark("s close tapped \(round)")
            sleep(3)
        }
        shot("s_zoom_closed")
    }

    // MARK: - Cutling

    @MainActor private func launchCutling() -> (XCUIApplication, CGRect) {
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en", "-hasSeenInteractiveTutorial", "YES",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 60), "No cards")
        sleep(2)
        // A tip can pop up over the grid a moment after launch, and a press then only closes it: close it first.
        let tipClose = app.buttons.matching(NSPredicate(format: "label IN {'Close', 'Dismiss'} OR identifier == 'xmark'")).firstMatch
        if tipClose.waitForExistence(timeout: 3) { tipClose.tap(); sleep(1) }
        // The first card in reading order, from one read of the screen. The card's parts are one element whose frame can
        // be its 44 pt copy button (filmed on iOS 27.2: the open tap then copied), so the card is the grid cell that holds
        // the first copy button.
        let page = (try? app.snapshot()).map(Page.init)
        let buttons = (page?.nodes ?? [])
            .filter { ($0.identifier == "copyButton" || $0.label == "Copy") && $0.frame.width > 0 && $0.frame.width < 60 }
            .map(\.frame)
            .sorted { ($0.minY.rounded(), $0.minX) < ($1.minY.rounded(), $1.minX) }
        let cell = buttons.first.flatMap { button in
            page?.nodes.first { $0.elementType == .cell && $0.frame.width > 120 && $0.frame.height > 100
                && $0.frame.contains(CGPoint(x: button.midX, y: button.midY)) }?.frame
        }
        let first = page?.cards.first?.frame ?? cell ?? card.frame
        return (app, first)
    }

    /// The card's copy button: held a quarter of a second and let go, then tapped, each followed by its check; then held
    /// until the card's menu opens.
    @MainActor func testC_CutlingCopyButton() throws {
        let (app, card) = launchCutling()
        shot("c_rest")
        markFrame("c card", card)

        mark("c hold")
        cornerButton(app, of: card).press(forDuration: 0.25)
        mark("c hold lifted")
        sleep(4)
        shot("c_after_hold")

        mark("c tap")
        cornerButton(app, of: card).tap()
        mark("c tap done")
        usleep(900_000)
        shot("c_check")
        sleep(4)

        mark("c tap 2")
        cornerButton(app, of: card).tap()
        sleep(4)

        // A long hold that starts on the button lifts the card and opens its menu, and copies nothing.
        mark("c long hold")
        cornerButton(app, of: card).press(forDuration: 1.2)
        let rename = app.buttons["Rename"].firstMatch
        XCTAssertTrue(rename.waitForExistence(timeout: 8), "A long hold on the copy button did not open the card's menu")
        sleep(1)
        shot("c_menu_from_button")
        // A tap on the dimmed ground closes the menu.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)).tap()
        sleep(2)
        mark("c end")
    }

    /// The card's editor zooming out of the card and back, twice, then back once more after the icon was changed in the
    /// editor: the zoom must carry the card with its new icon.
    @MainActor func testD_CutlingZoom() throws {
        let (app, card) = launchCutling()
        let back = app.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label == 'Back' OR label == 'Cutlings'")).firstMatch
        markFrame("c card", card)
        for round in 1...2 {
            mark("c open tap \(round)")
            // The card's name, clear of its copy button, as the tile's name is tapped in Shortcuts.
            nameArea(app, of: card).tap()
            mark("c open tapped \(round)")
            XCTAssertTrue(app.otherElements["detailView"].waitForExistence(timeout: 5) || app.collectionViews["detailView"].waitForExistence(timeout: 2), "No editor")
            sleep(3)
            if round == 1 { shot("c_zoom_editor") }
            mark("c close tap \(round)")
            XCTAssertTrue(back.waitForExistence(timeout: 3), "No back button in the editor")
            back.tap()
            mark("c close tapped \(round)")
            sleep(3)
        }
        shot("c_zoom_closed")

        // A new symbol chosen in the editor: the closing zoom must land on the card with it.
        nameArea(app, of: card).tap()
        sleep(3)
        let iconRow = app.buttons["chooseIconRow"]
        XCTAssertTrue(iconRow.waitForExistence(timeout: 5), "No Choose Icon row in the editor")
        iconRow.tap()
        sleep(2)
        let search = app.descendants(matching: .any)["iconSearch"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5), "No search field in Choose Icon")
        search.tap()
        search.typeText("heart\n")  // Search closes the keyboard, so the sheet stops moving before the tap
        sleep(1)
        let heart = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'heart'")).firstMatch
        XCTAssertTrue(heart.waitForExistence(timeout: 3), "No heart in the search results")
        heart.tap()
        sleep(1)
        app.buttons["iconPickerClose"].tap()
        sleep(2)
        shot("c_editor_heart")
        mark("c close after icon change")
        XCTAssertTrue(back.waitForExistence(timeout: 3), "No back button in the editor")
        back.tap()
        mark("c closed after icon change")
        sleep(3)
        shot("c_grid_heart")
    }
}
