//
//  KeyboardScrollNoTapUITests.swift
//  CutlingUITests
//
//  Scrolling the keyboard's cards never presses one: a drag that starts on a card, slow or flicked, short or long, moves
//  the grid and types nothing. A card gives its click and haptic only when its tap lands (KeyboardButtonStyle.feedback in
//  its action), so a scroll that typed nothing made no click either.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class KeyboardScrollNoTapUITests: XCTestCase {
    @MainActor func testScrollingCardsTypesNothing() throws {
        addCutlingKeyboardInSettings()
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-PROGRAMMABLE", "-SMARTFILL", "-KEYBOARD_JOURNEY"]
        app.launch()
        sleep(2)
        let field = openKeyboardTestField(in: app)
        switchToCutlingKeyboard(in: app, showing: "Stamp")
        XCTAssertTrue(cutlingKeyboardIsUp(in: app, showing: "Stamp"), "Cutling did not come up")
        sleep(1)
        let before = field.value as? String ?? ""
        guard let card = cutlingKeyFrame("Stamp", in: app) ?? cutlingKeyFrame("Reply", in: app) else { return XCTFail("No card") }
        // (press seconds, drag in points, velocity): a slow drag, a quick flick, a short nudge, a press-then-drag, both ways.
        let drags: [(TimeInterval, CGFloat, XCUIGestureVelocity)] = [
            (0.05, -120, .slow), (0.05, 120, .slow), (0.01, -160, .fast), (0.01, 160, .fast),
            (0.05, -14, .slow), (0.05, 14, .slow), (0.3, -90, .default), (0.3, 90, .default), (0.01, -40, .fast), (0.01, 40, .fast)]
        for (index, drag) in drags.enumerated() {
            let start = screenPoint(card.midX, card.midY, in: app)
            start.press(forDuration: drag.0, thenDragTo: start.withOffset(CGVector(dx: 0, dy: drag.1)), withVelocity: drag.2, thenHoldForDuration: 0)
            sleep(1)
            let now = field.value as? String ?? ""
            print("SCROLL \(index) press \(drag.0) dy \(drag.1) typed \(now.count - before.count)")
            XCTAssertEqual(now, before, "Drag \(index) (press \(drag.0) s, \(drag.1) pt) typed a card")
        }
    }
}
