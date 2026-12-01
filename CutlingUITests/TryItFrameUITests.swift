//
//  TryItFrameUITests.swift
//  CutlingUITests
//
//  Store frame 04: the setup guide's Try It page in dark mode, with the Cutling keyboard up and
//  the first seeded cutling typed into the try field. One run per store language and device:
//
//    FRAME_LANGUAGE=de-DE FRAME_SHOTS=<dir> scripts/frame04.sh
//
//  The keyboard is added in Settings once per simulator; Settings stays in English, as fastlane
//  snapshot leaves it, and only the app runs in the store language.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class TryItFrameUITests: SetupMockTestCase {
    /// The store's folder name for Norwegian is "no", the app's localisation is "nb"; launched as "no" the app falls back to English.
    static func appLanguage(_ store: String) -> String { store == "no" ? "nb" : store }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Turns the keyboard on the way a buyer does, once per simulator: a fresh install opens the setup guide, whose
    /// Open Settings lands on Cutling's page in Settings (Keyboards, the Cutling switch, Full Access). Writing iOS's
    /// keyboard list directly left a store simulator showing only the Emoji key (2026-11-22).
    @MainActor func testAddKeyboard() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        let next = app.buttons["continueButton"].firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 30), "Setup guide did not open")
        next.tap()
        sleep(2)
        let open = app.buttons["openSettingsButton"].firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 10), "No Open Settings button")
        open.tap()
        walkSettings("frame04")
        XCUIApplication(bundleIdentifier: "com.apple.Preferences").terminate()
    }

    @MainActor func testTryItFrame() throws {
        let env = ProcessInfo.processInfo.environment
        let language = env["FRAME_LANGUAGE"] ?? "en-US"
        // scripts/frame04.sh puts Cutling into iOS's keyboard list; Settings is the fallback.
        if env["FRAME_SETTINGS"] == "1" { addCutlingKeyboardInSettings() }

        let app = XCUIApplication()
        // -OPEN_TRY_IT opens the guide's Try It page itself: walking the guide there missed its Continue on the iPad.
        app.launchArguments += ["-SNAPSHOT_MODE", "-SNAPSHOT_DARK", "YES", "-hasSeenInteractiveTutorial", "YES", "-OPEN_TRY_IT",
                                "-AppleLanguages", "(\(Self.appLanguage(language)))", "-AppleLocale", language.replacingOccurrences(of: "-", with: "_")]
        app.launch()
        _ = openKeyboardTestField(in: app)
        // The field opens on Apple's keyboard (frame04.sh); one globe tap brings up Cutling, the other of the two keyboards.
        // FRAME_OPEN_ON_CUTLING: the field opens on Cutling itself and needs no globe.
        if (try? app.snapshot()).map({ count(.key, in: $0) }) ?? 0 > 0 {
            let globe = keyboardGlobe(in: app)
            XCTAssertTrue(globe.waitForExistence(timeout: 10), "No globe key on Apple's keyboard")
            globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            sleep(4)
        }

        // The first seeded cutling (Home Address in every language) is the grid's first key. iOS 27.2 sometimes gives a
        // keyboard extension an accessibility root of zero size with no children (testmanagerd reads {0,0,0,0} where a
        // whole keyboard reads {0,0,1024,328}), so its keys cannot be found by name. The app's own tree still holds the
        // keyboard's place, so the first card is tapped where Cutling's layout puts it (KeyStyle: side padding, the row
        // spacing above the first row, card size), and the typed address proves it was Cutling's key.
        let point: CGPoint
        // Right to left the grid starts at the right: the first card is the top row's rightmost.
        let rtl = ["ar", "he", "ur", "fa"].contains(String(language.prefix(2)))
        let keysOnScreen = (cutlingKeys(in: app) ?? []).filter { !$0.label.isEmpty }
        let topRow = keysOnScreen.map(\.frame.minY).min()
        let rowKeys = keysOnScreen.filter { topRow != nil && abs($0.frame.minY - topRow!) < 2 }
        if let first = rtl ? rowKeys.max(by: { $0.frame.minX < $1.frame.minX }) : rowKeys.min(by: { $0.frame.minX < $1.frame.minX }) {
            point = CGPoint(x: first.frame.midX, y: first.frame.midY)
        } else {
            let tree = try XCTUnwrap(try? app.snapshot())
            let systemKeys = tree.children.reduce(0) { $0 + count(.key, in: $1) }
            if systemKeys > 0, let dir = env["FRAME_SHOTS"] {
                try? app.debugDescription.write(toFile: "\(dir)/\(language)-globe-tree.txt", atomically: true, encoding: .utf8)
            }
            XCTAssertEqual(systemKeys, 0, "Apple's keyboard is still up: the globe tap did not switch")
            let place = try XCTUnwrap(keyboardPlace(in: tree), "No keyboard place in the app's tree")
            let pad = place.width >= 600
            let side: CGFloat = pad ? 6 : 10, gap: CGFloat = pad ? 11 : 9, top: CGFloat = pad ? 7 : 6
            let cardHeight: CGFloat = pad ? 76 : 64, columns: CGFloat = pad ? 5 : 2
            let cardWidth = (place.width - side * 2 - gap * (columns - 1)) / columns
            let x = rtl ? place.maxX - side - cardWidth / 2 : place.minX + side + cardWidth / 2
            point = CGPoint(x: x, y: place.minY + top + cardHeight / 2)
            print("TRYIT tapping by place \(point) in keyboard place \(place)")
        }
        screenPoint(point.x, point.y, in: app).tap()
        sleep(3)
        let field = keyboardTestField(in: app)
        // An empty field reads its placeholder as its value.
        let typed = ((field.value as? String) ?? "") == (field.placeholderValue ?? "") ? "" : ((field.value as? String) ?? "")
        if typed.isEmpty, let dir = env["FRAME_SHOTS"] {
            try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(language)-no-cutling.png"))
            try? app.debugDescription.write(toFile: "\(dir)/\(language)-tree.txt", atomically: true, encoding: .utf8)
        }
        XCTAssertFalse(typed.isEmpty, "Cutling typed nothing into the field")

        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = env["FRAME_SHOTS"] {
            try shot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(language).png"))
        }
    }

    /// Store capture 02_MainGrid: the seeded grid in light mode, as fastlane snapshot's testTakeScreenshots shoots it,
    /// without the Settings walk that capture does first. FRAME_TEST=testMainGridFrame scripts/frame04.sh runs it.
    @MainActor func testMainGridFrame() throws {
        let env = ProcessInfo.processInfo.environment
        let language = env["FRAME_LANGUAGE"] ?? "en-US"
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-hasSeenInteractiveTutorial", "YES",
                                "-AppleLanguages", "(\(Self.appLanguage(language)))", "-AppleLocale", language.replacingOccurrences(of: "-", with: "_")]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 30), "Seed data cards did not appear")
        sleep(2)
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = env["FRAME_SHOTS"] {
            try shot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(language).png"))
        }
    }

    private func count(_ type: XCUIElement.ElementType, in node: XCUIElementSnapshot) -> Int {
        (node.elementType == type ? 1 : 0) + node.children.reduce(0) { $0 + count(type, in: $1) }
    }

    /// The keyboard's place on screen as the app sees it: the remote keyboard's placeholder, the deepest full-width element
    /// in the bottom half that is between 200 and 500 points tall.
    private func keyboardPlace(in tree: XCUIElementSnapshot) -> CGRect? {
        let screen = tree.frame
        var best: CGRect?
        func walk(_ node: XCUIElementSnapshot) {
            let f = node.frame
            if abs(f.width - screen.width) < 1, f.height > 200, f.height < 500, f.minY > screen.height / 2 { best = f }
            node.children.forEach(walk)
        }
        walk(tree)
        return best
    }
}
