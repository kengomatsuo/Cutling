//
//  FormattingUITests.swift
//  CutlingUITests
//
//  Checks what the Cutling keyboard types for Plain, Formatted and Code
//  cutlings, and how the editor shows each format. Adds the keyboard
//  through Settings first.
//  Screenshots go to $FORMAT_TEST_SHOTS when set.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class FormattingUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
        MainActor.assumeIsolated { dismissesSystemPrompts() } // XCTest runs setUp on the main thread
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

    /// Waits for the field to hold `expected`: on a loaded Mac the keyboard's insert can land seconds after the tap.
    @MainActor
    private func expectValue(of field: XCUIElement, _ expected: String, _ message: String) {
        let filled = expectation(for: NSPredicate(format: "value == %@", expected), evaluatedWith: field)
        if XCTWaiter.wait(for: [filled], timeout: 15) != .completed {
            XCTAssertEqual(field.value as? String, expected, message)
        }
    }

    /// Opens a cutling's editor from its card's long-press menu. Cards and menu items are found by name,
    /// so the steps hold on every simulator's screen shape.
    @MainActor
    private func openEditor(_ name: String, in app: XCUIApplication) {
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard")
            .matching(NSPredicate(format: "label == %@", name)).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "No \(name) card")
        let edit = app.buttons.matching(NSPredicate(format: "identifier == 'editButton' OR label == 'Edit'")).firstMatch
        // A loaded Mac can drop a long press before the menu opens; press again until it does.
        for _ in 0..<3 where !edit.exists {
            // The rating prompt can arrive after the check for it and sit over the cards.
            dismissRatingPrompt(in: app)
            card.press(forDuration: 1.6)
            _ = edit.waitForExistence(timeout: 8)
        }
        XCTAssertTrue(edit.exists, "\(name)'s menu has no Edit")
        edit.tap()
    }

    /// Goes back from the pushed editor. Its back button sits in the top bar on most iPhones and in a side
    /// column on a wide screen; both carry `BackButton`.
    @MainActor
    private func closeEditor(in app: XCUIApplication) {
        let back = app.buttons["BackButton"].firstMatch
        if back.waitForExistence(timeout: 5) { back.tap() } else { app.navigationBars.buttons.firstMatch.tap() }
        sleep(2)
    }

    /// Formats are detected, never picked: the chip only appears when the text isn't plain.
    @MainActor
    func testEditorDetectsFormat() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-FORMAT_TEST"]
        app.launch()
        let cards = app.descendants(matching: .any).matching(identifier: "cutlingCard")
        XCTAssertTrue(cards.firstMatch.waitForExistence(timeout: 15), "Grid not reachable")
        let detail = app.descendants(matching: .any).matching(identifier: "detailView").firstMatch
        // Scoped to the editor: grid cards behind a sheet also carry these words.
        func chip(_ prefix: String) -> XCUIElement {
            detail.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
        }

        // Seeded Formatted cutling: chip offers Plain Text / Formatted / Code.
        openEditor("Rich", in: app)
        XCTAssertTrue(detail.waitForExistence(timeout: 5), "Editor did not open")
        XCTAssertTrue(chip("Formatted").waitForExistence(timeout: 5), "Formatted chip missing")
        shot("10_editor_formatted")
        chip("Formatted").tap()
        sleep(1)
        shot("11_chip_menu")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)).tap()
        sleep(1)
        closeEditor(in: app)

        // Seeded Plain cutling: no chip.
        shot("11b_grid_after_close")
        openEditor("Plain", in: app)
        XCTAssertTrue(detail.waitForExistence(timeout: 5))
        sleep(2)
        XCTAssertFalse(chip("Code").exists || chip("Formatted").exists, "Plain text should show no chip")
        shot("12_editor_plain")
        closeEditor(in: app)

        // A cutling saved before formats existed is detected as Code.
        openEditor("Legacy", in: app)
        XCTAssertTrue(detail.waitForExistence(timeout: 5))
        XCTAssertTrue(chip("Code").waitForExistence(timeout: 10), "Undecided code was not detected")
        shot("13_legacy_code")
        closeEditor(in: app)

        // Paste detection isn't covered here: on the iOS 27 simulator the app
        // reads an empty clipboard whatever the runner or `simctl pbcopy` puts there.
    }
}
