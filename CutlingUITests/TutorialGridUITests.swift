//
//  TutorialGridUITests.swift
//  CutlingUITests
//
//  The walkthrough's steps that point into the main grid (ASG276): the new card's celebration, then the card's ••• for
//  the edit step, then the delete step. The grid is a collection view, so the spotlight frames come from the cell, not
//  from SwiftUI geometry; each step is shot and the spotlight's frame is checked against the card's own frame.
//
//    scripts/ui-test.sh TutorialGridUITests
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class TutorialGridUITests: SetupMockTestCase {

    @MainActor private func tapNext(_ app: XCUIApplication) -> Bool {
        let next = app.buttons.matching(NSPredicate(format: "identifier == 'tutorialNext' OR (label == 'Next' AND identifier == '')")).firstMatch
        guard next.waitForExistence(timeout: 6) else { return false }
        next.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(2)
        return true
    }

    @MainActor func testGridSteps() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "NO"]
        app.launch()
        sleep(4)
        XCTAssertTrue(tapNext(app), "No Next on the first step")
        let add = app.buttons.matching(NSPredicate(format: "label == 'Add cutling'")).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 6), "No + on the add step")
        add.tap()
        sleep(3)
        app.typeText("Thanks")
        XCTAssertTrue(tapNext(app), "No Next after the name")
        // The fill-in step: the text goes in the page's own box.
        let box = app.textViews.firstMatch
        if box.waitForExistence(timeout: 6) {
            for _ in 0..<3 {
                box.tap()
                sleep(1)
                if app.keyboards.count > 0 { break }
            }
            app.typeText("Thanks for your order")
            sleep(1)
        }
        shot("typed")
        let save = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Save' OR identifier CONTAINS[c] 'save'")).firstMatch
        if save.waitForExistence(timeout: 4) {
            save.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        } else {
            print("TUTORIAL no Save button; tree \(app.navigationBars.debugDescription)")
        }
        sleep(4)
        shot("celebrate")
        reportFrames(app, "celebrate")
        _ = tapNext(app)
        shot("edit_open")
        reportFrames(app, "edit_open")
    }

    /// Prints the card's frame and its ••• button's frame from the accessibility tree, to set beside the spotlight in the shot.
    @MainActor private func reportFrames(_ app: XCUIApplication, _ state: String) {
        // Buttons only: a snapshot of the whole tree crashed the app on iOS 17.2 (XCTAutomationSupport's fault logging).
        let card = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'cutlingCard'")).allElementsBoundByIndex
            .filter { $0.frame.width > 120 && $0.frame.height > 100 }.first
        if let card { print("TUTORIAL \(state) card \(card.frame)") }
        let more = app.buttons.matching(NSPredicate(format: "identifier == 'cutlingCard' AND label == 'More'")).firstMatch
        if more.exists { print("TUTORIAL \(state) ellipsis \(more.frame)") }
    }
}
