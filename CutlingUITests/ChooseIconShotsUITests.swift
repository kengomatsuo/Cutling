//
//  ChooseIconShotsUITests.swift
//  CutlingUITests
//
//  Choose Icon opened from the editor, as people open it, photographed at rest and scrolled into the symbols: the proof
//  for the icon's place under the bar (REL-74) and the whole SF Symbols list, without an Xcode preview. The pictures go to
//  ~/Downloads/Claude/cutling-choose-icon on the Mac, named for the device.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class ChooseIconShotsUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func save(_ name: String) {
        let home = ProcessInfo.processInfo.environment["SIMULATOR_HOST_HOME"] ?? NSHomeDirectory()
        let folder = URL(fileURLWithPath: home).appendingPathComponent("Downloads/Claude/cutling-choose-icon")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let device = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? "device"
        let file = folder.appendingPathComponent("\(device.replacingOccurrences(of: " ", with: "-").lowercased())-\(name).png")
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: file)
    }

    func testChooseIconOverTheEditor() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en", "-hasSeenInteractiveTutorial", "YES",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES"]
        app.launch()
        let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 60), "No cards")
        sleep(2)
        // The card's menu, then Edit: a plain tap on iPad can land on the card's copy button.
        card.press(forDuration: 1.2)
        let edit = app.buttons["editButton"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 10), "No Edit in the card's menu")
        edit.tap()
        sleep(2)
        let row = app.buttons["chooseIconRow"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "No Choose Icon row in the editor")
        if !row.isHittable { app.swipeUp() }
        row.tap()
        let search = app.descendants(matching: .any)["iconSearch"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10), "No Search Symbols field")
        sleep(2)
        save("rest")
        // Into the symbols: the icon shrinks into the bar and the rows below are made as they come.
        app.swipeUp(velocity: .slow)
        sleep(2)
        save("scrolled")
        // Far into the symbols, past where a lazy stack lets go of the first rows: the small icon stays in the bar.
        for _ in 0..<4 { app.swipeUp(velocity: .fast) }
        sleep(2)
        save("scrolled-far")
    }
}
