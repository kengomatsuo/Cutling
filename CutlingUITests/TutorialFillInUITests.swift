//
//  TutorialFillInUITests.swift
//  CutlingUITests
//
//  The walkthrough from its first step to the fill-in step and past it, as a new person
//  meets it: the + opens the editor, the name is typed, the fill-in tip shows, and the
//  text opens on its own page, whose bar puts a blank in. Shots after every step
//  ($FORMAT_TEST_SHOTS), and the accessibility tree at the fill-in step and on the page.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class TutorialFillInUITests: SetupMockTestCase {

    @MainActor private func dump(_ app: XCUIApplication, _ name: String) {
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? app.debugDescription.write(to: URL(fileURLWithPath: dir).appendingPathComponent("a11y-\(name).txt"),
                                            atomically: true, encoding: .utf8)
        }
    }

    @MainActor private func any(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    @MainActor private func tapNext(_ app: XCUIApplication) -> Bool {
        // The walkthrough's own Next (the keyboard's return key is also called Next on the name field).
        let next = app.buttons.matching(NSPredicate(format: "identifier == 'tutorialNext' OR (label == 'Next' AND identifier == '')")).firstMatch
        guard next.waitForExistence(timeout: 6) else { return false }
        // The walkthrough's bar floats in its own layer, which XCUITest calls unhittable with the keyboard up.
        next.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(2)
        return true
    }

    @MainActor func testWalkthroughReachesABlank() throws {
        let app = XCUIApplication()
        // -RESET_TIPS: the walkthrough's tips are unseen, as for a new person; iOS before 26 cannot make a tip a run closed
        // eligible again, so a simulator that ran this before kept the Save tip closed.
        app.launchArguments += ["-RESET_TIPS", "-UnlockAsPastBuyer", "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES",
                                "-hasSeenInteractiveTutorial", "NO"]
        app.launch()
        sleep(4)
        shot("intro")
        XCTAssertTrue(tapNext(app), "No Next on the walkthrough's first step")
        shot("add_step")

        let add = app.buttons.matching(NSPredicate(format: "label == 'Add cutling'")).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 6), "No + on the add step")
        add.tap()
        sleep(3)
        shot("name_step")
        app.typeText("Thanks")
        sleep(1)
        shot("name_typed")
        XCTAssertTrue(tapNext(app), "No Next after the name")
        // One tap of Next must move the walkthrough on, as a person expects.
        let fillStep = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'As you type'")).firstMatch
        if !fillStep.waitForExistence(timeout: 3) {
            XCTFail("The name step's Next took no effect on the first tap")
            _ = tapNext(app)
        }
        // The step's tip, with the blank button's icon, before the person taps the box.
        let tip = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'As you type'")).firstMatch
        XCTAssertTrue(tip.waitForExistence(timeout: 8), "The fill-in step shows its instruction neither in the bar nor as a tip")
        sleep(1)
        shot("fill_in_step")
        dump(app, "fill-in-step")

        // The walkthrough types in the form's own box (TextDetailView.textBox), with the variables bar above the keyboard.
        // The editor's own box: the cards behind the sheet draw their text in text views too.
        let box = app.descendants(matching: .any).matching(identifier: "detailView").firstMatch.textViews.firstMatch
        XCTAssertTrue(box.waitForExistence(timeout: 6), "No text box on the fill-in step")
        // The name step's keyboard is still going down when the step changes: a tap then can land on nothing, as a person's
        // too-early tap would, so the box is tapped again until it holds the keyboard.
        let focused = NSPredicate(format: "hasKeyboardFocus == true")
        for attempt in 0..<3 where !focused.evaluate(with: box) {
            // At its point on screen, as a finger does: the element's own tap reached the box on iPad but not on the iPhone,
            // where a tap by hand at the same place gives it the keyboard.
            box.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            _ = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: focused, object: box)], timeout: 2)
            if !focused.evaluate(with: box) { shot("box_not_focused_\(attempt)"); dump(app, "box-not-focused-\(attempt)") }
        }
        sleep(1)
        app.typeText("Thanks for your order, ")
        sleep(1)
        shot("typing")
        dump(app, "typing")

        let blank = app.buttons["Ask Each Time"].firstMatch
        XCTAssertTrue(blank.waitForExistence(timeout: 6), "No Ask Each Time on the bar above the keyboard")
        blank.tap()
        sleep(2)
        shot("blank_sheet")
        dump(app, "blank-sheet")
        let done = app.buttons["fillInEditorDone"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 4), "No confirm on the blank's sheet")
        done.tap()
        sleep(2)
        shot("blank_in")
        dump(app, "blank-in")
        // The step is done once a blank is in: the walkthrough moves on to the save step by itself,
        // and with the text already typed it points at Save.
        // The tip never moves while a field has the keyboard (a popover would take the person's typing): where the text box
        // holds focus (iOS 17's editor), it points at Save once the keyboard goes down.
        let saveTip = app.staticTexts["Tap here to save your cutling."].firstMatch
        if !saveTip.waitForExistence(timeout: 6) {
            app.navigationBars.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        XCTAssertTrue(saveTip.waitForExistence(timeout: 6), "After the blank the walkthrough does not point at Save")
    }
}
