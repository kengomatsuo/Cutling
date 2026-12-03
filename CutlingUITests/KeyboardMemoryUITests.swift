//
//  KeyboardMemoryUITests.swift
//  CutlingUITests
//
//  Drives the Cutling keyboard through its heaviest moments with a store
//  filled past the caps, so scripts/keyboard-memory.sh can read the
//  keyboard process's memory from the host while it runs.
//
//  Runner environment (xcodebuild passes TEST_RUNNER_<NAME> as <NAME>):
//  MEMTEST_TEXT, MEMTEST_IMAGES  cutlings to seed (see seedForMemoryTest)
//  MEMTEST_FLINGS                flings each way through the grid (default 40)
//  MEMTEST_LOG                   host file that gets "<phase> <epoch seconds>" lines
//  MEMTEST_SHOTS                 host folder for a screenshot per phase
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class KeyboardMemoryUITests: XCTestCase {

    private let environment = ProcessInfo.processInfo.environment

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Notes the moment a phase starts, for the host's memory samples.
    private func mark(_ phase: String) {
        if let dir = environment["MEMTEST_SHOTS"] {
            let data = XCUIScreen.main.screenshot().pngRepresentation
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(phase).png"))
        }
        guard let path = environment["MEMTEST_LOG"] else { return }
        let line = "\(phase) \(Date().timeIntervalSince1970)\n"
        if let handle = FileHandle(forWritingAtPath: path) {
            handle.seekToEndOfFile()
            handle.write(Data(line.utf8))
            try? handle.close()
        } else {
            FileManager.default.createFile(atPath: path, contents: Data(line.utf8))
        }
    }

    @MainActor
    func testKeyboardMemory() throws {
        let textCount = environment["MEMTEST_TEXT"] ?? "0"
        let imageCount = environment["MEMTEST_IMAGES"] ?? "0"
        let flings = Int(environment["MEMTEST_FLINGS"] ?? "") ?? 40

        let app = XCUIApplication()
        // A text count of -1 or -2 is the stress seed (StressSeedData.swift) instead, the second up to the store's caps.
        let stress = textCount == "-1" || textCount == "-2"
        if stress {
            app.launchArguments += ["-STRESS_TEST"] + (textCount == "-2" ? ["-STRESS_MAX"] : [])
        } else {
            app.launchArguments += ["-MEMORY_TEST", "-MEMTEST_TEXT", textCount, "-MEMTEST_IMAGES", imageCount]
        }
        // The first launch seeds and registers the keyboard extension; the second finds the store filled.
        mark("launch1_start")
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        // The seed renders a 12-megapixel photo on the main thread, which can take minutes on a loaded Mac;
        // ending the app before it saves makes the second launch seed again from nothing. An empty store has no card to wait for.
        XCTAssertTrue((textCount == "0" && imageCount == "0") || card.waitForExistence(timeout: 600), "Seeding did not finish")
        mark("first_card_launch1")
        app.terminate()
        addCutlingKeyboardInSettings()
        // Time to the first card of a launch that finds the store filled, and from switching to the Cutling keyboard to its first key.
        mark("launch2_start")
        app.launch()
        _ = card.waitForExistence(timeout: 180)
        mark("first_card_launch2")

        // Images are seeded first, so the first key is Photo 1, or Snippet 1 without images; an empty store has none.
        let firstName: String? = stress ? "Ten thousand characters" : imageCount != "0" ? "Photo 1" : textCount != "0" ? "Snippet 1" : nil
        // MEMTEST_SPEED: the field is Safari's address field, not Cutling's own: with 5,000 cards in Cutling's grid each test query
        // of the app took about 50 s, and the keyboard, drawn in the host's window, was never shown while the host answered them.
        let speedRun = environment["MEMTEST_SPEED"] == "1"
        let host = speedRun ? XCUIApplication(bundleIdentifier: "com.apple.mobilesafari") : app
        let testField: XCUIElement
        if speedRun {
            app.terminate()
            host.launch()
            let address = host.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'TabBarItemTitle' OR label IN {'Address', 'Search or enter website name'}")).firstMatch
            XCTAssertTrue(address.waitForExistence(timeout: 20), "No address field in Safari")
            address.tap()
            sleep(2)
            testField = host.textFields.firstMatch
        } else {
            testField = openKeyboardTestField(in: app, seeded: firstName != nil)
        }
        // MEMTEST_TYPE: words typed before Cutling comes up, so the keyboard ranks the whole word index on its first read and on each change.
        if environment["MEMTEST_TYPE"] != nil { testField.typeText("snippet text about the order and the warehouse "); mark("typed") }
        mark("switch_start")
        // The stress set's first key is looked for by being any Cutling key, not by its name: on the iPad seat the named key was never
        // found though the keyboard was up (its footprint stood at 45 MB, the grid built), and the helper then kept switching
        // away from Cutling and back, which also grew the footprint. The keyboard is up when its root shows and no system key does.
        let upName = stress ? nil : firstName
        switchToCutlingKeyboard(in: host, showing: upName)
        XCTAssertTrue(cutlingKeyboardIsUp(in: host, showing: upName), "Cutling keyboard did not come up (keys: \(host.keys.count))")
        // What the keyboard shows, for a run that cannot find the first key.
        print("CUTLING-KEYS: " + (cutlingKeys(in: host) ?? []).prefix(14).map { "\($0.label)@\(Int($0.frame.minX)),\(Int($0.frame.minY))" }.joined(separator: " | "))
        mark("keyboard_up")
        sleep(3)
        guard let firstName else {
            mark("end")
            sleep(2)
            return
        }

        // Fling through the whole grid and back, so every card and thumbnail is built once. The first key's row
        // tops a grid at least 180 points tall on every screen shape.
        // The named key, else the first Cutling key in the lower half (a key's label is its name, a comma and its text).
        let half = host.frame.height / 2
        let first = cutlingKeyFrame(firstName, in: host)
            ?? cutlingKeys(in: host)?.first { $0.frame.midY > half && $0.label.contains(",") }?.frame ?? .zero
        // Each drag starts inside the grid and may end past it.
        let low = screenPoint(first.midX, first.minY + 140, in: host)
        let high = screenPoint(first.midX, first.minY + 10, in: host)
        mark("scroll_down")
        for _ in 0..<flings {
            low.press(forDuration: 0.05, thenDragTo: screenPoint(first.midX, first.minY - 40, in: host), withVelocity: .fast, thenHoldForDuration: 0)
        }
        sleep(2)
        mark("scroll_up")
        for _ in 0..<flings {
            high.press(forDuration: 0.05, thenDragTo: screenPoint(first.midX, first.minY + 190, in: host), withVelocity: .fast, thenHoldForDuration: 0)
        }
        sleep(2)

        // MEMTEST_SPEED: the moves whose time the keyboard logs (category speed, scripts/keyboard-speed.sh reads them): card
        // taps, space-bar trackpad drags and words typed for the Suggestions row, with the whole store loaded.
        if environment["MEMTEST_SPEED"] == "1" {
            mark("speed_taps")
            for _ in 0..<10 { screenPoint(first.midX, first.midY, in: host).tap(); usleep(600_000) }
            mark("speed_trackpad")
            let space = host.descendants(matching: .any).matching(NSPredicate(format: "label == 'Space'")).firstMatch
            if space.waitForExistence(timeout: 5) {
                for _ in 0..<3 {
                    let start = space.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                    start.press(forDuration: 0.8, thenDragTo: start.withOffset(CGVector(dx: -120, dy: 0)), withVelocity: .slow, thenHoldForDuration: 0.3)
                    sleep(1)
                }
            }
            mark("speed_suggest")
            testField.typeText("thanks for the order and the warehouse address ")
            sleep(2)
        }

        // Back at the top, the first key copies a full-size image.
        if imageCount != "0" || stress {
            mark("copy_image")
            screenPoint(first.midX, first.midY, in: host).tap()
            sleep(3)
        }
        mark("end")
        sleep(2)
    }
}
