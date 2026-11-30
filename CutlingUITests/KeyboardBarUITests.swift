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

    /// Ends each test on the Home Screen, so the keyboard is dismissed by its host before the next test terminates that
    /// host. Killing a host with the Cutling keyboard still up made iOS 27.2's ExtensionKit send the live keyboard
    /// process a request with no host ("spurious launch"), which aborted it inside ExtensionFoundation
    /// (`-[_NSXPCDistantObject ___nsx_pingHost:]: unrecognized selector`, integration round 2).
    override func tearDownWithError() throws {
        MainActor.assumeIsolated { XCUIApplication(bundleIdentifier: "com.apple.springboard").activate() }
        sleep(2)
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

    /// After a tap on Add from Clipboard: answers a paste prompt if one shows (in the keyboard's host or SpringBoard),
    /// shoots the toast while it is up, and logs which toast or prompt was seen, so a run that saves nothing says why.
    @MainActor
    private func afterAddFromClipboard(in app: XCUIApplication, shotName: String) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        var seen: [String] = []
        var shotTaken = false
        for _ in 0..<8 {
            for allow in [app.buttons["Allow Paste"].firstMatch, springboard.buttons["Allow Paste"].firstMatch] where allow.exists {
                seen.append("Allow Paste")
                allow.tap()
            }
            for word in ["Added!", "Added · 1 free left", "Clipboard Empty", "Full Access Required"] where keyboardElement(word, in: app) != nil {
                seen.append(word)
            }
            if !shotTaken, !seen.isEmpty { shot(shotName); shotTaken = true }
            usleep(250_000)
        }
        if !shotTaken { shot(shotName) }
        print("KBBAR-ADD seen=\(Array(Set(seen)))")
    }

    /// Launches Cutling with `seed`, adds the keyboard, and brings it up in the setup guide's Try It field. With
    /// `clipboard`, that text is typed and cut there first, on the system keyboard, as a person copies something.
    @MainActor
    private func keyboardUp(_ seed: [String], fullAccess: Bool = true, showing name: String,
                            clipboard: String? = nil) -> (XCUIApplication, XCUIElement) {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID] + seed
        if !seed.contains("-UnlockAsNewUser") { app.launchArguments.append("-UnlockAsPastBuyer") }
        app.launch()
        app.terminate()
        addCutlingKeyboardInSettings()
        setFullAccess(fullAccess)
        app.launch()
        let field = openKeyboardTestField(in: app)
        if let clipboard { putOnClipboard(clipboard, typingIn: field, app: app) }
        switchToCutlingKeyboard(in: app, showing: name)
        XCTAssertTrue(cutlingKeyboardIsUp(in: app, showing: name), "Cutling keyboard did not come up")
        sleep(2)
        return (app, field)
    }

    /// Closes the Add key's menu with a tap outside it, on the keyboard's own empty ground: below the cards on an iPad, the
    /// strip above the first row of cards on an iPhone (the row under the keys is the system's, not the keyboard's). A tap in
    /// the host's field never reaches the keyboard process's menu (round 2: the menu stayed while the field took the tap).
    @MainActor
    private func tapOutsideMenu(_ app: XCUIApplication) {
        if UIDevice.current.userInterfaceIdiom == .pad {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).tap()
        } else {
            let keyboard = app.keyboards.firstMatch
            let top = keyboard.exists ? keyboard.frame.minY : app.frame.height * 0.6
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.midX, dy: top + 15)).tap()
        }
        sleep(1)
    }

    // MARK: - Tests

    /// At rest, the Add key's menu, a tap outside it, Add from Clipboard and its toast, with Full Access on.
    @MainActor
    func testRestMenuAndAdd() throws {
        let (app, field) = keyboardUp(["-SNAPSHOT_MODE"], showing: "Bank Account", clipboard: "Gate 2207, then the lift to floor 4")
        shot("01-rest-full-access")
        let before = field.value as? String ?? ""

        if hasAddKey(in: app) {
            tapKeyboardElement("Add", in: app)
            sleep(1)
            shot("02-menu-full-access")
            // While the menu is open the keyboard's keys leave the accessibility tree, so the shot is the proof that the
            // keyboard stays up; the menu's lines are read here.
            XCTAssertNotNil(keyboardElement("Add from Clipboard", in: app), "The menu has no Add from Clipboard")
            XCTAssertNotNil(keyboardElement("Open Cutling", in: app), "The menu has no Open Cutling")
            XCTAssertNil(keyboardElement("Enable Full Access for Clipboard", in: app), "Full Access line shown with Full Access on")
            tapOutsideMenu(app)
            shot("03-after-outside-tap")
            XCTAssertNil(keyboardElement("Open Cutling", in: app), "The menu stayed after a tap outside it")
            XCTAssertTrue(cutlingKeyboardIsUp(in: app, showing: "Bank Account"), "The keyboard went down with the menu")
            XCTAssertEqual(field.value as? String ?? "", before, "A tap outside the menu typed into the field")
            shot("03-menu-closed")
        }

        choose("Add from Clipboard", in: app)
        afterAddFromClipboard(in: app, shotName: "04-toast")
        sleep(2)
        shot("05-after-add")
        XCTAssertNotNil(cutlingKeys(in: app)?.first { $0.label.hasPrefix("Clip:") }, "No new Clip key after Add from Clipboard")
        XCTAssertEqual(field.value as? String ?? "", before, "Add from Clipboard typed into the field")
    }

    /// With 40 cutlings, the keys wholly in view at rest: 6 on an iPhone, three rows of the iPad's columns (15 on a
    /// 13-inch iPad, 12 on an 11-inch). The build before the change shows a row fewer and only logs its count.
    @MainActor
    func testWholeKeysAtRest() throws {
        let (app, _) = keyboardUp(["-MEMORY_TEST", "-MEMTEST_TEXT", "40", "-MEMTEST_IMAGES", "0"], showing: "Snippet 1")
        shot("06-rest-40")
        let keys = (cutlingKeys(in: app) ?? []).filter { $0.label.hasPrefix("Snippet") }
        // The grid ends a key spacing above the bottom row, whose top is the delete key's (the Add key's on the new build).
        let bottomRow = keyboardElement("Add", in: app) ?? keyboardElement("Delete", in: app) ?? keyboardElement("delete", in: app)
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        let spacing: CGFloat = isPad ? 8 : 6
        let top = keys.map(\.frame.minY).min() ?? 0
        let bottom = (bottomRow?.minY ?? 0) - spacing
        let whole = keys.filter { $0.frame.minY >= top - 0.5 && $0.frame.maxY <= bottom + 0.5 }
        let columns = Set(keys.map { Int($0.frame.minX.rounded()) }).count
        print("KBBAR-WHOLE whole=\(whole.count) columns=\(columns) top=\(top) bottom=\(bottom) keys=\(keys.count)")
        if hasAddKey(in: app) {
            XCTAssertEqual(whole.count, isPad ? columns * 3 : 6, "Whole keys at rest")
        }
    }

    /// With Full Access off: at rest, the menu's first line, the Full Access line after an image tap, and its place kept
    /// once a text cutling is typed.
    @MainActor
    func testFullAccessOff() throws {
        // The every-app seed holds an image cutling, Size chart.
        let (app, field) = keyboardUp(["-SNAPSHOT_MODE", "-PROMO_EVERY"], fullAccess: false, showing: "Home address")
        defer { setFullAccess(true) }
        shot("11-rest-no-full-access")
        if hasAddKey(in: app) {
            tapKeyboardElement("Add", in: app)
            sleep(1)
            shot("12-menu-no-full-access")
            XCTAssertNotNil(keyboardElement("Enable Full Access for Clipboard", in: app), "No Full Access line in the menu")
            XCTAssertNotNil(keyboardElement("Open Cutling", in: app), "The menu has no Open Cutling")
            XCTAssertNil(keyboardElement("Add from Clipboard", in: app), "Add from Clipboard shown without Full Access")
            tapOutsideMenu(app)
        }
        let image = "Size chart"
        for _ in 0..<6 where cutlingKeyFrame(image, in: app) == nil {
            if let grid = cutlingKeys(in: app)?.first?.frame {
                screenPoint(grid.midX, grid.midY + 60, in: app).press(forDuration: 0.05, thenDragTo: screenPoint(grid.midX, grid.midY - 60, in: app))
            }
            sleep(1)
        }
        guard let frame = cutlingKeyFrame(image, in: app) else {
            print("KBBAR-KEYS \(cutlingKeys(in: app)?.map(\.label) ?? [])")
            XCTFail("No \(image) key")
            return
        }
        screenPoint(frame.midX, frame.midY, in: app).tap()
        sleep(2)
        shot("13-full-access-line")
        XCTAssertNotNil(keyboardElement("Enable Full Access for Clipboard", in: app), "No Full Access line after an image tap")
        // A typed cutling clears the line; on the new build its place stays. Account number's text has no words, so
        // typing it adds no Suggestions row (a cutling's own words rank it, as Home address's do), which would move the grid.
        if let text = cutlingKeyFrame("Account number", in: app) {
            screenPoint(text.midX, text.midY, in: app).tap()
            sleep(2)
            shot("14-after-typing")
            if hasAddKey(in: app) {
                XCTAssertNil(keyboardElement("Enable Full Access for Clipboard", in: app), "The Full Access line stayed after typing")
                XCTAssertNotNil(cutlingKeyFrame("Account number", in: app), "The keys moved after typing")
                XCTAssertEqual(cutlingKeyFrame("Account number", in: app)?.minY ?? 0, text.minY, accuracy: 1, "The grid moved after typing")
            }
        }
    }

    /// At the free limit, Add from Clipboard brings the hand-off into the top row.
    @MainActor
    func testHandOff() throws {
        let (app, _) = keyboardUp(["-UNLOCK_TEST", "-UnlockAsNewUser", "-UnlockDemoStore", "-hasCompletedSetup", "YES",
                                   "-hasSeenInteractiveTutorial", "YES"], showing: "Home address", clipboard: "Locker 14, code 0915")
        shot("21-rest-free-limit")
        choose("Add from Clipboard", in: app)
        afterAddFromClipboard(in: app, shotName: "22-hand-off-arriving")
        sleep(1)
        shot("22-hand-off")
        let bar = app.descendants(matching: .any)["keyboardUnlockBar"].firstMatch
        XCTAssertTrue(keyboardElement("5 of 5 free used. Unlock to save this.", in: app) != nil || bar.exists, "No hand-off at the free limit")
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

    /// Open Cutling, from another app's field (a new message in Messages), brings Cutling to the front.
    @MainActor
    func testOpenCutlingFromMessages() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-SNAPSHOT_MODE", "-UnlockAsPastBuyer"]
        app.launch()
        app.terminate()
        addCutlingKeyboardInSettings()
        setFullAccess(true)
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 60), "No cards")
        let messages = openMessagesWithCutling(showing: "Bank Account")
        sleep(2)
        shot("41-messages-rest")
        if hasAddKey(in: messages) {
            choose("Open Cutling", in: messages, shotName: "42-messages-menu")
        } else {
            tapKeyboardElement("arrow.up.forward.square", in: messages)
        }
        let open = messages.buttons["Open"].firstMatch
        if open.waitForExistence(timeout: 3) { open.tap() }
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 15), "Open Cutling did not bring Cutling to the front")
        sleep(1)
        shot("43-cutling-opened")
    }
}

private extension CGRect {
    var nonEmpty: CGRect? { isEmpty ? nil : self }
}
