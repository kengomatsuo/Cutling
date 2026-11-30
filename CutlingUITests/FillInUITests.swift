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

    /// The editor's way to variables: on iPhone and iPad the Text section's "Variables & Formatting" row
    /// opens the full Text page, whose bar above the keyboard holds the variables (TextPageUITests walks it).
    @MainActor
    func testEditorRowOpensTextPage() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 30), "No cards")
        // The card's menu, not a tap: on iPad a tap copies the cutling and asks for its fill-ins.
        let edit = app.buttons.matching(NSPredicate(format: "identifier == 'editButton' OR label == 'Edit'")).firstMatch
        for _ in 0..<3 where !edit.exists {
            card.press(forDuration: 1.6)
            _ = edit.waitForExistence(timeout: 8)
        }
        XCTAssertTrue(edit.exists, "The card's menu has no Edit")
        edit.tap()
        let row = app.descendants(matching: .any)["textPageRow"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "No Variables & Formatting row in the editor")
        shot("editor_text_section")
        // Typing the name shows the keyboard alone: the variables bar belongs to the Text page.
        let name = app.textFields.firstMatch
        if name.waitForExistence(timeout: 5) {
            name.tap()
            sleep(2)
            shot("editor_name_keyboard")
            XCTAssertFalse(app.descendants(matching: .any)["fillInKeyboardBar"].firstMatch.exists, "The variables bar shows while typing the name")
        }
        // The one-time tip may be up; its close button first, so the tap reaches the row.
        let closeTip = app.buttons["Close"].firstMatch
        if closeTip.waitForExistence(timeout: 2) { closeTip.tap(); sleep(1) }
        row.tap()
        XCTAssertTrue(app.descendants(matching: .any)["textPage"].firstMatch.waitForExistence(timeout: 10), "The row did not open the Text page")
        sleep(2)
        shot("editor_text_page")
        XCTAssertTrue(app.descendants(matching: .any)["fillInKeyboardBar"].firstMatch.exists
                      || app.descendants(matching: .any)["textPageTools"].firstMatch.exists, "No variables on the Text page's bars")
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
        // The card's name, as a person taps it: the "cutlingCard" match is its ⋯ button, which opens the editor.
        app.staticTexts["Reply"].firstMatch.tap()
        XCTAssertFalse(app.textFields["fillInField"].firstMatch.waitForExistence(timeout: 4), "Fill-in sheet opened with the switch off")
        shot("switch_off_copied")
        // The editor, from the card's ⋯ button: its Text section, without the fill-in menu. The button by type: on iPad the
        // first element with the card's identifier is its icon, whose tap copies the card.
        app.buttons.matching(identifier: "cutlingCard").firstMatch.tap()
        XCTAssertTrue(app.buttons["Paste from Clipboard"].firstMatch.waitForExistence(timeout: 10), "Editor's Text section did not load")
        shot("switch_off_editor")
        XCTAssertFalse(app.descendants(matching: .any)["addPlaceholderMenu"].exists, "Editor shows the fill-in menu with the switch off")
        XCTAssertFalse(app.descendants(matching: .any)["fillInKeyboardBar"].exists, "Editor shows the variables bar with the switch off")
    }

}
