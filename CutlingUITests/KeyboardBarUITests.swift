//
//  KeyboardBarUITests.swift
//  CutlingUITests
//
//  The keyboard without its top bar (docs/plans/keyboard-bar): the grid at rest, the Add key's menu with Full Access
//  on and off, Add from Clipboard and its toast, the Full Access line after an image tap, the free-limit hand-off,
//  a fill-in, and Open Cutling from another app. The same tests run on the build before the change, where they tap
//  today's bar instead of the Add key, so each shot has its before beside it.
//  Screenshots go to $FORMAT_TEST_SHOTS when set, named after $KBBAR_TAG (before-light, after-dark, ...).
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class KeyboardBarUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
        MainActor.assumeIsolated { dismissesSystemPrompts() }
    }

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let tag = ProcessInfo.processInfo.environment["KBBAR_TAG"].map { "\($0)-" } ?? ""
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = tag + name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(tag)\(name).png"))
        }
    }

    // MARK: - Finding things on the keyboard

    /// True on the build with the Add key; the build before the change has today's bar instead.
    @MainActor
    private func hasAddKey(in app: XCUIApplication) -> Bool {
        keyboardElement("Add", in: app) != nil
    }

    /// Opens the Add key's menu (new build) and picks `line`; on the old build `line` is today's bar button itself.
    @MainActor
    private func choose(_ line: String, in app: XCUIApplication, shotName: String? = nil) {
        if hasAddKey(in: app) {
            tapKeyboardElement("Add", in: app)
            sleep(1)
            if let shotName { shot(shotName) }
        }
        tapKeyboardElement(line, in: app)
    }

    @MainActor
    private func allowPasteIfAsked() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow Paste"].firstMatch
        if allow.waitForExistence(timeout: 2) { allow.tap() }
    }

    /// Launches Cutling with `seed`, adds the keyboard, and brings it up in the setup guide's Try It field.
    @MainActor
    private func keyboardUp(_ seed: [String], fullAccess: Bool = true, showing name: String) -> (XCUIApplication, XCUIElement) {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID] + seed
        app.launch()
        app.terminate()
        addCutlingKeyboardInSettings()
        setFullAccess(fullAccess)
        app.launch()
        let field = openKeyboardTestField(in: app)
        switchToCutlingKeyboard(in: app, showing: name)
        XCTAssertTrue(cutlingKeyboardIsUp(in: app, showing: name), "Cutling keyboard did not come up")
        sleep(2)
        return (app, field)
    }

    // MARK: - Tests

    /// At rest, the Add key's menu, a tap outside it, Add from Clipboard and its toast, with Full Access on.
    @MainActor
    func testRestMenuAndAdd() throws {
        let (app, field) = keyboardUp(["-SNAPSHOT_MODE"], showing: "Bank Account")
        shot("01-rest-full-access")
        let before = field.value as? String ?? ""

        if hasAddKey(in: app) {
            tapKeyboardElement("Add", in: app)
            sleep(1)
            shot("02-menu-full-access")
            XCTAssertNotNil(keyboardElement("Add from Clipboard", in: app), "The menu has no Add from Clipboard")
            XCTAssertNotNil(keyboardElement("Open Cutling", in: app), "The menu has no Open Cutling")
            XCTAssertNil(keyboardElement("Enable Full Access for Clipboard", in: app), "Full Access line shown with Full Access on")
            XCTAssertTrue(cutlingKeyboardIsUp(in: app), "The keyboard went down when the menu opened")
            // A tap outside the menu closes it and types nothing.
            screenPoint(app.frame.width / 2, 120, in: app).tap()
            sleep(1)
            XCTAssertNil(keyboardElement("Open Cutling", in: app), "The menu stayed after a tap outside it")
            XCTAssertEqual(field.value as? String ?? "", before, "A tap outside the menu typed into the field")
            shot("03-menu-closed")
        }

        UIPasteboard.general.string = "Gate 2207#, then the lift to floor 4"
        choose("Add from Clipboard", in: app)
        allowPasteIfAsked()
        usleep(400_000)
        shot("04-toast")
        sleep(3)
        shot("05-after-add")
        XCTAssertNotNil(cutlingKeys(in: app)?.first { $0.label.hasPrefix("Clip:") }, "No new Clip key after Add from Clipboard")
        XCTAssertEqual(field.value as? String ?? "", before, "Add from Clipboard typed into the field")
    }

    /// With Full Access off: at rest, the menu's first line, the Full Access line after an image tap, and its place kept
    /// once a text cutling is typed.
    @MainActor
    func testFullAccessOff() throws {
        // The every-app seed holds an image cutling, Size chart.
        let (app, _) = keyboardUp(["-SNAPSHOT_MODE", "-PROMO_EVERY"], fullAccess: false, showing: "Home address")
        defer { setFullAccess(true) }
        shot("11-rest-no-full-access")
        if hasAddKey(in: app) {
            tapKeyboardElement("Add", in: app)
            sleep(1)
            shot("12-menu-no-full-access")
            XCTAssertNotNil(keyboardElement("Enable Full Access for Clipboard", in: app), "No Full Access line in the menu")
            XCTAssertNotNil(keyboardElement("Open Cutling", in: app), "The menu has no Open Cutling")
            XCTAssertNil(keyboardElement("Add from Clipboard", in: app), "Add from Clipboard shown without Full Access")
            screenPoint(app.frame.width / 2, 120, in: app).tap()
            sleep(1)
        }
        // An image cutling: scroll the grid to its end, where the seeded Size chart sits.
        let image = "Size chart"
        for _ in 0..<6 where cutlingKeyFrame(image, in: app) == nil {
            if let grid = cutlingKeys(in: app)?.first?.frame {
                screenPoint(grid.midX, grid.midY + 60, in: app).press(forDuration: 0.05, thenDragTo: screenPoint(grid.midX, grid.midY - 60, in: app))
            }
            sleep(1)
        }
        if let frame = cutlingKeyFrame(image, in: app) {
            screenPoint(frame.midX, frame.midY, in: app).tap()
            sleep(2)
            shot("13-full-access-line")
            XCTAssertNotNil(keyboardElement("Enable Full Access for Clipboard", in: app), "No Full Access line after an image tap")
        } else {
            XCTFail("No \(image) key")
        }
        // A typed cutling clears the line; on the new build its place stays.
        if let text = cutlingKeys(in: app)?.first(where: { !$0.label.hasPrefix(image) && !$0.label.isEmpty && $0.frame.height > 40 }) {
            screenPoint(text.frame.midX, text.frame.midY, in: app).tap()
            sleep(2)
            shot("14-after-typing")
        }
    }

    /// At the free limit, Add from Clipboard brings the hand-off into the top row.
    @MainActor
    func testHandOff() throws {
        let (app, _) = keyboardUp(["-UNLOCK_TEST", "-UnlockAsNewUser", "-UnlockDemoStore", "-hasCompletedSetup", "YES",
                                   "-hasSeenInteractiveTutorial", "YES"], showing: "Home address")
        shot("21-rest-free-limit")
        UIPasteboard.general.string = "Locker 14, code 0915"
        choose("Add from Clipboard", in: app)
        allowPasteIfAsked()
        sleep(2)
        shot("22-hand-off")
        XCTAssertNotNil(keyboardElement("5 of 5 free used. Unlock to save this.", in: app) ?? app.descendants(matching: .any)["keyboardUnlockBar"].firstMatch.frame.nonEmpty,
                        "No hand-off at the free limit")
    }

    /// A fill-in has its bar in the top row and the Add key dimmed.
    @MainActor
    func testFillIn() throws {
        let (app, _) = keyboardUp(["-FILLIN_TEST", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"], showing: "Reply")
        shot("31-rest-fill-in-seed")
        let frame = cutlingKeyFrame("Reply", in: app)
        XCTAssertNotNil(frame, "No Reply key")
        if let frame { screenPoint(frame.midX, frame.midY, in: app).tap() }
        sleep(2)
        shot("32-fill-in")
    }

    /// Open Cutling, from another app's field (Safari's address bar), brings Cutling to the front.
    @MainActor
    func testOpenCutlingFromSafari() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-SNAPSHOT_MODE"]
        app.launch()
        app.terminate()
        addCutlingKeyboardInSettings()
        setFullAccess(true)
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 60), "No cards")
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        safari.launch()
        let address = safari.textFields.firstMatch.exists ? safari.textFields.firstMatch : safari.buttons["TabBarItemTitle"].firstMatch
        if address.waitForExistence(timeout: 10) { address.tap() }
        XCTAssertTrue(safari.keyboards.firstMatch.waitForExistence(timeout: 20), "No keyboard in Safari")
        switchToCutlingKeyboard(in: safari, showing: "Bank Account")
        sleep(2)
        shot("41-safari-rest")
        if hasAddKey(in: safari) {
            choose("Open Cutling", in: safari, shotName: "42-safari-menu")
        } else {
            tapKeyboardElement("arrow.up.forward.square", in: safari)
        }
        let open = safari.buttons["Open"].firstMatch
        if open.waitForExistence(timeout: 3) { open.tap() }
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15), "Open Cutling did not bring Cutling to the front")
        sleep(1)
        shot("43-cutling-opened")
    }
}

private extension CGRect {
    var nonEmpty: CGRect? { isEmpty ? nil : self }
}
