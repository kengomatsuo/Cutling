//
//  AppleCheckmarkListsUITests.swift
//  CutlingUITests
//
//  Apple's own one-pick lists in Settings, photographed for where a list ticks its picked row (the date editor's lists follow them).
//  A reference for the side-by-side, not part of the journeys. Screenshots go to $FORMAT_TEST_SHOTS as date_<nn>_<what>.png.
//
//    scripts/ui-test.sh AppleCheckmarkListsUITests
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class AppleCheckmarkListsUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private var step = 0

    private func shot(_ name: String) {
        step += 1
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] {
            let file = String(format: "date_%02d_%@.png", step, name)
            try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent(file))
        }
    }

    /// Apple's own one-pick lists in Settings, for where a list ticks its picked row: the date format, the temperature unit,
    /// Auto-Lock and Calendar's default alert. Each step is skipped if this iOS words or files it differently.
    @MainActor
    func testAppleCheckmarkLists() throws {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        settings.launch()
        @discardableResult
        func open(_ name: String) -> Bool {
            let target = settings.cells.containing(.staticText, identifier: name).firstMatch.exists
                ? settings.cells.containing(.staticText, identifier: name).firstMatch
                : settings.staticTexts[name].firstMatch
            for _ in 0..<8 where !(target.exists && target.isHittable) { settings.swipeUp(velocity: .slow) }
            guard target.exists else { return false }
            target.tap()
            sleep(1)
            return true
        }
        func back() {
            settings.navigationBars.buttons.firstMatch.tap()
            sleep(1)
        }
        func root() {
            settings.terminate()
            settings.launch()
            sleep(2)
        }
        if open("General"), open("Language & Region") {
            if open("Date Format") { shot("apple_settings_date_format"); back() }
            if open("Temperature") { shot("apple_settings_temperature"); back() }
            if open("First Day of Week") { shot("apple_settings_first_day_of_week"); back() }
        }
        root()
        if open("Display & Brightness"), open("Auto-Lock") { shot("apple_settings_auto_lock") }
        root()
        if open("Apps"), open("Calendar"), open("Default Alert Times"), open("Events") { shot("apple_calendar_default_alert") }
        settings.terminate()
    }
}
