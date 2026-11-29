//
//  AppleFeedbackClipsUITests.swift
//  CutlingUITests
//
//  The three screen clips for the Feedback Assistant drafts in docs/aso/apple-feedback/ (card ASG269): what a custom
//  keyboard can and cannot do today. Each test is one clip; scripts/ui-test.sh records the run and the test prints
//  CLIP-MARK lines with wall-clock times, so the clip is cut from run.mp4 between its start and end marks.
//    testClip01ImageCopyPaste: Full Access on; the image key shows "Copied", then Paste in the field inserts the image.
//    testClip02NoFullAccess: Full Access off; the same key shows "Full Access Required" and nothing is inserted.
//    testClip05OpenApp: Full Access off; the keyboard's links into its app, and whether the app opens.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import UIKit
import XCTest

@MainActor
final class AppleFeedbackClipsUITests: XCTestCase {
    private let cutling = XCUIApplication(bundleIdentifier: "com.matsuokengo.Cutling")
    private let messages = XCUIApplication(bundleIdentifier: "com.apple.MobileSMS")
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let imageKey = "Size chart"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func mark(_ text: String) {
        print("CLIP-MARK \(text) \(Date().timeIntervalSince1970)")
    }

    private func shot(_ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("clips_\(name).png"))
    }

    // MARK: - Setup, off camera

    /// Seeds the store with the size-chart image cutling.
    private func seed() {
        // The simulator's pasteboard is shared with the runner: empty it, so a Paste in a clip can only be what the key copied.
        UIPasteboard.general.items = []
        cutling.launchArguments = ["-SNAPSHOT_MODE", "-PROMO_EVERY", "-PROMO_LANG", "en", "-hasSeenInteractiveTutorial", "YES"]
        cutling.launch()
        let card = cutling.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 30), "Seeded cards did not appear")
        sleep(2)
        cutling.terminate()
    }

    /// Sets Allow Full Access for Cutling's keyboard through Settings.
    private func setFullAccess(_ on: Bool) {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.terminate()
        settings.launch()
        // Settings reopens on the page it was left on: back out to the list.
        let general = settings.cells.staticTexts["General"].firstMatch
        for _ in 0..<6 where !general.waitForExistence(timeout: 3) {
            let back = settings.navigationBars.buttons.firstMatch
            guard back.exists else { break }
            back.tap()
        }
        for label in ["General", "Keyboard", "Keyboards"] {
            let cell = settings.cells.staticTexts[label].firstMatch
            XCTAssertTrue(cell.waitForExistence(timeout: 10), "Settings: '\(label)' not found")
            cell.tap()
            sleep(1)
        }
        let row = settings.cells.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Cutling'")).firstMatch
        if !row.waitForExistence(timeout: 5) {
            let addNew = settings.cells["AddNewKeyboard"].firstMatch
            if !addNew.exists { settings.swipeUp() }
            addNew.tap()
            let option = settings.cells.staticTexts["Cutling"].firstMatch
            if !option.waitForExistence(timeout: 3) { settings.swipeUp() }
            option.tap()
            sleep(1)
        }
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Cutling keyboard is not in the list")
        row.tap()
        let access = settings.switches.matching(NSPredicate(format: "label CONTAINS[c] 'Allow Full Access'")).firstMatch
        XCTAssertTrue(access.waitForExistence(timeout: 5), "No Allow Full Access switch")
        if (access.value as? String == "1") != on {
            settingsSwitch(access).tap()
            sleep(1)
            for allow in [settings.alerts.buttons["Allow"].firstMatch, settings.sheets.buttons["Allow"].firstMatch] where allow.waitForExistence(timeout: 2) {
                allow.tap()
            }
            sleep(1)
        }
        XCTAssertEqual(access.value as? String, on ? "1" : "0", "Full Access is not \(on ? "on" : "off")")
        settings.terminate()
    }

    /// A new message with its field focused and the Cutling keyboard up, showing the image key.
    private func openMessagesWithCutling() {
        // Messages keeps the last draft, an image pasted by an earlier run included: close the sheet and delete the draft.
        if messages.state != .notRunning { messages.terminate() }
        messages.open(URL(string: "sms:")!)
        XCTAssertTrue(messages.wait(for: .runningForeground, timeout: 20))
        sleep(3)
        dismissWelcome()
        let close = messages.buttons.matching(NSPredicate(format: "label IN {'Close', 'Cancel'} OR identifier IN {'Close', 'cancelButton', 'xmark'}")).firstMatch
        if close.waitForExistence(timeout: 5) {
            close.tap()
            let delete = [messages.buttons["Delete Draft"].firstMatch, messages.sheets.buttons["Delete Draft"].firstMatch].first { $0.waitForExistence(timeout: 3) }
            print("CLIP-DRAFT deleteButton=\(delete != nil)")
            delete?.tap()
            sleep(2)
        } else {
            print("CLIP-DRAFT no close button: \(messages.buttons.allElementsBoundByIndex.map(\.label))")
        }
        if messages.state != .notRunning { messages.terminate() }
        messages.open(URL(string: "sms:")!)
        XCTAssertTrue(messages.wait(for: .runningForeground, timeout: 20))
        sleep(3)
        dismissWelcome()
        let field = messageField()
        XCTAssertTrue(field.waitForExistence(timeout: 15), "No message field")
        // The new message opens with To: focused, whose keyboard has no third-party keyboards; the body field takes the tap.
        for _ in 0..<3 where (field.value(forKey: "hasKeyboardFocus") as? Bool) != true {
            field.tap()
            sleep(2)
        }
        sleep(1)
        switchToCutlingKeyboard(in: messages, showing: imageKey)
        sleep(1)
    }

    /// Messages' first-run "Shared with You" sheet.
    private func dismissWelcome() {
        let ok = messages.buttons["OK"].firstMatch
        if ok.waitForExistence(timeout: 3) { ok.tap(); sleep(2) }
    }

    private func messageField() -> XCUIElement {
        let named = messages.descendants(matching: .any).matching(identifier: "messageBodyField").firstMatch
        if named.waitForExistence(timeout: 5) { return named }
        return messages.textViews.firstMatch.exists ? messages.textViews.firstMatch : messages.textFields.element(boundBy: messages.textFields.count > 1 ? 1 : 0)
    }

    private func tapImageKey() {
        // The image key sits in the grid's last row, half under the keyboard's bottom row: drag the grid up first so
        // the clip shows the whole key and its toast.
        if let home = cutlingKeys(in: messages)?.first(where: { $0.label.hasPrefix("Home address") })?.frame {
            let from = screenPoint(home.midX, home.midY, in: messages)
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -140)), withVelocity: .fast, thenHoldForDuration: 0)
            sleep(1)
            print("CLIP-SCROLLED \(cutlingKeyFrame(imageKey, in: messages).map { "\($0)" } ?? "no key")")
        }
        var frame = cutlingKeyFrame(imageKey, in: messages)
        for _ in 0..<10 where frame == nil {
            usleep(500_000)
            frame = cutlingKeyFrame(imageKey, in: messages)
        }
        guard let frame else {
            XCTFail("No key '\(imageKey)'; keys: \(cutlingKeys(in: messages)?.map(\.label) ?? [])")
            return
        }
        screenPoint(frame.midX, frame.midY, in: messages).press(forDuration: 0.15)
    }

    // MARK: - Clips

    /// Draft 01: tap the image key, read "Copied", long-press the field, Paste: the image is in the message.
    func testClip01ImageCopyPaste() {
        seed()
        setFullAccess(true)
        openMessagesWithCutling()
        mark("clip01 start")
        sleep(2)
        tapImageKey()
        shot("01-copied")
        sleep(2)
        let field = messageField()
        field.press(forDuration: 1.2)
        let paste = messages.menuItems["Paste"].firstMatch
        XCTAssertTrue(paste.waitForExistence(timeout: 5), "No Paste in the edit menu")
        shot("01-menu")
        sleep(1)
        paste.tap()
        // Some hosts ask first whether the app may paste from another.
        for allow in [springboard.buttons["Allow Paste"].firstMatch, messages.buttons["Allow Paste"].firstMatch] where allow.waitForExistence(timeout: 3) {
            shot("01-allow-paste")
            allow.tap()
        }
        sleep(3)
        shot("01-pasted")
        mark("clip01 end")
    }

    /// Draft 02: with Full Access off, the same key shows "Full Access Required" and the field stays empty.
    func testClip02NoFullAccess() {
        seed()
        setFullAccess(false)
        openMessagesWithCutling()
        mark("clip02 start")
        sleep(2)
        tapImageKey()
        shot("02-required")
        sleep(2)
        let field = messageField()
        field.press(forDuration: 1.2)
        sleep(2)
        shot("02-menu")
        mark("clip02 end")
    }

    /// Draft 05: with Full Access off, the keyboard's links into its app (the open arrow, then the Full Access bar).
    func testClip05OpenApp() {
        seed()
        setFullAccess(false)
        openMessagesWithCutling()
        print("CLIP-KEYS \(cutlingKeys(in: messages)?.map { "\($0.label)@\($0.frame)" } ?? [])")
        shot("05-before")
        mark("clip05 start")
        sleep(2)
        // The links are not buttons in the keyboard's accessibility tree, so they are found from the key grid under
        // them: the suggestion bar sits 38 pt above the top key row; the open arrow is its right end, the Full Access
        // link its middle.
        let keys = cutlingKeys(in: messages) ?? []
        let top = keys.map(\.frame.minY).min() ?? 0
        let right = keys.map(\.frame.maxX).max() ?? 0
        let middle = ((keys.map(\.frame.minX).min() ?? 0) + right) / 2
        let barY = top - 38
        for (name, x) in [("arrow", right - 23), ("full-access-bar", middle)] {
            mark("clip05 tap \(name)")
            screenPoint(x, barY, in: messages).press(forDuration: 0.15)
            let opened = cutling.wait(for: .runningForeground, timeout: 6)
            print("CLIP-LINK \(name) at \(x),\(barY) cutlingOpened=\(opened) cutling=\(cutling.state.rawValue) messages=\(messages.state.rawValue)")
            sleep(3)
            shot("05-after-\(name)")
            if opened { break }
        }
        mark("clip05 end")
    }
}
