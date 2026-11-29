//
//  ProgrammableUITests.swift
//  CutlingUITests
//
//  Programmable cutlings in the iPhone keyboard (docs/plans/programmable-cutlings): a Shortcut result typed from its fresh
//  latest value with no question, an If decided by a choice, a lookup table, and a Shortcut result that reads a blank and
//  offers its 3-hour-old value on its own key. Seed: `-FILLIN_TEST -PROGRAMMABLE`. Shots go to $FORMAT_TEST_SHOTS as
//  prog_<name>.png and to the result bundle.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class ProgrammableUITests: XCTestCase {
    private let env = ProcessInfo.processInfo.environment

    override func setUpWithError() throws { continueAfterFailure = false }

    /// Leaves the store as the plain fill-in seed has it, so no later test sees these cutlings, their latest values or the
    /// remembered order number, whatever the run order.
    override func tearDownWithError() throws {
        let app = XCUIApplication()
        app.terminate()
        app.launchArguments = ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST"]
        app.launch()
        app.terminate()
    }

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = env["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("prog_\(name).png"))
        }
    }

    @MainActor
    func testKeyboardTypesProgrammableCutlings() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-PROGRAMMABLE"]
        app.launch(); app.terminate()
        addCutlingKeyboardInSettings()
        app.launch()
        let field = openKeyboardTestField(in: app)
        continueAfterFailure = true
        switchToCutlingKeyboard(in: app, showing: "Today's rate")
        continueAfterFailure = false
        if !cutlingKeyboardIsUp(in: app, showing: "Today's rate") {
            app.terminate(); app.launch(); _ = openKeyboardTestField(in: app)
            switchToCutlingKeyboard(in: app, showing: "Today's rate")
        }
        func keys() -> [String] { cutlingKeys(in: app)?.map(\.label) ?? [] }
        func tap(_ label: String) {
            var frame: CGRect?
            for _ in 0..<10 { frame = cutlingKeys(in: app)?.first { $0.label == label || $0.label.hasPrefix(label) }?.frame; if frame != nil { break }; usleep(500_000) }
            XCTAssertNotNil(frame, "No \(label) key (keys: \(keys()))")
            sleep(2)
            // The top of the key: a key the grid shows only partly (under Suggestions, above the bottom bar) is tapped
            // where it shows, never through to the bar beneath it.
            let f = frame ?? .zero
            screenPoint(f.midX, f.minY + min(12, f.height / 3), in: app).tap()
            sleep(2)
        }
        func text() -> String { (field.value as? String) ?? "" }
        shot("1-grid")

        // A fresh latest value is typed at once: no fill-in opens.
        tap("Today's rate")
        XCTAssertTrue(text().contains("USD 1 = Rp 16.245 right now."), "Shortcut result not typed: \(text())")
        shot("2-rate-typed")

        // A Shortcut result that reads a blank: its old value is offered on one key with its age, never typed on its own.
        tap("Parcel update")
        tap("A-20517")
        let tracking = keys()
        shot("5-old-value")
        XCTAssertTrue(tracking.contains { $0.hasPrefix("Delivered ·") }, "Old value not offered with its age: \(tracking)")
        tap("Delivered ·")
        if keys().contains(where: { $0.hasPrefix("Insert") }) { tap("Insert") }
        XCTAssertTrue(text().contains("Order A-20517 is Delivered."), "Old value not typed when chosen: \(text())")

        // An If follows the choice.
        tap("Plan reply")
        shot("3-plan-choice")
        tap("Pro")
        if keys().contains(where: { $0.hasPrefix("Insert") }) { tap("Insert") }
        XCTAssertTrue(text().contains("Plan Pro: support is included."), "If not decided by Pro: \(text())")

        // A lookup table asks for its key and types the row.
        tap("Courier link")
        shot("4-courier-keys")
        XCTAssertTrue(keys().contains { $0.hasPrefix("JNE") }, "Lookup keys not offered: \(keys())")
        tap("JNE")
        if keys().contains(where: { $0.hasPrefix("Insert") }) { tap("Insert") }
        XCTAssertTrue(text().contains("Track it at jne.co.id/track"), "Lookup not typed: \(text())")

        shot("6-done")
    }
}
