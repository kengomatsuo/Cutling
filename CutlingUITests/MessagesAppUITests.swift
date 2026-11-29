//
//  MessagesAppUITests.swift
//  CutlingUITests
//
//  Cutling in Messages (docs/plans/imessage/design.md, cards IM1 to IM5): opens Cutling from Messages' + menu, stages a
//  picture, a GIF, a text cutling and a fill-in, opens search at full height, and in an empty store follows Create
//  Cutling into the app. Each step leaves a screenshot and Messages' element tree, so the walk's facts (the extension's
//  frame, what the field holds, whether the app opened) are read from them.
//  Shots: $FORMAT_TEST_SHOTS (scripts/ui-test.sh) or the result bundle.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

@MainActor
final class MessagesAppUITests: XCTestCase {
    private let cutling = XCUIApplication(bundleIdentifier: "com.matsuokengo.Cutling")
    private let messages = XCUIApplication(bundleIdentifier: "com.apple.MobileSMS")
    private var dir: String? { ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] }

    override func setUpWithError() throws {
        continueAfterFailure = true
        XCUIDevice.shared.appearance = .light
    }

    /// A screenshot, and with `tree` Messages' whole element tree (a full snapshot, slow on a loaded Mac, so only where a frame is measured).
    private func shot(_ name: String, tree: Bool = false) {
        let screen = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screen)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        let dump = tree ? messages.debugDescription : nil
        if let dump {
            let text = XCTAttachment(string: dump)
            text.name = name + ".tree"
            text.lifetime = .keepAlways
            add(text)
        }
        guard let dir else { return }
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        try? screen.pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/messages-\(name).png"))
        try? dump?.write(toFile: "\(dir)/messages-\(name).tree.txt", atomically: true, encoding: .utf8)
    }

    private func seed(_ extra: [String] = []) {
        cutling.launchArguments = ["-SNAPSHOT_MODE", "-PROMO_EVERY", "-PROMO_LANG", "en", "-MESSAGES_TEST", "-hasSeenInteractiveTutorial", "YES",
                                   "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + extra
        cutling.launch()
        sleep(6)
        cutling.terminate()
    }

    /// The message field: Messages names it messageBodyField; its element type has changed across iOS versions.
    private func messageField() -> XCUIElement {
        let named = messages.descendants(matching: .any).matching(identifier: "messageBodyField").firstMatch
        if named.waitForExistence(timeout: 20) { return named }
        return messages.textViews.firstMatch.exists ? messages.textViews.firstMatch : messages.textFields.firstMatch
    }

    private func fieldText() -> String {
        let field = messageField()
        return (field.value as? String) ?? ""
    }

    /// Messages' first-run sheets (Shared with You and What's New on a fresh simulator) and the simulator's Apple ID alert
    /// (SystemAlerts) stand over the conversation.
    private func dismissFirstRun() {
        SystemAlerts.dismiss()
        for _ in 0..<4 {
            guard let button = ["OK", "Continue", "Not Now", "Done", "Get Started"].lazy.map({ self.messages.buttons[$0] }).first(where: { $0.exists }) else { return }
            button.tap()
            sleep(1)
        }
    }

    /// The conversation with +1 888 555 1212 by its sms: link (the thread a seeded simulator already holds, else a new one,
    /// so no list cell is tapped: on a loaded iPad a cell went stale while the test acted), the field focused, then + and
    /// Cutling (on its More page when it is not in the list). Messages keeps + greyed while a new recipient is looked up.
    private func openCutling() {
        messages.terminate()
        messages.activate()
        XCTAssertTrue(messages.wait(for: .runningForeground, timeout: 20))
        sleep(3)
        dismissFirstRun()
        messages.open(URL(string: "sms:+18885551212")!)
        sleep(3)
        dismissFirstRun()
        let field = messageField()
        if field.exists { field.tap() }
        let add = messages.buttons.matching(NSPredicate(format: "label == 'add'")).firstMatch
        for _ in 0..<20 where add.exists && !add.isEnabled { sleep(1) }
        shot("00-conversation")
        if add.waitForExistence(timeout: 5), add.isEnabled { add.tap() } else if field.exists {
            // The + sits at the field's leading edge.
            let frame = field.frame
            messages.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: max(20, frame.minX - 26), dy: frame.midY)).tap()
        }
        sleep(2)
        shot("01-plus-menu")
        let row = messages.descendants(matching: .any).matching(NSPredicate(format: "label == 'Cutling'")).firstMatch
        if !row.waitForExistence(timeout: 4) {
            let more = messages.descendants(matching: .any).matching(NSPredicate(format: "label == 'More'")).firstMatch
            if more.exists { more.tap(); sleep(2); shot("01b-more") }
        }
        if !row.exists { messages.swipeUp(); sleep(1) }
        XCTAssertTrue(row.waitForExistence(timeout: 6), "Cutling is not in Messages' + menu")
        row.tap()
        sleep(4)
    }

    private func element(_ label: String) -> XCUIElement {
        messages.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    func testCompactExpandedAndInserts() {
        seed()
        openCutling()
        shot("02-compact-all", tree: true)
        XCTAssertTrue(element("Order update").waitForExistence(timeout: 8), "No cutlings in the Messages app")

        element("Images").tap()
        sleep(1)
        shot("03-images")
        element("Yay").tap()
        sleep(3)
        shot("04-gif-staged")
        element("Size chart").tap()
        sleep(3)
        shot("05-second-picture")

        element("Text").tap()
        sleep(1)
        element("Thank you").tap()
        sleep(2)
        shot("06-text-staged")
        print("MESSAGES-FIELD after text: \(fieldText())")

        element("All").tap()
        sleep(1)
        element("Order update").tap()
        sleep(2)
        shot("07-fill-asks")
        element("Maya").tap()
        sleep(3)
        shot("08-fill-staged")
        let text = fieldText()
        print("MESSAGES-FIELD after fill-in: \(text)")
        XCTAssertTrue(text.contains("Maya"), "The filled cutling is not in the field: \(text)")

        element("Search").tap()
        sleep(3)
        shot("09-expanded-search", tree: true)
        messages.typeText("size")
        sleep(1)
        shot("10-search-results")

        XCUIDevice.shared.appearance = .dark
        sleep(2)
        shot("11-dark")
        XCUIDevice.shared.appearance = .light
    }

    func testEmptyCreatesInApp() {
        seed(["-MESSAGES_EMPTY"])
        openCutling()
        shot("20-empty")
        let create = element("Create Cutling")
        XCTAssertTrue(create.waitForExistence(timeout: 8), "No Create Cutling button")
        create.tap()
        sleep(1)
        shot("21-create-menu")
        element("Text Cutling").tap()
        let opened = cutling.wait(for: .runningForeground, timeout: 10)
        sleep(2)
        let screen = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screen)
        attachment.name = "22-app-opened"
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir { try? screen.pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/messages-22-app-opened.png")) }
        print("MESSAGES-OPEN app foreground: \(opened)")
        XCTAssertTrue(opened, "Create Cutling did not open the app")
    }
}
