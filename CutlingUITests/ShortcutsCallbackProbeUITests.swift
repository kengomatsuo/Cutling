//
//  ShortcutsCallbackProbeUITests.swift
//  CutlingUITests
//
//  What Shortcuts' x-callback-url hands back when the shortcut is missing or the person stops it: the run's callbacks
//  point at http://127.0.0.1:8765 (a server the job starts, scripts/shortcuts-callback-probe.sh), Shortcuts' alert is
//  answered, and the server prints each callback's query. Cutling's ShortcutRunner reads these same parameters.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class ShortcutsCallbackProbeUITests: XCTestCase {
    @MainActor func testMissingShortcutCallback() throws {
        let callbacks = ["x-success": "ok", "x-error": "err", "x-cancel": "cancel"]
            .map { "\($0.key)=" + "http://127.0.0.1:8765/\($0.value)".addingPercentEncoding(withAllowedCharacters: .alphanumerics)! }
            .joined(separator: "&")
        let url = URL(string: "shortcuts://x-callback-url/run-shortcut?name=No%20Such%20Shortcut%20Probe&" + callbacks)!
        XCUIDevice.shared.system.open(url)
        let shortcuts = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        XCTAssertTrue(shortcuts.wait(for: .runningForeground, timeout: 20))
        let ok = shortcuts.buttons["OK"].firstMatch
        XCTAssertTrue(ok.waitForExistence(timeout: 20), "No alert")
        sleep(1)
        ok.tap()
        sleep(8)
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        let addr = safari.textFields.firstMatch
        print("PROBE safari state \(safari.state.rawValue) url \(addr.exists ? (addr.value as? String ?? "") : "")")
    }
}
