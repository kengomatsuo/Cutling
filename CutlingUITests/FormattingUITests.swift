//
//  FormattingUITests.swift
//  CutlingUITests
//
//  Checks what the Cutling keyboard types for Plain, Formatted and Code
//  cutlings, and how the editor shows each format. Adds the keyboard
//  through Settings first.
//  Screenshots go to $FORMAT_TEST_SHOTS when set.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class FormattingUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
        MainActor.assumeIsolated { dismissesSystemPrompts() } // XCTest runs setUp on the main thread
    }

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
    }

    /// Waits for the field to hold `expected`: on a loaded Mac the keyboard's insert can land seconds after the tap.
    @MainActor
    private func expectValue(of field: XCUIElement, _ expected: String, _ message: String) {
        let filled = expectation(for: NSPredicate(format: "value == %@", expected), evaluatedWith: field)
        if XCTWaiter.wait(for: [filled], timeout: 15) != .completed {
            XCTAssertEqual(field.value as? String, expected, message)
        }
    }
}
