//
//  ShortcutResultsUITests.swift
//  CutlingUITests
//
//  Programmable cutlings in the iPhone app (`-PROGRAMMABLE` seed): a Shortcut result whose shortcut is not on the
//  phone (Shortcuts opens, answers with its error, and the form says so and offers the kept value), a Shortcut result
//  that reads a blank, a choice that decides an If, and a lookup. Each is read from the form's preview, the text Copy
//  types. Shots go to $FORMAT_TEST_SHOTS.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class ShortcutResultsUITests: XCTestCase {
    private var count = 0
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = true
        app.launchArguments += ["-FILLIN_TEST", "-PROGRAMMABLE", "-hasSeenInteractiveTutorial", "YES",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch.waitForExistence(timeout: 60), "No cards")
        sleep(2)
        let tipClose = app.buttons.matching(NSPredicate(format: "label IN {'Close', 'Dismiss'} OR identifier == 'xmark'")).firstMatch
        if tipClose.waitForExistence(timeout: 3) { tipClose.tap(); sleep(1) }
    }

    private func shot(_ name: String) {
        count += 1
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent(String(format: "%02d_%@.png", count, name)))
        }
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    /// Opens the fill-in form from the card's Copy button.
    private func openForm(_ card: String) {
        let name = app.staticTexts[card].firstMatch
        for _ in 0..<4 where !name.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(name.waitForExistence(timeout: 10), "No card \(card)")
        name.tapCardCopyButton()
    }

    /// The form's preview text, as Copy types it.
    private func preview() -> String {
        let element = any("fillInPreview")
        _ = element.waitForExistence(timeout: 10)
        let value = (element.value as? String) ?? ""
        return value.isEmpty ? element.label : value
    }

    /// Taps a suggestion pill by its words: on iOS 17 the pill's button reports the whole row as its frame and XCUITest
    /// calls it not hittable, though a finger on the words takes it.
    private func tapPill(_ words: String) {
        let text = app.staticTexts[words].firstMatch
        if text.exists { text.tap() } else { app.buttons[words].firstMatch.tap() }
    }

    private func backToCutling() {
        let cutling = app.wait(for: .runningForeground, timeout: 30)
        if !cutling { app.activate() }
        _ = app.wait(for: .runningForeground, timeout: 10)
    }

    /// Shortcuts has no "Today's rate" on this simulator: it answers with its error, the form says the shortcut is
    /// missing, offers the kept value, and with it the preview reads the kept rate.
    @MainActor func testMissingShortcutOffersKeptValue() throws {
        openForm("Today's rate")
        sleep(3)
        shot("after-copy-tap")
        // Shortcuts may open in front; its error alert closes with OK, and x-error brings Cutling back.
        let shortcuts = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        if shortcuts.wait(for: .runningForeground, timeout: 10) {
            sleep(2)
            shot("shortcuts-open")
            let ok = shortcuts.buttons["OK"].firstMatch
            if ok.waitForExistence(timeout: 10) { ok.tap() }
        }
        backToCutling()
        let missing = app.staticTexts["No shortcut named Today's rate on this iPhone"]
        let answered = missing.waitForExistence(timeout: 70)
        shot("form-after-run")
        let status = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'finish' OR label CONTAINS 'Shortcuts' OR label BEGINSWITH 'No shortcut'")).firstMatch
        print("SHORTCUT status line: \(status.exists ? status.label : "none")")
        XCTAssertTrue(answered, "The form did not say the shortcut is missing")
        XCTAssertFalse(app.buttons["Run Again"].exists, "A missing shortcut offers Run Again")
        let kept = app.buttons["Rp 16.245"].firstMatch
        XCTAssertTrue(kept.waitForExistence(timeout: 5), "The kept value is not offered")
        tapPill("Rp 16.245")
        sleep(1)
        shot("kept-value-picked")
        // Picking the only blank's value copies at once and closes the form.
        let closed = !any("fillInPreview").waitForExistence(timeout: 2) || app.otherElements["fillInPreview"].label.contains("Rp 16.245")
        XCTAssertTrue(closed, "Kept value did not complete the cutling: \(preview())")
    }

    /// A Shortcut result that reads a blank: nothing runs until the blank has a value; then it runs for that value, and
    /// the 3-hour-old result kept for it is offered, never put in.
    @MainActor func testShortcutReadingABlank() throws {
        openForm("Parcel update")
        let order = app.textFields.matching(identifier: "fillInField").firstMatch
        XCTAssertTrue(order.waitForExistence(timeout: 10), "No Order number field")
        sleep(2)
        let shortcuts = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        XCTAssertNotEqual(shortcuts.state, .runningForeground, "Shortcuts ran with the input blank still empty")
        shot("parcel-form")
        XCTAssertEqual(preview(), "Order  is .", "empty blank")
        order.tap()
        order.typeText("A-20517\n")
        if shortcuts.wait(for: .runningForeground, timeout: 10) {
            sleep(1)
            shot("shortcuts-open")
            let ok = shortcuts.buttons["OK"].firstMatch
            if ok.waitForExistence(timeout: 10) { ok.tap() }
        }
        backToCutling()
        print("SHORTCUT parcel preview: \(preview())")
        XCTAssertFalse(preview().contains("Delivered"), "A 3-hour-old value was put in without asking: \(preview())")
        let missing = app.staticTexts["No shortcut named Tracking status on this iPhone"]
        if missing.waitForExistence(timeout: 70) {
            let kept = app.buttons["Delivered"].firstMatch
            XCTAssertTrue(kept.waitForExistence(timeout: 5), "The 3-hour-old value is not offered")
            tapPill("Delivered")
            sleep(1)
            shot("parcel-kept")
            let element = any("fillInPreview")
            XCTAssertTrue(!element.exists || preview() == "Order A-20517 is Delivered.", "Kept value did not complete the cutling: \(preview())")
        } else {
            XCTFail("The form never said Tracking status is missing")
        }
    }

    /// A choice decides an If: Basic and Pro each type their own arm.
    @MainActor func testChoiceDecidesIf() throws {
        openForm("Plan reply")
        XCTAssertTrue(any("fillInPreview").waitForExistence(timeout: 10), "No form")
        sleep(1)
        XCTAssertEqual(preview(), "Plan Basic: upgrade any time.", "default choice")
        shot("plan-basic")
        app.buttons["Pro"].firstMatch.tap()
        sleep(1)
        if any("fillInPreview").exists {
            XCTAssertEqual(preview(), "Plan Pro: support is included.", "Pro arm")
            shot("plan-pro")
        }
    }

    /// A lookup: JNE, J&T and any other courier each type their row.
    @MainActor func testLookup() throws {
        openForm("Courier link")
        XCTAssertTrue(any("fillInPreview").waitForExistence(timeout: 10), "No form")
        sleep(1)
        shot("courier-default")
        let field = app.textFields.matching(identifier: "fillInField").firstMatch
        for (typed, want) in [("JNE", "Track it at jne.co.id/track"), ("j&t", "Track it at jet.co.id/track"), ("SiCepat", "Track it at our tracking page")] {
            field.tap()
            if let old = field.value as? String, !old.isEmpty, old != "Courier" {
                field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
            }
            field.typeText(typed)
            sleep(1)
            XCTAssertEqual(preview(), want, "lookup for \(typed)")
            shot("courier-\(typed)")
        }
    }
}
