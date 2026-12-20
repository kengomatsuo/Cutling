//
//  Release21ShotsUITests.swift
//  CutlingUITests
//
//  The 2.1 features walked and photographed on iPhone and iPad, one named shot per step, for judging by eye: the library at
//  rest (the regular-width sidebar on iPad), a folder made from +, a cutling moved into it, the folder opened in place and
//  from the sidebar, Choose Icon's Image and Apps sections, its small icon in the bar and its dictation mic, the library
//  search's mic, and the keyboard's folder key and the Back key inside it. Optional parts (the App Store's answer for Maps)
//  are shot as they come; a core part that is missing (folder card, sidebar, mic, folder key) fails with its name.
//  Each test launches the promo seed in English; an iPad is turned to landscape, where the split view shows its sidebar.
//  Shots go to $FORMAT_TEST_SHOTS as r21_<name>.png, and to the result bundle as attachments.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

@MainActor
final class Release21ShotsUITests: JourneyCase {
    override var shotPrefix: String { "r21" }

    private static let folderName = "Work"
    static let seed = ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en", "-hasSeenInteractiveTutorial", "YES",
                               "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES",
                               "-debugFreeLimit", "NO", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]

    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    // MARK: Places

    private func folderCard(_ page: Page, named name: String = folderName) -> XCUIElementSnapshot? {
        page.nodes.last { $0.identifier == "folderCard" && $0.label == name && $0.frame.width > 60 }
    }

    /// The folder open in place: its back button, and its name as the bar's title.
    private func folderIsOpen(_ page: Page, named name: String = folderName) -> Bool {
        page.has(id: "folderBackButton") && page.nodes.contains { $0.elementType == .navigationBar && $0.identifier == name && $0.frame.width > 0 }
    }

    private func sidebarShows(_ page: Page) -> Bool { page.has(id: "sidebarCutlings") && page.has(id: "sidebarRecentlyDeleted") }

    // MARK: Steps shared by the tests

    /// The seeded library, landscape on an iPad.
    @discardableResult
    private func launch() -> Page {
        app = XCUIApplication()
        app.launchArguments += Self.seed
        app.launch()
        if isPad { XCUIDevice.shared.orientation = .landscapeLeft }
        return until("the seeded cards", timeout: 90) { $0.cards.count >= 4 }
    }

    /// + > New Folder, named Work: its card stands in the grid under the Folders header.
    private func makeFolder(shooting: Bool) -> Page {
        tapWhenStill("the + button") { $0.button(id: "addCutlingButton") }
        if shooting {
            until("the + menu's New Folder") { page in page.button { $0.identifier == "newFolder" || $0.label == "New Folder" } != nil }
            shot("02a-add-menu")
        }
        tapMenuLine({ $0.identifier == "newFolder" || $0.label == "New Folder" }, "New Folder")
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "New Folder asked for no name (no text field in its alert)")
        field.tap()
        field.typeText(Self.folderName)
        if shooting { shot("02b-new-folder-name") }
        let done = app.alerts.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5), "New Folder's alert has no Done")
        done.tap()
        let page = until("the \(Self.folderName) folder card (folderCard) in the grid", timeout: 15) { self.folderCard($0) != nil }
        guard let card = folderCard(page) else { return page }
        // The grid's Folders header, above the card and in the grid's column (on an iPad the sidebar has a Folders section too).
        let header = page.nodes.contains { $0.elementType == .staticText && $0.label == "Folders" && $0.frame.width > 0
            && $0.frame.maxY <= card.frame.minY + 1 && $0.frame.minX >= card.frame.minX - 40 }
        XCTAssertTrue(header, "No Folders header above the \(Self.folderName) folder card")
        return page
    }

    /// The first cutling's menu > Move to Folder > Work; returns the cutling's name once its card has left the library's top.
    private func moveFirstCutling(shooting: Bool) -> String {
        var page = settled()
        page = until("a cutling card") { !$0.cards.isEmpty }
        let card = page.cards[0]
        press(card.frame, 1.2)
        if wait(timeout: 4, { $0.button(label: "Move to Folder") != nil }) == nil {
            note("the card's menu did not open on the first press; pressing again")
            press(settled().cards[0].frame, 1.2)
        }
        if shooting {
            until("the card's menu") { $0.button(label: "Move to Folder") != nil }
            shot("03a-card-menu")
        }
        tapMenuLine("Move to Folder")
        let row: @MainActor (XCUIElementSnapshot) -> Bool = { $0.identifier == "moveToFolderRow" && $0.label.hasPrefix(Self.folderName) }
        let sheet = until("the Move to Folder sheet's \(Self.folderName) row") { $0.button(row) != nil }
        if let target = sheet.button(row) { untilStill(target, "the Move to Folder sheet") }
        if shooting { shot("03b-move-sheet") }
        if let target = sheet.button(row) { tap(target) }
        until("\(card.label) gone from the library's top") { page in
            page.button(row) == nil && !page.names.contains(card.label) && self.folderCard(page) != nil
        }
        return card.label
    }

    // MARK: 1 to 5: the library, folders and the sidebar

    func testLibraryAndFolders() throws {
        started = Date()
        var moved = ""

        step("1 the library at rest") {
            launch()
            var page = settled()
            if isPad, !sidebarShows(page) {
                note("no sidebar in landscape; showing it with the split view's toggle")
                if let toggle = page.button({ $0.identifier == "ToggleSidebar" || $0.label == "Show Sidebar" }) { tap(toggle) }
                page = wait(timeout: 6, { self.sidebarShows($0) }) ?? read()
            }
            shot("01-library-rest")
            if isPad {
                XCTAssertTrue(sidebarShows(page), "iPad: no sidebar listing Cutlings and Recently Deleted (sidebarCutlings, sidebarRecentlyDeleted)")
            }
        }

        step("2 New Folder from +") {
            _ = makeFolder(shooting: true)
            shot("02c-folder-card")
            if isPad {
                until("the sidebar's \(Self.folderName) row (sidebarFolder)") { page in
                    page.nodes.contains { $0.identifier == "sidebarFolder" && $0.label == Self.folderName && $0.frame.width > 0 }
                }
                shot("02d-sidebar-with-folder")
            }
        }

        step("3 a cutling moved to Work") {
            moved = moveFirstCutling(shooting: true)
            settled()
            shot("03c-library-without-moved")
        }

        step("3d Move to Folder > New Folder asks for a name and puts the cutling in it") {
            let card = settled().cards[0]
            press(card.frame, 1.2)
            tapMenuLine("Move to Folder")
            tapWhenStill("the sheet's New Folder") { $0.button(label: "New Folder") }
            let field = app.alerts.textFields.firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: 10), "New Folder in the Move sheet asked for no name")
            field.typeText("Travel")
            app.alerts.buttons["Done"].firstMatch.tap()
            until("Travel holding the cutling") { page in
                self.folderCard(page, named: "Travel")?.value as? String == "1 Cutling" && !page.names.contains(card.label)
            }
            shot("03d-moved-to-new-folder")
        }

        step("4 Work opened in place, and back") {
            guard let card = folderCard(settled()) else { return XCTFail("No \(Self.folderName) folder card to open") }
            tap(card.frame)
            let open = until("\(Self.folderName) open with its title and back button (folderBackButton)") { self.folderIsOpen($0) }
            XCTAssertTrue(open.names.contains(moved), "\(moved) is not inside \(Self.folderName): \(open.names)")
            settled()
            shot("04a-folder-open")
            tapWhenStill("the folder's back button") { $0.button(id: "folderBackButton") }
            until("the library's top with the \(Self.folderName) card") { !$0.has(id: "folderBackButton") && self.folderCard($0) != nil }
            settled()
            shot("04b-folder-back")
        }

        step("5 Work from the iPad's sidebar") {
            guard isPad else { return note("iPhone: no sidebar where the width is compact; step 5 is iPad only") }
            let page = until("the sidebar's \(Self.folderName) row (sidebarFolder)") { page in
                page.nodes.contains { $0.identifier == "sidebarFolder" && $0.label == Self.folderName && $0.frame.width > 0 }
            }
            if let row = page.nodes.last(where: { $0.identifier == "sidebarFolder" && $0.label == Self.folderName && $0.frame.width > 0 }) {
                tap(row.frame)
            }
            until("\(Self.folderName) open from the sidebar") { self.folderIsOpen($0) }
            settled()
            shot("05a-sidebar-folder-open")
            if let cutlings = read().frame(id: "sidebarCutlings") { tap(cutlings) }
            until("the library's top from the sidebar's Cutlings") { !$0.has(id: "folderBackButton") && self.folderCard($0) != nil }
            settled()
            shot("05b-sidebar-cutlings")
        }
    }

    // MARK: 6: Choose Icon

    /// Drags the sheet's content up a little at a time until `ok` holds.
    private func scrollSheet(tries: Int = 8, until ok: @MainActor (Page) -> Bool) -> Page? {
        for _ in 0..<tries {
            let page = settled()
            if ok(page) { return page }
            let x = page.size.width / 2, from = page.size.height * 0.72
            point(x, from).press(forDuration: 0.05, thenDragTo: point(x, from - 200), withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        let page = settled()
        return ok(page) ? page : nil
    }

    private func wholeOnScreen(_ frame: CGRect?, _ page: Page) -> Bool {
        guard let frame else { return false }
        return frame.minY > 90 && frame.maxY < page.size.height - 60
    }

    func testChooseIcon() throws {
        started = Date()

        step("6a the editor's Choose Icon at rest") {
            launch()
            let page = settled()
            press(page.cards[0].frame, 1.2)
            tapMenuLine({ $0.identifier == "editButton" }, "Edit")
            let row = app.buttons["chooseIconRow"].firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 10), "No Choose Icon row (chooseIconRow) in the editor")
            if !row.isHittable { app.swipeUp() }
            row.tap()
            until("Choose Icon's Search Symbols (iconSearch)") { $0.has(id: "iconSearch") }
            settled()
            shot("06a-icon-rest")
        }

        step("6b the Image section's Choose Photo") {
            if scrollSheet(until: { self.wholeOnScreen($0.frame(id: "iconChoosePhoto"), $0) }) == nil {
                note("Choose Photo (iconChoosePhoto) did not come whole onto the screen")
            }
            shot("06b-icon-image")
        }

        step("6c the Apps section, at rest and searching Maps") {
            let apps: @MainActor (Page) -> Bool = { page in
                page.nodes.contains { $0.elementType == .staticText && $0.label == "Apps" && self.wholeOnScreen($0.frame, page) }
            }
            if scrollSheet(until: apps) == nil { note("the Apps title did not come onto the screen") }
            shot("06c-icon-apps")
            let field = until("Search Symbols") { $0.frame(id: "iconSearch") != nil }
            if let frame = field.frame(id: "iconSearch") { tap(frame) }
            app.typeText("Maps")
            // The App Store answers, finds nothing, or cannot be reached offline: shot whichever shows within 10 s.
            let answered = wait(timeout: 10) { page in
                page.hasText(containing: "App Store can") || page.hasText("No apps found")
                    || page.nodes.contains { $0.elementType == .image && $0.label.localizedCaseInsensitiveContains("Maps") }
            }
            if answered == nil { note("no App Store answer for Maps within 10 s; shot as it stands") }
            shot("06d-icon-apps-maps")
            if let cancel = read().frame(id: "iconSearchCancel") { tap(cancel) }
            // Image stands above the symbols only while nothing is searched (the x fades out but keeps its place in the test's tree).
            until("the search ended") { $0.hasText("Image") }
        }

        step("6e scrolled, the small icon in the bar") {
            let page = settled()
            let x = page.size.width / 2, from = page.size.height * 0.75
            point(x, from).press(forDuration: 0.05, thenDragTo: point(x, from - 450), withVelocity: .slow, thenHoldForDuration: 0.3)
            settled()
            shot("06e-icon-scrolled-bar")
        }

        step("6f the mic in Search Symbols") {
            for _ in 0..<4 {
                let page = read()
                if wholeOnScreen(page.frame(id: "iconSearch"), page) { break }
                let x = page.size.width / 2, from = page.size.height * 0.35
                point(x, from).press(forDuration: 0.05, thenDragTo: point(x, from + 350), withVelocity: .fast, thenHoldForDuration: 0.2)
                settled()
            }
            let mic = wait(timeout: 6) { $0.has(id: "searchDictation") }
            shot("06f-icon-search-mic")
            if mic == nil {
                XCTFail("No dictation mic (searchDictation) in Choose Icon's Search Symbols field: SearchDictation.canListen may be false on this simulator")
            }
        }
    }

    // MARK: 7: the library search's mic

    func testLibrarySearchMic() throws {
        started = Date()
        step("7 the library search's mic in the bar") {
            launch()
            for _ in 0..<3 {
                // The closed iPhone Duo keeps the search as a button in its side column.
                let page = until("the library's search") { $0.searchField != nil || $0.button(label: "Search") != nil }
                if let field = page.searchField ?? page.button(label: "Search") { tap(field) }
                if wait(timeout: 5, { $0.has(id: "searchDictation") }) != nil { break }
            }
            let mic = wait(timeout: 5) { $0.has(id: "searchDictation") }
            settled()
            shot("07a-search-mic")
            guard mic != nil else {
                return XCTFail("No dictation mic (searchDictation) in the library's search field: SearchDictation.canListen may be false on this simulator")
            }
            app.typeText("meeting")
            until("search results for meeting, the clear button in the mic's place") { !$0.has(id: "searchDictation") && !$0.cards.isEmpty }
            settled()
            shot("07b-search-typed-mic")
        }

        step("7c one tap opens a card while the search has the cursor, a search typed or not") {
            for typed in [true, false] {
                if !typed {
                    tapWhenStill("the search's Clear text") { $0.button(label: "Clear text") }
                    until("the cards back, the search still open") { $0.cards.count >= 4 }
                }
                let page = settled()
                guard let card = page.cards.first(where: { $0.frame.minY > 20 && $0.frame.maxY < page.size.height * 0.5 }) else {
                    return XCTFail("No whole card above the keyboard")
                }
                tap(card.frame)
                let editor = wait(timeout: 6) { $0.has(id: "detailView") }
                shot(typed ? "07c-tap-result" : "07d-tap-empty-search")
                guard editor != nil else { XCTFail("One tap on \(card.label) did not open it (search typed: \(typed))"); continue }
                if let back = until("the editor's back button", { $0.backButton != nil }).backButton { untilStill(back, "the editor"); tap(back) }
                until("the search again after the editor") { !$0.has(id: "detailView") && !$0.cards.isEmpty }
            }
        }
    }

    /// The mic pressed, both questions allowed: it listens and stops again, or (no microphone here) goes back to rest. Either way the app stands.
    func testDictationPressed() throws {
        started = Date()
        step("7e the mic asks, listens and stops") {
            launch()
            // The closed iPhone Duo opens its field from a button.
            if !settled().has(id: "searchDictation") { tapWhenStill("the search's button") { $0.button(label: "Search") } }
            tapWhenStill("the search's mic") { $0.frame(id: "searchDictation") }
            let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            for _ in 0..<2 {
                let allow = springboard.alerts.buttons.matching(NSPredicate(format: "label IN {'Allow', 'OK'}")).firstMatch
                guard allow.waitForExistence(timeout: 6) else { break }
                shot("07e-permission")
                allow.tap()
            }
            let listening = wait(timeout: 12) { $0.button(label: "Stop Dictation") != nil }
            shot("07f-listening")
            note(listening == nil ? "the mic did not listen on this simulator" : "the mic listens")
            if let stop = listening?.button(label: "Stop Dictation") { tap(stop) }
            until("the mic at rest") { $0.button(label: "Dictate") != nil }
            XCTAssertEqual(app.state, .runningForeground, "Cutling left the screen after the mic was pressed")
            XCTAssertFalse(app.alerts["Allow Dictation"].exists, "Allowed, and Cutling still asks to allow dictation")
        }
    }

    // MARK: 8: the keyboard's folder key

    func testKeyboardFolderKey() throws {
        started = Date()
        var moved = ""

        step("8a a Work folder with a cutling in it") {
            launch()
            _ = makeFolder(shooting: false)
            moved = moveFirstCutling(shooting: false)
        }

        step("8b the Cutling keyboard in the Try It field") {
            _ = openKeyboardTestField(in: app)
            if cutlingKeys(in: app) == nil { switchToCutlingKeyboard(in: app) }
            XCTAssertTrue(cutlingKeyboardIsUp(in: app), "The Cutling keyboard did not come up in the Try It field")
        }

        let folderKey: @MainActor () -> CGRect? = { [unowned self] in
            self.cutlingKeys(in: self.app)?.first { $0.label == Self.folderName || $0.label.hasPrefix(Self.folderName + ",") }?.frame
        }
        let backKey: @MainActor () -> CGRect? = { [unowned self] in
            self.cutlingKeys(in: self.app)?.first { $0.label == "Back" || $0.label.hasPrefix("Back,") }?.frame
        }

        step("8c the Work folder key") {
            var key = folderKey()
            let end = Date().addingTimeInterval(15)
            while key == nil, Date() < end { key = folderKey() }
            settled()
            shot("08a-keyboard-folder-key")
            guard let key else {
                return XCTFail("No \(Self.folderName) folder key on the Cutling keyboard; keys: \(cutlingKeys(in: app)?.map(\.label).prefix(16) ?? [])")
            }
            screenPoint(key.midX, key.midY, in: app).tap()
        }

        step("8d Work opened, the Back key first") {
            var back = backKey()
            let end = Date().addingTimeInterval(10)
            while back == nil, Date() < end { back = backKey() }
            settled()
            shot("08b-keyboard-folder-open")
            guard let back else {
                return XCTFail("No Back key after opening \(Self.folderName) on the keyboard; keys: \(cutlingKeys(in: app)?.map(\.label).prefix(16) ?? [])")
            }
            if let inside = cutlingKeyFrame(moved, in: app) {
                XCTAssertTrue(back.minY < inside.minY - 1 || (abs(back.minY - inside.minY) <= 1 && back.minX < inside.minX),
                              "The Back key \(back.integral) is not before \(moved) \(inside.integral) in the open folder")
            } else {
                XCTFail("\(moved) is not on the keyboard inside \(Self.folderName)")
            }
            screenPoint(back.midX, back.midY, in: app).tap()
            let returned = Date().addingTimeInterval(10)
            while folderKey() == nil, Date() < returned {}
            shot("08c-keyboard-folder-back")
        }
    }
}
