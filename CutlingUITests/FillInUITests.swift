//
//  FillInUITests.swift
//  CutlingUITests
//
//  Types cutlings with a date stamp, a typed blank, a choice and the cursor
//  spot through the Cutling keyboard, the way a person does: a name typed
//  first fills the first blank, or Type with Your Keyboard sends them to
//  their own keyboard and back; Next moves on, a choice finishes, and the
//  typed name is replaced by the finished text. Full account: docs/fill-ins.md
//  Screenshots go to $FORMAT_TEST_SHOTS when set.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

/// Marks the current What's New sheet as seen so it doesn't cover the grid (Cutling/AppleSheet.swift, WhatsNewKind.releaseID).
enum WhatsNewSkip {
    static let releaseID = "2026-11 fill-ins and room for more"
}

final class FillInUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("fillin_\(name).png"))
        }
    }

    /// Tapping a card with blanks in the app asks for them in a sheet, then copies the finished text.
    @MainActor
    func testAppSheetFillsBeforeCopying() throws {
        let app = XCUIApplication()
        // Setup and the tutorial count as done, so nothing opens over the grid.
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 30), "No cards")
        // Copy from the card's menu: a tap's point on the combined card can land on its ⋯ Edit button.
        card.press(forDuration: 1.2)
        let copy = app.buttons["Copy"].firstMatch
        XCTAssertTrue(copy.waitForExistence(timeout: 5), "No Copy in the card's menu")
        copy.tap()
        let field = app.textFields["fillInField"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "No fill-in sheet")
        field.tap()
        field.typeText("Sarah")
        sleep(1)
        shot("app_sheet")
        let preview = app.staticTexts["fillInPreview"].firstMatch
        XCTAssertTrue(preview.label.contains("Hi Sarah, your"), "Preview reads: \(preview.label)")
        // A choice on the last blank finishes: the sheet copies and closes.
        app.buttons["Pro"].firstMatch.tap()
        sleep(2)
        XCTAssertFalse(field.exists, "Sheet should close after the last choice")
        shot("app_sheet_copied")
    }

    /// With the fill-ins switch off, as in shipped builds until the redesign is approved, a card
    /// with blanks copies at once with its braces as written and the editor offers no fill-in menu.
    @MainActor
    func testSwitchOffAppKeepsBracesAsWritten() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-FILLIN_OFF", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 30), "No cards")
        // The card's Copy button (its corner): with fill-ins off the card copies as written, no fill-in sheet.
        let reply = app.staticTexts["Reply"].firstMatch
        XCTAssertTrue(reply.waitForExistence(timeout: 10), "No Reply card")
        // The card's parts are one element to VoiceOver: its button carries the card's identifier and the label Copy.
        let copy = app.buttons.matching(NSPredicate(format: "identifier == 'copyButton' OR (identifier == 'cutlingCard' AND label == 'Copy')")).allElementsBoundByIndex
            .first { abs($0.frame.midY - reply.frame.midY) < 80 && $0.frame.minX > reply.frame.minX }
        XCTAssertNotNil(copy, "No Copy button on the Reply card")
        copy?.tap()
        XCTAssertFalse(app.textFields["fillInField"].firstMatch.waitForExistence(timeout: 4), "Fill-in sheet opened with the switch off")
        shot("switch_off_copied")
        // The editor, from a tap on the card: its Text section, without the fill-in menu.
        reply.tap()
        XCTAssertTrue(app.buttons["Paste from Clipboard"].firstMatch.waitForExistence(timeout: 10), "Editor's Text section did not load")
        shot("switch_off_editor")
        XCTAssertFalse(app.descendants(matching: .any)["addPlaceholderMenu"].exists, "Editor shows the fill-in menu with the switch off")
        XCTAssertFalse(app.descendants(matching: .any)["fillInKeyboardBar"].exists, "Editor shows the variables bar with the switch off")
    }

}
