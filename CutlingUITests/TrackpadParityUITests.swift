//
//  TrackpadParityUITests.swift
//  CutlingUITests
//
//  The space-bar trackpad measured against Apple's: from the same text in the setup guide's wrapping test field, the
//  same drags (a nudge, short and long slides, a line up, up and across) are made on Apple's space bar and on Cutling's,
//  and where the cursor landed is read back by typing at it (Apple's keyboard types a marker, Cutling's a card).
//  Each case prints one TRACKPAD line: the drag, the text's length, and the cursor's index after each keyboard.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

@MainActor
final class TrackpadParityUITests: XCTestCase {
    override func setUp() async throws { continueAfterFailure = true }

    /// Two wrapped lines and a line break, so up and down have somewhere to go in both kinds of line.
    private let base = "The quick brown fox jumps over the lazy dog and keeps running past the old red barn\nA second line to move into"
    /// (across, down) in points; negative is left and up.
    private let drags: [(CGFloat, CGFloat)] = [(-5, 0), (-12, 0), (-40, 0), (-140, 0), (0, -26), (30, -26)]

    private func launch() -> XCUIApplication {
        addCutlingKeyboardInSettings()
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST"]
        app.launch()
        sleep(2)
        return app
    }

    /// Where two strings first differ: the cursor's index when the second is the first with something typed at the cursor.
    private func insertionIndex(_ before: String, _ after: String) -> Int {
        zip(before, after).prefix { $0 == $1 }.count
    }

    private func value(_ field: XCUIElement) -> String { field.value as? String ?? "" }

    /// Empties the field and types the base text with Apple's keyboard, leaving the cursor at its end.
    private func reset(_ field: XCUIElement, in app: XCUIApplication) {
        backToEnglish(app)
        let now = value(field)
        if !now.isEmpty { app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: now.count + 2)) }
        app.typeText(base)
        sleep(1)
    }

    private func slide(on space: XCUIElement, by drag: (CGFloat, CGFloat)) {
        let start = space.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.9, thenDragTo: start.withOffset(CGVector(dx: drag.0, dy: drag.1)), withVelocity: .slow, thenHoldForDuration: 0.4)
        sleep(1)
    }

    func testTrackpadLandsWhereApplesDoes() throws {
        let app = launch()
        let field = openKeyboardTestField(in: app)
        for drag in drags {
            // Apple's keyboard: its space bar, then a marker typed where the cursor is.
            reset(field, in: app)
            let typed = value(field)
            let appleSpace = app.keys["space"].firstMatch
            guard appleSpace.waitForExistence(timeout: 5) else { XCTFail("No space key on Apple's keyboard"); continue }
            slide(on: appleSpace, by: drag)
            app.typeText("^")
            let apple = insertionIndex(typed, value(field))

            // Cutling's: the same text, its space bar, then a card typed where the cursor is.
            reset(field, in: app)
            switchToCutlingKeyboard(in: app, showing: "Stamp")
            guard cutlingKeyboardIsUp(in: app, showing: "Stamp") else { XCTFail("Cutling did not come up"); continue }
            let ours = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Space'")).firstMatch
            guard ours.waitForExistence(timeout: 5) else { XCTFail("No space key on Cutling's keyboard"); continue }
            slide(on: ours, by: drag)
            guard let stamp = cutlingKeyFrame("Stamp", in: app) else { XCTFail("No Stamp key"); continue }
            screenPoint(stamp.midX, stamp.midY, in: app).tap()
            sleep(2)
            let cutling = insertionIndex(typed, value(field))
            print("TRACKPAD drag \(Int(drag.0)),\(Int(drag.1)) length \(typed.count) apple \(apple) cutling \(cutling)")
            XCTAssertEqual(cutling, apple, "Drag \(drag): Cutling's cursor landed at \(cutling), Apple's at \(apple)")
        }
    }
}
