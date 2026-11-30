//
//  CaretMidTextUITests.swift
//  CutlingUITests
//
//  Typing in the middle of a cutling's text keeps the caret where the person types (owner's recording, IMG_2209:
//  "fang help ini knp", a letter typed after "ini" landed there and the caret then jumped to the end, so the next
//  letters went after "knp"). Each test types the words, moves the caret back to just after "ini", types "f" and then
//  "ang", and reads the text: the caret stayed if it reads "fang help inifang knp". Once on the Text page (where most
//  people type) and once in the walkthrough's own box.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest
import UIKit

final class CaretMidTextUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
        MainActor.assumeIsolated { dismissesSystemPrompts() } // XCTest runs setUp on the main thread
    }

    private static let words = "fang help ini knp"
    private static let expected = "fang help inifang knp"

    @MainActor private func any(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    /// Writes the evidence of a run beside the other test output.
    @MainActor private func note(_ line: String) {
        print("CARET: \(line)")
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            let file = URL(fileURLWithPath: dir).appendingPathComponent("caret.log")
            let data = Data((line + "\n").utf8)
            if let handle = try? FileHandle(forWritingTo: file) {
                handle.seekToEndOfFile(); handle.write(data); try? handle.close()
            } else {
                try? data.write(to: file)
            }
        }
    }

    @MainActor private func shot(_ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("caret_\(name).png"))
    }

    /// Types the words, puts the caret back just after "ini" with the arrow key, then types "f" and, a moment later,
    /// "ang", as a person types a word one letter after another. Returns the text as the box reads afterwards.
    @MainActor private func typeInTheMiddle(_ app: XCUIApplication, in box: XCUIElement, tapping: Bool = false, keyboardDownFirst: (() -> Void)? = nil) -> (before: String, afterF: String, final: String) {
        // Apple's own keyboard, as the owner typed on: Cutling's keys are buttons, so no keys means Cutling is up, and the
        // globe goes on to the keyboard used before it.
        for _ in 0..<3 where app.keys.count == 0 {
            let globe = keyboardGlobe(in: app)
            guard globe.waitForExistence(timeout: 5) else { break }
            globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            sleep(2)
        }
        shot("keyboard")
        app.typeText(Self.words)
        sleep(1)
        let before = (box.value as? String) ?? ""
        note("typed: \(before)")
        if tapping {
            // The owner's way: a tap between "ini" and the space, the keyboard down or up as it was.
            keyboardDownFirst?()
            let before = "fang help ini"
            let width = (before as NSString).size(withAttributes: [.font: UIFont.preferredFont(forTextStyle: .body)]).width
            box.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: width - 3, dy: 10)).tap()
            sleep(2)
            shot("after_tap")
            for _ in 0..<3 where app.keys.count == 0 {
                let globe = keyboardGlobe(in: app)
                guard globe.waitForExistence(timeout: 5) else { break }
                globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                sleep(2)
            }
        } else {
            for _ in 0..<4 { app.typeKey(.leftArrow, modifierFlags: []) }
        }
        sleep(1)
        // Touches on the software keyboard's keys, as the owner typed (typeText arrives as hardware key events, which
        // never raise autocorrect or the predictive bar): a letter, then the rest a moment apart.
        func press(_ letter: String) {
            let key = app.keys.matching(NSPredicate(format: "label ==[c] %@", letter)).firstMatch
            if !key.waitForExistence(timeout: 5) { shot("no_key_\(letter)"); note("keyboards: \(app.keyboards.count), keys: \(app.keys.count)") }
            XCTAssertTrue(key.exists, "No \(letter) key")
            key.tap()
        }
        press("f")
        usleep(300_000)
        let afterF = (box.value as? String) ?? ""
        note("after f: \(afterF)")
        shot("after_f")
        sleep(1)
        for letter in "ang" {
            press(String(letter))
            usleep(400_000)
        }
        sleep(1)
        let text = (box.value as? String) ?? ""
        note("after ang: \(text)")
        return (before, afterF, text)
    }

    /// "f" went in where the caret was; the caret must then have stayed right after it, so "ang" follows it directly.
    @MainActor private func assertLettersStayTogether(_ typed: (before: String, afterF: String, final: String), _ message: String) {
        let words = Array(typed.before), after = Array(typed.afterF)
        var at = 0
        while at < words.count, at < after.count, words[at] == after[at] { at += 1 }
        let expected = String(after[...at]) + "ang" + String(after[(at + 1)...])
        XCTAssertEqual(typed.afterF.count, typed.before.count + 1, "The first letter was not inserted once: \(typed.afterF)")
        XCTAssertLessThan(at, words.count, "The caret was not in the middle when the first letter went in, so this run proves nothing: \(typed.afterF)")
        XCTAssertEqual(typed.final, expected, message)
    }

    /// The Text page of a new cutling, opened from the form's text box; returns its text view.
    @MainActor private func openTextPage(_ app: XCUIApplication) -> XCUIElement {
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        XCTAssertTrue(any(app, "cutlingCard").waitForExistence(timeout: 30), "No cards")
        let add = app.buttons["Add cutling"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 10), "No + button")
        add.tap()
        let text = app.buttons["Text Cutling"].firstMatch
        XCTAssertTrue(text.waitForExistence(timeout: 5), "The + menu has no Text Cutling")
        text.tap()

        let row = any(app, "textPageRow")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "No text box on the form")
        row.tap()
        if !any(app, "textPage").waitForExistence(timeout: 5) {
            // A tip over the form takes the first tap as its dismissal.
            let navBar = app.navigationBars.firstMatch.frame
            let closeTip = app.buttons.matching(NSPredicate(format: "label == 'Close'")).allElementsBoundByIndex
                .first { !navBar.intersects($0.frame) && $0.isHittable }
            closeTip?.tap()
            sleep(1)
            row.tap()
        }
        XCTAssertTrue(any(app, "textPage").waitForExistence(timeout: 10), "The Text page did not open")
        let tip = app.buttons["Continue"].firstMatch
        if tip.waitForExistence(timeout: 3) { tip.tap(); sleep(1) }
        let box = app.textViews.firstMatch
        XCTAssertTrue(box.waitForExistence(timeout: 10), "No text on the page")
        sleep(2)
        return box
    }

    /// The walkthrough's own box on the edit page: the name step, then the box itself, tapped; returns its text view.
    @MainActor private func openWalkthroughBox(_ app: XCUIApplication) -> XCUIElement? {
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "NO"]
        app.launch()
        sleep(4)
        func tapNext() -> Bool {
            let next = app.buttons.matching(NSPredicate(format: "identifier == 'tutorialNext' OR (label == 'Next' AND identifier == '')")).firstMatch
            guard next.waitForExistence(timeout: 6) else { return false }
            next.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            sleep(2)
            return true
        }
        XCTAssertTrue(tapNext(), "No Next on the walkthrough's first step")
        let add = app.buttons.matching(NSPredicate(format: "label == 'Add cutling'")).firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 6), "No + on the add step")
        add.tap()
        sleep(3)
        app.typeText("Thanks")
        sleep(1)
        XCTAssertTrue(tapNext(), "No Next after the name")
        // One tap of Next may not move the walkthrough on; the fill-in step's tip shows when it has.
        let fillStep = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'As you type'")).firstMatch
        if !fillStep.waitForExistence(timeout: 3) { _ = tapNext() }
        XCTAssertTrue(fillStep.waitForExistence(timeout: 8), "The walkthrough did not reach the text step")
        sleep(1)
        XCTAssertTrue(app.textViews.firstMatch.waitForExistence(timeout: 6), "No text box on the fill-in step")
        // The form holds several text views, and their number changes as the form lays out: the box is the tall one, found
        // in one snapshot and tapped by its place; it is then read as the one holding the typed words.
        var place: CGRect?
        for _ in 0..<5 where place == nil {
            if let tree = try? app.snapshot() {
                var tall: CGRect?
                func walk(_ node: XCUIElementSnapshot) {
                    if node.elementType == .textView, node.frame.height > (tall?.height ?? 0) { tall = node.frame }
                    node.children.forEach(walk)
                }
                walk(tree)
                place = tall
            }
            if place == nil { sleep(1) }
        }
        guard let place, place.height > 60 else {
            XCTFail("No text box found on the form")
            return nil
        }
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: place.midX, dy: place.midY)).tap()
        sleep(2)
        return app.textViews.matching(NSPredicate(format: "value CONTAINS[c] 'help' OR value CONTAINS[c] 'inif'")).firstMatch
    }

    @MainActor func testTypingInTheMiddleKeepsTheCaretOnTheTextPage() throws {
        let app = XCUIApplication()
        let box = openTextPage(app)
        let typed = typeInTheMiddle(app, in: box)
        XCTAssertEqual(typed.afterF, "fang help inif knp")
        XCTAssertEqual(typed.final, Self.expected, "Text page: the caret left the letter just typed")
    }

    /// The caret put in the middle by a tap with the keyboard down, as the owner did.
    @MainActor func testTypingAfterATapInTheMiddleKeepsTheCaretOnTheTextPage() throws {
        let app = XCUIApplication()
        let box = openTextPage(app)
        let typed = typeInTheMiddle(app, in: box, tapping: true) {
            let done = self.any(app, "textPageDone")
            if done.waitForExistence(timeout: 3) { done.tap() }
            sleep(2)
        }
        assertLettersStayTogether(typed, "Text page, caret set by a tap: the caret left the letter just typed")
    }

    /// An existing cutling's text, as the page loads it (typed, the page closed and opened again), then a letter in the middle.
    @MainActor func testTypingInTheMiddleKeepsTheCaretInLoadedTextOnTheTextPage() throws {
        let app = XCUIApplication()
        let first = openTextPage(app)
        // The system keyboard first, as every variant types on Apple's.
        for _ in 0..<3 where app.keys.count == 0 {
            let globe = keyboardGlobe(in: app)
            guard globe.waitForExistence(timeout: 5) else { break }
            globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            sleep(2)
        }
        app.typeText(Self.words)
        sleep(1)
        XCTAssertEqual(first.value as? String, Self.words)
        // Back to the form, and into the page again: the text now comes from the form's value.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        sleep(2)
        let row = any(app, "textPageRow")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "The form's text box is gone after Back")
        row.tap()
        XCTAssertTrue(any(app, "textPage").waitForExistence(timeout: 10), "The Text page did not open again")
        let box = app.textViews.firstMatch
        XCTAssertTrue(box.waitForExistence(timeout: 10))
        XCTAssertEqual(box.value as? String, Self.words, "The reopened page does not hold the text")
        sleep(2)
        // The page opens with the caret at the end; the arrow keys put it back after "ini" (a tap on the iPhone's page
        // sometimes selected a word instead, which proves nothing about the caret).
        for _ in 0..<4 { app.typeKey(.leftArrow, modifierFlags: []) }
        sleep(1)
        for _ in 0..<3 where app.keys.count == 0 {
            let globe = keyboardGlobe(in: app)
            guard globe.waitForExistence(timeout: 5) else { break }
            globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            sleep(2)
        }
        func press(_ letter: String) {
            let key = app.keys.matching(NSPredicate(format: "label ==[c] %@", letter)).firstMatch
            XCTAssertTrue(key.waitForExistence(timeout: 5), "No \(letter) key")
            key.tap()
        }
        press("f")
        usleep(300_000)
        let afterF = (box.value as? String) ?? ""
        note("loaded, after f: \(afterF)")
        sleep(1)
        for letter in "ang" { press(String(letter)); usleep(400_000) }
        sleep(1)
        let final = (box.value as? String) ?? ""
        note("loaded, after ang: \(final)")
        assertLettersStayTogether((Self.words, afterF, final), "Loaded text on the page: the caret left the letter just typed")
    }

    @MainActor func testTypingInTheMiddleKeepsTheCaretInTheWalkthroughBox() throws {
        let app = XCUIApplication()
        guard let box = openWalkthroughBox(app) else { return }
        let typed = typeInTheMiddle(app, in: box)
        XCTAssertEqual(typed.afterF, "fang help inif knp")
        XCTAssertEqual(typed.final, Self.expected, "Walkthrough box: the caret left the letter just typed")
    }

    // No tap variant in the walkthrough's box: the walkthrough's card and the variables bar stand over the box, so a touch
    // meant for its text lands on them (seen in caret_after_tap.png of a run); the arrow keys reach the text there.
}
