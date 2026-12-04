//
//  ShortcutsTeachingUITests.swift
//  CutlingUITests
//
//  REL-66: the Shortcuts page and its Action Button guide, reached by the taps a person makes, the Siri tip under
//  Paste from Clipboard, and the banner when Add from Clipboard has nothing to save. Launch arguments (DEBUG):
//  -SHORTCUTS_MOCK idle|ran|missing, -ACTION_BUTTON yes|no, -SIRI_TIP save, -SIRI_TIP_STANDIN YES.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class ShortcutsTeachingUITests: SetupMockTestCase {
    @MainActor private func open(_ extra: [String] = [], dark: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-hasSeenInteractiveTutorial", "YES", "-SNAPSHOT_MODE", "-SNAPSHOT_DARK", dark ? "YES" : "NO"] + extra
        app.launch()
        return app
    }

    private func element(_ id: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @MainActor private func scrollTo(_ el: XCUIElement, in app: XCUIApplication) {
        var n = 0
        while !el.isHittable && n < 8 { app.swipeUp(); n += 1 }
    }

    /// Library, Keyboard settings, the Shortcuts row.
    @MainActor private func openPage(_ app: XCUIApplication, tag: String) {
        let kb = element("keyboardToolbarButton", in: app)
        XCTAssertTrue(kb.waitForExistence(timeout: 30))
        kb.tap()
        // Settings is a lazy list: the row joins the tree once scrolled to.
        let row = element("shortcutsRow", in: app)
        var tries = 0
        while !row.waitForExistence(timeout: 2) && tries < 8 { app.swipeUp(); tries += 1 }
        XCTAssertTrue(row.exists, "No Shortcuts row")
        scrollTo(row, in: app)
        shot("\(tag)_settings")
        row.tap()
        XCTAssertTrue(element("shortcutsPage", in: app).waitForExistence(timeout: 10), "Shortcuts page did not open")
        sleep(1)
    }

    @MainActor private func walkPage(dark: Bool, mock: String, actionButton: Bool = UIDevice.current.userInterfaceIdiom == .phone) {
        let tag = (dark ? "dark" : "light") + "_" + mock
        let app = open(["-SHORTCUTS_MOCK", mock, "-ACTION_BUTTON", actionButton ? "yes" : "no"], dark: dark)
        openPage(app, tag: tag)
        shot("\(tag)_page_top")
        let state = element("shortcutHeroState", in: app)
        XCTAssertTrue(state.exists)
        XCTAssertEqual(element("actionButtonSetUp", in: app).exists, actionButton)
        app.swipeUp(); shot("\(tag)_page_mid")
        app.swipeUp(); app.swipeUp(); shot("\(tag)_page_end")
        if mock == "missing" { XCTAssertTrue(app.staticTexts["Get Shortcuts"].exists || app.links["Get Shortcuts"].exists) }
        if mock == "idle", actionButton {
            // Back up only until the row is in reach: a swipe down at the top of a sheet closes the sheet.
            let setUp = element("actionButtonSetUp", in: app)
            for _ in 0..<4 where !setUp.isHittable { app.swipeDown(velocity: .slow) }
            XCTAssertTrue(setUp.waitForExistence(timeout: 5))
            scrollTo(setUp, in: app)
            setUp.tap()
            XCTAssertTrue(element("actionButtonGuide", in: app).waitForExistence(timeout: 10), "Guide did not open")
            sleep(1); shot("\(tag)_guide")
            element("actionButtonGuideDone", in: app).tap()
            XCTAssertTrue(element("shortcutsPage", in: app).waitForExistence(timeout: 5), "Done did not return to the page")
            element("shortcutsDone", in: app).tap()
            XCTAssertTrue(element("shortcutsRow", in: app).waitForExistence(timeout: 5), "Done did not return to settings")
        }
    }

    @MainActor func testPageIdleLight() { walkPage(dark: false, mock: "idle") }
    @MainActor func testPageIdleDark() { walkPage(dark: true, mock: "idle") }
    @MainActor func testPageRanLight() { walkPage(dark: false, mock: "ran") }
    @MainActor func testPageMissingLight() { walkPage(dark: false, mock: "missing") }
    @MainActor func testPageNoActionButton() { walkPage(dark: false, mock: "idle", actionButton: false) }

    @MainActor func testGuideRanState() {
        let app = open(["-SHORTCUTS_MOCK", "ran", "-ACTION_BUTTON", "yes"])
        openPage(app, tag: "guideran")
        let setUp = element("actionButtonSetUp", in: app)
        scrollTo(setUp, in: app)
        setUp.tap()
        XCTAssertTrue(element("actionButtonGuide", in: app).waitForExistence(timeout: 10))
        sleep(1); shot("guide_ran")
    }

    /// The stand-in (DEBUG `-SIRI_TIP_STANDIN`) is a plain view of a tip's height: the simulators' iOS never draws Apple's tip
    /// (17.2 registers no App Shortcut for the build, 27.2 has no Siri language), so what Cutling does around a drawn tip is
    /// proved with it and Apple's own drawing only on a device.
    private let caption = "Or swipe down on the Home Screen and type Cutling."

    @MainActor func testSiriTipSlotAppearsInNewEditor() {
        let app = open(["-SIRI_TIP", "save", "-SIRI_TIP_STANDIN", "YES"])
        let add = element("addCutlingButton", in: app)
        XCTAssertTrue(add.waitForExistence(timeout: 30))
        add.tap()
        app.buttons["newTextCutling"].firstMatch.tap()
        XCTAssertTrue(element("saveSiriTip", in: app).waitForExistence(timeout: 10), "No tip")
        sleep(1); shot("tip_save")
    }

    /// Pasting by hand raises the tip; before the paste there is none.
    @MainActor func testTipAppearsOnPaste() {
        UIPasteboard.general.string = "Code 4815, then push twice"
        let app = open(["-siriTipSessions.save", "0", "-siriTipDismissed.save", "NO", "-showSiriTips", "YES", "-SIRI_TIP_STANDIN", "YES"])
        let add = element("addCutlingButton", in: app)
        XCTAssertTrue(add.waitForExistence(timeout: 30))
        add.tap()
        app.buttons["newTextCutling"].firstMatch.tap()
        let paste = app.buttons["Paste from Clipboard"].firstMatch
        XCTAssertTrue(paste.waitForExistence(timeout: 10))
        XCTAssertFalse(element("saveSiriTip", in: app).exists, "Tip before the paste")
        paste.tap()
        XCTAssertTrue(element("saveSiriTip", in: app).waitForExistence(timeout: 10), "No tip after the paste")
        XCTAssertTrue(app.staticTexts[caption].waitForExistence(timeout: 5), "No caption under a tip that has height")
        sleep(1); shot("tip_after_paste")
    }

    /// REL-66: with Apple's own SiriTipView, which these simulators' iOS leaves empty, the caption is not drawn either; where
    /// a device draws the tip, the caption is there. Either way the caption shows exactly when the tip has height.
    @MainActor func testCaptionNeverUnderNoTip() {
        UIPasteboard.general.string = "Code 4815, then push twice"
        let app = open(["-siriTipSessions.save", "0", "-siriTipDismissed.save", "NO", "-showSiriTips", "YES"])
        let add = element("addCutlingButton", in: app)
        XCTAssertTrue(add.waitForExistence(timeout: 30))
        add.tap()
        app.buttons["newTextCutling"].firstMatch.tap()
        let paste = app.buttons["Paste from Clipboard"].firstMatch
        XCTAssertTrue(paste.waitForExistence(timeout: 10))
        paste.tap()
        XCTAssertTrue(app.staticTexts["26 / 10,000"].waitForExistence(timeout: 10), "The paste did not land")
        sleep(3)
        let tip = element("saveSiriTip", in: app)
        let tipDrawn = tip.exists && tip.frame.height > 0
        shot("caption_vs_tip")
        XCTAssertEqual(app.staticTexts[caption].exists, tipDrawn,
                       "Caption \(app.staticTexts[caption].exists ? "shown" : "hidden") with a tip of height \(tip.exists ? tip.frame.height : 0)")
    }
}
