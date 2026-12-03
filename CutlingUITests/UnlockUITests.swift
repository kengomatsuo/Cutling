//
//  UnlockUITests.swift
//  CutlingUITests
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

/// A free copy with its 5 cutlings full tries to add a 6th: the unlock screen opens, Unlock buys (the debug demo
/// store, no Apple sheet), and the 6th cutling then saves. Recorded by scripts/ui-test.sh as the unlock preview.
final class UnlockUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? XCUIScreen.main.screenshot().pngRepresentation
                .write(to: URL(fileURLWithPath: dir).appendingPathComponent("unlock_\(name).png"))
        }
    }

    @MainActor
    private func openNewTextCutling(_ app: XCUIApplication) {
        let add = app.buttons["Add cutling"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 30), "No + button")
        // The More options tip can sit over the toolbar a moment after launch, and a tap on + then only closes it.
        let tipClose = app.buttons.matching(NSPredicate(format: "label IN {'Close', 'Dismiss'} OR identifier == 'xmark'")).firstMatch
        if tipClose.waitForExistence(timeout: 3) { tipClose.tap(); sleep(1) }
        add.tap()
        let text = app.descendants(matching: .any)["Text Cutling"].firstMatch
        if text.waitForExistence(timeout: 5) { text.tap() }
    }

    /// The unlock sheet opening with every animation ten times slower (`-SlowAnimations`), so run.mp4 holds the slide's
    /// in-between frames even when the recorder drops some.
    @MainActor
    func testSheetSlidesIn() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UNLOCK_TEST", "-UnlockAsNewUser", "-UnlockDemoStore",
                                "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES", "-SlowAnimations"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
        sleep(2)
        openNewTextCutling(app)
        XCTAssertTrue(app.buttons["unlockButton"].firstMatch.waitForExistence(timeout: 30), "The 6th cutling did not open the unlock screen")
        sleep(3)
        shot("slow_open")
    }

    /// The celebration stopped at instants after t0 (debug build, `-UnlockFreezeMs`), one launch each, for comparing with
    /// the design's contact sheet. `TEST_RUNNER_UNLOCK_FRAMES=-1,0,840` picks the instants (-1: before t0, the button in
    /// flight) and `TEST_RUNNER_UNLOCK_ARGS` adds launch arguments (`-UnlockReduceMotion`, a Dynamic Type size, a language).
    @MainActor
    func testCelebrationFrames() throws {
        let env = ProcessInfo.processInfo.environment
        let frames = (env["UNLOCK_FRAMES"] ?? "-1,0,120,360,600,840,1200,1440,2200").split(separator: ",").map(String.init)
        let extra = (env["UNLOCK_ARGS"] ?? "").split(separator: " ").map(String.init)
        let tag = env["UNLOCK_TAG"] ?? "frame"
        for ms in frames {
            let app = XCUIApplication()
            app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UNLOCK_TEST", "-UnlockAsNewUser", "-UnlockDemoStore",
                                    "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES", "-UnlockFreezeMs", ms] + extra
            app.launch()
            XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
            openNewTextCutling(app)
            let unlock = app.buttons["unlockButton"].firstMatch
            XCTAssertTrue(unlock.waitForExistence(timeout: 10), "The 6th cutling did not open the unlock screen")
            sleep(1)
            unlock.tap()
            sleep(3) // the demo purchase takes 1 s, then the 250 ms beat
            shot("\(tag)_\(ms)")
            let title = app.staticTexts["unlockDoneTitle"].firstMatch
            let thanks = app.staticTexts["Thank you for supporting Cutling."].firstMatch
            // Before t0 the done words are hidden from accessibility, so only elements that exist report a frame.
            func at(_ e: XCUIElement) -> String { e.exists ? "\(e.frame)" : "hidden" }
            NSLog("UNLOCKFRAME %@ button=%@ title=%@ subtitle=%@ close=%@", ms, at(unlock), at(title), at(thanks), at(app.buttons["notNowButton"].firstMatch))
            app.terminate()
        }
    }

    /// The unlock sheet in each language of `TEST_RUNNER_UNLOCK_LOCALES` (comma-separated locale folders, such as ja,de,ar):
    /// the ask, then the end of the moment, one launch per language, for checking every locale's strings on the real sheet.
    /// Xcode Cloud allows one test 10 minutes, so the 76 locales run in six groups of 13.
    @MainActor func testLocaleSheets1() throws { try localeSheets(group: 0) }
    @MainActor func testLocaleSheets2() throws { try localeSheets(group: 1) }
    @MainActor func testLocaleSheets3() throws { try localeSheets(group: 2) }
    @MainActor func testLocaleSheets4() throws { try localeSheets(group: 3) }
    @MainActor func testLocaleSheets5() throws { try localeSheets(group: 4) }
    @MainActor func testLocaleSheets6() throws { try localeSheets(group: 5) }

    @MainActor
    private func localeSheets(group: Int) throws {
        // Every locale folder Cutling ships, unless TEST_RUNNER_UNLOCK_LOCALES names a few (the Proof workflow runs them all).
        let all = "ar-SA,ar,bg,bn-BD,bn,ca,cs,da,de-DE,de,el,en-AU,en-CA,en-GB,en-IN,en,es-ES,es-MX,es,et,fa,fi,fil,fr-CA,fr-FR,fr,gu-IN,gu,he,hi,hr,hu,id,it,ja,kn-IN,kn,ko,lt,lv,ml-IN,ml,mr-IN,mr,ms,nb,nl-NL,nl,or-IN,or,pa-IN,pa,pl,pt-BR,pt-PT,pt,ro,ru,sk,sl-SI,sl,sr,sv,sw,ta-IN,ta,te-IN,te,th,tr,uk,ur-PK,ur,vi,zh-Hans,zh-Hant"
        let every = (ProcessInfo.processInfo.environment["UNLOCK_LOCALES"] ?? all).split(separator: ",").map(String.init)
        let size = (every.count + 5) / 6
        let locales = Array(every.dropFirst(group * size).prefix(size))
        for locale in locales {
            let language = locale.replacingOccurrences(of: "_", with: "-")
            let app = XCUIApplication()
            app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UNLOCK_TEST", "-UnlockAsNewUser", "-UnlockDemoStore",
                                    "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES",
                                    "-AppleLanguages", "(\(language))", "-AppleLocale", language.replacingOccurrences(of: "-", with: "_")]
            app.launch()
            guard app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30) else {
                NSLog("UNLOCKLOCALE %@ no cards", locale); app.terminate(); continue
            }
            let add = app.buttons["addCutlingButton"].firstMatch
            guard add.waitForExistence(timeout: 10) else { NSLog("UNLOCKLOCALE %@ no + button", locale); app.terminate(); continue }
            add.tap()
            let text = app.descendants(matching: .any)["newTextCutling"].firstMatch
            if text.waitForExistence(timeout: 5) { text.tap() }
            let unlock = app.buttons["unlockButton"].firstMatch
            guard unlock.waitForExistence(timeout: 10) else { NSLog("UNLOCKLOCALE %@ no sheet", locale); shot("\(locale)_nosheet"); app.terminate(); continue }
            sleep(1)
            shot("\(locale)_ask")
            unlock.tap()
            _ = app.staticTexts["unlockDoneTitle"].waitForExistence(timeout: 15)
            sleep(3)
            shot("\(locale)_end")
            app.terminate()
        }
    }

    /// The moment and the sheet's slide-in measured with no accessibility query while they play (a query stalls the app's
    /// main thread), on a build's own simulator: `-UnlockFrameMeter` writes the frame gaps to /tmp, attached here.
    @MainActor
    func testCelebrationFrameMeter() throws {
        for path in ["/tmp/unlock-frames.json", "/tmp/unlock-slide.json"] { try? FileManager.default.removeItem(atPath: path) }
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UNLOCK_TEST", "-UnlockAsNewUser", "-UnlockDemoStore",
                                "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES", "-UnlockFrameMeter"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
        openNewTextCutling(app)
        sleep(3) // the slide-in plays and the meter writes, untouched
        let unlock = app.buttons["unlockButton"].firstMatch
        XCTAssertTrue(unlock.waitForExistence(timeout: 10), "The 6th cutling did not open the unlock screen")
        unlock.tap()
        sleep(6) // the moment plays untouched, then the meter writes
        for path in ["/tmp/unlock-slide.json", "/tmp/unlock-frames.json"] {
            let text = (try? String(contentsOfFile: path, encoding: .utf8)) ?? "missing"
            NSLog("UNLOCKMETER %@ %@", path, text)
            let attachment = XCTAttachment(string: text)
            attachment.name = (path as NSString).lastPathComponent
            attachment.lifetime = .keepAlways
            add(attachment)
        }
        shot("meter_end")
    }

    /// Plays the moment for real, unfrozen, with `TEST_RUNNER_UNLOCK_ARGS` as extra launch arguments (`-UnlockFrameMeter` writes
    /// /tmp/unlock-frames.json; `-UnlockReduceMotion`), and taps the sheet mid-moment when `TEST_RUNNER_UNLOCK_TAP_AT` (seconds
    /// after the tap on Unlock) is set, to check the jump to the end.
    @MainActor
    func testCelebrationPlays() throws {
        let env = ProcessInfo.processInfo.environment
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UNLOCK_TEST", "-UnlockAsNewUser", "-UnlockDemoStore",
                                "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"] + (env["UNLOCK_ARGS"] ?? "").split(separator: " ").map(String.init)
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
        openNewTextCutling(app)
        let unlock = app.buttons["unlockButton"].firstMatch
        XCTAssertTrue(unlock.waitForExistence(timeout: 10), "The 6th cutling did not open the unlock screen")
        sleep(1)
        unlock.tap()
        // UNLOCK_QUIET: no accessibility query while the moment plays, so the frame meter reads the app alone.
        if env["UNLOCK_QUIET"] != nil { sleep(5) }
        if let tapAt = env["UNLOCK_TAP_AT"].flatMap(Double.init) {
            Thread.sleep(forTimeInterval: tapAt)
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).tap()
            Thread.sleep(forTimeInterval: 0.6)
            shot("tapped")
        }
        XCTAssertTrue(app.staticTexts["unlockDoneTitle"].waitForExistence(timeout: 15), "No thank-you after buying")
        sleep(4)
        shot("played")
    }

    @MainActor
    func testSixthCutlingAsksToUnlockThenSaves() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UNLOCK_TEST", "-UnlockAsNewUser", "-UnlockDemoStore",
                                "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
        sleep(2)
        shot("01_five_free")

        openNewTextCutling(app)
        let unlock = app.buttons["unlockButton"].firstMatch
        XCTAssertTrue(unlock.waitForExistence(timeout: 10), "The 6th cutling did not open the unlock screen")
        sleep(5) // long enough to read in the preview film
        shot("02_unlock_screen")

        unlock.tap()
        XCTAssertTrue(app.staticTexts["unlockDoneTitle"].waitForExistence(timeout: 15), "No thank-you after buying")
        shot("03_unlocking")
        sleep(3) // the moment is 2.2 s
        shot("03_unlocked")
        unlock.tap() // Continue: from +, it opens the new cutling's editor
        XCTAssertTrue(unlock.waitForNonExistence(timeout: 10), "The unlock screen stayed after Continue")
        let name = app.textFields.matching(NSPredicate(format: "label != 'Search cutlings' AND placeholderValue != 'Search cutlings'")).firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 10), "The editor did not open after unlocking")
        name.tap()
        name.typeText("Wi-Fi password")
        // The text is written on its own page: the row opens it, Back returns to the form.
        let row = app.descendants(matching: .any)["textPageRow"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "No text row on the form")
        row.tap()
        let page = app.textViews["textPage"].firstMatch
        XCTAssertTrue(page.waitForExistence(timeout: 10), "The text page did not open")
        let tip = app.buttons["Continue"].firstMatch
        if tip.waitForExistence(timeout: 2) { tip.tap(); sleep(1) }
        page.tap()
        page.typeText("sunflower-garden-42")
        sleep(1)
        app.navigationBars.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label == 'New' OR label == 'Back'")).firstMatch.tap() // the Text page's Back, not the library's bar behind the sheet
        sleep(1)
        shot("04_sixth_cutling")
        let save = app.buttons.matching(NSPredicate(format: "label == 'Save' OR label == 'Done' OR identifier == 'saveButton'")).firstMatch
        if save.waitForExistence(timeout: 5) { save.tap() }
        sleep(3)
        shot("05_six_cutlings")
        // The card's identifier matches several elements per card, so the new card is checked by its own name.
        XCTAssertTrue(app.staticTexts["Wi-Fi password"].waitForExistence(timeout: 5), "The 6th cutling was not saved")
    }

    // MARK: - Every other way to add at the free limit (ASG249)

    @MainActor
    private func launchFree(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UNLOCK_TEST", "-UnlockAsNewUser", "-UnlockDemoStore",
                                "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"] + extra
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
        sleep(2)
        return app
    }

    /// Duplicate at 5 of 5 opens the unlock sheet with the copy waiting; unlocking saves the copy.
    @MainActor
    func testDuplicateAtTheLimitAsksThenSavesTheCopy() throws {
        let app = launchFree()
        // The identifier matches a few elements per card, so counts are compared with the count before Duplicate.
        let cards = app.descendants(matching: .any).matching(identifier: "cutlingCard")
        let before = cards.count
        app.descendants(matching: .any)["cutlingCard"].firstMatch.press(forDuration: 1.2)
        let duplicate = app.buttons["Duplicate"].firstMatch
        XCTAssertTrue(duplicate.waitForExistence(timeout: 10), "No Duplicate in the card menu")
        duplicate.tap()
        let unlock = app.buttons["unlockButton"].firstMatch
        XCTAssertTrue(unlock.waitForExistence(timeout: 10), "Duplicate at 5 of 5 did not open the unlock screen")
        XCTAssertEqual(cards.count, before, "The copy was saved before the person unlocked")
        unlock.tap()
        XCTAssertTrue(app.staticTexts["unlockDoneTitle"].waitForExistence(timeout: 15), "No thank-you after buying")
        sleep(3)
        unlock.tap() // Done
        XCTAssertTrue(unlock.waitForNonExistence(timeout: 10), "The unlock screen stayed after Done")
        sleep(1)
        XCTAssertGreaterThan(cards.count, before, "The copy was not saved after unlocking")
    }

    /// Closing the sheet after Duplicate saves nothing and leaves the original alone.
    @MainActor
    func testDuplicateAtTheLimitSavesNothingWhenTheSheetCloses() throws {
        let app = launchFree()
        let cards = app.descendants(matching: .any).matching(identifier: "cutlingCard")
        let before = cards.count
        app.descendants(matching: .any)["cutlingCard"].firstMatch.press(forDuration: 1.2)
        app.buttons["Duplicate"].firstMatch.tap()
        XCTAssertTrue(app.buttons["unlockButton"].firstMatch.waitForExistence(timeout: 10), "No unlock screen")
        app.buttons["notNowButton"].firstMatch.tap()
        XCTAssertTrue(app.buttons["unlockButton"].firstMatch.waitForNonExistence(timeout: 10), "The sheet stayed after Not Now")
        sleep(1)
        XCTAssertEqual(cards.count, before, "Closing the sheet saved the copy")
    }

    /// Recover from Recently Deleted at 5 of 5 opens the unlock sheet; unlocking restores the cutling.
    @MainActor
    func testRecoverFromRecentlyDeletedAtTheLimitAsksThenRestores() throws {
        let app = launchFree(["-UnlockWithDeleted"])
        let cards = app.descendants(matching: .any).matching(identifier: "cutlingCard")
        app.buttons["More options"].firstMatch.tap()
        app.buttons["Recently Deleted"].firstMatch.tap()
        let deleted = app.staticTexts["Gate code"].firstMatch
        XCTAssertTrue(deleted.waitForExistence(timeout: 10), "The deleted cutling is not listed")
        deleted.press(forDuration: 1.2)
        let recover = app.buttons["Recover"].firstMatch
        XCTAssertTrue(recover.waitForExistence(timeout: 10), "No Recover in the menu")
        recover.tap()
        let unlock = app.buttons["unlockButton"].firstMatch
        XCTAssertTrue(unlock.waitForExistence(timeout: 10), "Recover at 5 of 5 did not open the unlock screen")
        XCTAssertTrue(app.staticTexts["Gate code"].exists, "The cutling left Recently Deleted before the person unlocked")
        unlock.tap()
        XCTAssertTrue(app.staticTexts["unlockDoneTitle"].waitForExistence(timeout: 15), "No thank-you after buying")
        sleep(3)
        unlock.tap() // Done
        XCTAssertTrue(unlock.waitForNonExistence(timeout: 10), "The unlock screen stayed after Done")
        sleep(1)
        app.navigationBars.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label == 'New' OR label == 'Back'")).firstMatch.tap() // the Text page's Back, not the library's bar behind the sheet // back to the grid
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 10), "No grid")
        XCTAssertGreaterThanOrEqual(cards.count, 6, "The recovered cutling is not in the grid")
    }

    /// The starter "Try Me" is one of five on screen but does not count: with it and four of the person's own, + still
    /// opens the editor instead of the unlock screen.
    @MainActor
    func testTryMeDoesNotCountTowardTheFreeFive() throws {
        let app = launchFree(["-UnlockWithTryMe"])
        openNewTextCutling(app)
        let name = app.textFields.matching(NSPredicate(format: "label != 'Search cutlings' AND placeholderValue != 'Search cutlings'")).firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 10), "The editor did not open with Try Me and four of the person's own")
        XCTAssertFalse(app.buttons["unlockButton"].firstMatch.exists, "The unlock screen opened at 4 counted cutlings")
    }
}
