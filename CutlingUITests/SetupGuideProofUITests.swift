//
//  SetupGuideProofUITests.swift
//  CutlingUITests
//
//  Shots that prove the setup guide (REL-65, 67, 68): the guide's picture of Settings at Settings' own size
//  (`-SETTINGS_DEMO_GALLERY`), Settings' real pages for Cutling in the same states, and every page of the guide, each in
//  light and dark. Nothing here reads an English label of Settings, so the same walk runs in any language: the job passes
//  iOS's word for Keyboards and Cutling's name in that language (SETTINGS_KEYBOARDS, SETTINGS_APP_NAME).
//  Run on a fresh install with the Cutling keyboard out of iOS's list (scripts/without-cutling-keyboard.sh).
//
//  Shots go to $FORMAT_TEST_SHOTS as <name>-<light|dark>.png; Settings' element trees as <name>.txt.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

final class SetupGuideProofUITests: XCTestCase {

    private let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
    private var keyboardsWord: String { ProcessInfo.processInfo.environment["SETTINGS_KEYBOARDS"] ?? "Keyboards" }
    private var appName: String { ProcessInfo.processInfo.environment["SETTINGS_APP_NAME"] ?? "Cutling" }

    override func setUpWithError() throws {
        continueAfterFailure = true
        MainActor.assumeIsolated { dismissesSystemPrompts() } // XCTest runs setUp on the main thread
    }

    override func tearDownWithError() throws {
        MainActor.assumeIsolated { XCUIDevice.shared.appearance = .light }
    }

    // MARK: Shots

    @MainActor private func write(_ data: Data?, _ file: String) {
        guard let data, let dir = ProcessInfo.processInfo.environment["FORMAT_TEST_SHOTS"] else { return }
        try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent(file))
    }

    /// A system alert over the app (iOS 17's simulator asks to sign in with an Apple ID as CloudKit starts) is answered with
    /// its first button, Cancel, before a shot: an alert never asks in the words of one language, so none is read.
    /// Returns whether one was answered.
    @MainActor @discardableResult private func clearSystemAlerts(waiting seconds: TimeInterval = 0) -> Bool {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        var any = false
        for _ in 0..<3 {
            // iOS shows it over the app, in SpringBoard's tree or in the app's own.
            let alerts = springboard.alerts.firstMatch.exists ? springboard.alerts : XCUIApplication().alerts
            let alert = alerts.firstMatch
            guard seconds > 0 ? alert.waitForExistence(timeout: seconds) : alert.exists else { break }
            let first = alert.buttons.element(boundBy: 0)
            guard first.exists else { break }
            first.tap()
            any = true
            sleep(1)
        }
        return any
    }

    /// The screen in light, then in dark.
    @MainActor private func shots(_ name: String) {
        for (look, appearance) in [("light", XCUIDevice.Appearance.light), ("dark", .dark)] {
            XCUIDevice.shared.appearance = appearance
            usleep(1_200_000)
            clearSystemAlerts()
            write(XCUIScreen.main.screenshot().pngRepresentation, "\(name)-\(look).png")
        }
        XCUIDevice.shared.appearance = .light
        usleep(800_000)
    }

    @MainActor private func shot(_ name: String) {
        write(XCUIScreen.main.screenshot().pngRepresentation, "\(name).png")
    }

    @MainActor private func tree(_ name: String) {
        write(settings.debugDescription.data(using: .utf8), "\(name).txt")
    }

    // MARK: 1. The picture at Settings' size

    /// Every still moment of the picture, laid where Settings lays its own page.
    @MainActor
    func test1_Gallery() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SETTINGS_DEMO_GALLERY", "-UITEST", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        clearSystemAlerts(waiting: 8)
        XCTAssertTrue(app.descendants(matching: .any)["settingsDemoGalleryMoment"].waitForExistence(timeout: 180), "The gallery did not open")
        let moments = ["app", "keyboards-off", "keyboards-on", "full-access-on", "app-pressed", "mark-on-switch"]
        for (look, appearance) in [("light", XCUIDevice.Appearance.light), ("dark", .dark)] {
            XCUIDevice.shared.appearance = appearance
            sleep(2)
            for moment in moments {
                clearSystemAlerts()
                write(XCUIScreen.main.screenshot().pngRepresentation, "gallery-\(moment)-\(look).png")
                // A tap shows the next moment; the sixth tap is back at the first.
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).tap()
                usleep(1_500_000)
            }
        }
    }

    /// The same moments built from the system's other parts (`-SETTINGS_DEMO_BUILD`), to find which one Settings is made of.
    @MainActor
    func test1b_GalleryBuilds() throws {
        for build in ["configured", "list"] {
            let app = XCUIApplication()
            app.launchArguments += ["-SETTINGS_DEMO_GALLERY", "-UITEST", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES",
                                    "-SETTINGS_DEMO_BUILD", build]
            app.launch()
            clearSystemAlerts(waiting: 8)
            XCTAssertTrue(app.descendants(matching: .any)["settingsDemoGalleryMoment"].waitForExistence(timeout: 180), "The gallery did not open")
            for (look, appearance) in [("light", XCUIDevice.Appearance.light), ("dark", .dark)] {
                XCUIDevice.shared.appearance = appearance
                sleep(2)
                for moment in ["app", "keyboards-off", "keyboards-on", "full-access-on", "app-pressed", "mark-on-switch"] {
                    clearSystemAlerts()
                    if !moment.contains("pressed"), !moment.contains("mark") {
                        write(XCUIScreen.main.screenshot().pngRepresentation, "gallery-\(build)-\(moment)-\(look).png")
                    }
                    app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).tap()
                    usleep(1_200_000)
                }
            }
            XCUIDevice.shared.appearance = .light
            app.terminate()
        }
    }

    // MARK: 2. Set Up Later

    /// Welcome, Add the Keyboard, then the closing pages as they read with the keyboard left for later.
    @MainActor
    func test2_SetUpLater() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SETTINGS_DEMO_STILL"]
        app.launch()
        waitForGuide(app)
        if !app.buttons["openSettingsButton"].exists {
            shots("W1-welcome")
            tapContinue(app)
        }
        XCTAssertTrue(app.buttons["openSettingsButton"].waitForExistence(timeout: 90), "Add the Keyboard did not open")
        sleep(1)
        shots("A1-add-the-keyboard")
        app.buttons["setupLater"].firstMatch.tap()
        sleep(2)
        shots("C1-what-you-can-do-later")
        tapContinue(app)
        shots("Y1-sync-across-devices")
        tapContinue(app)
        shots("D2-ready-to-save")
        app.terminate()
    }

    // MARK: 3. Add the Keyboard, About Full Access, and Settings itself

    @MainActor
    func test3_AddAndSettings() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-SETTINGS_DEMO_STILL"]
        settings.terminate()
        app.launch()
        waitForGuide(app)
        let openSettings = app.buttons["openSettingsButton"].firstMatch
        if !openSettings.exists { tapContinue(app) }
        XCTAssertTrue(openSettings.waitForExistence(timeout: 90), "Add the Keyboard did not open")
        sleep(1)
        shots("A1-add-the-keyboard")
        app.buttons["aboutFullAccess"].firstMatch.tap()
        sleep(2)
        shots("F1-about-full-access")
        let done = app.buttons["sheetPrimaryButton"].firstMatch
        XCTAssertTrue(done.exists, "About Full Access has no Done")
        if done.exists { done.tap() }
        sleep(2)

        // Where Open Settings lands: at once, and once Settings has settled.
        openSettings.tap()
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 90), "Settings did not come forward")
        sleep(1)
        shot("settings-landing-at-once")
        let keyboards = keyboardsRow()
        let landedOnCutling = keyboards.waitForExistence(timeout: 60)
        sleep(1)
        shot("settings-landing-settled")
        tree("settings-landing")
        write("Open Settings landed on Cutling's page: \(landedOnCutling)\n".data(using: .utf8), "settings-landing-result.txt")

        // Back with the keyboard still off: the line for the lost.
        app.activate()
        sleep(3)
        shots("A2-add-the-keyboard-lost")
        openSettings.tap()
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 90))
        if !keyboards.waitForExistence(timeout: 60) { walkToCutlingPage() }
        XCTAssertTrue(keyboards.waitForExistence(timeout: 30), "Cutling's page in Settings has no \(keyboardsWord) row")
        sleep(1)
        shots("settings-app")
        tree("settings-app")

        keyboards.tap()
        sleep(2)
        let keyboardSwitch = settings.switches.element(boundBy: 0)
        XCTAssertTrue(keyboardSwitch.waitForExistence(timeout: 60), "The Keyboards page has no switch")
        tree("settings-keyboards")
        if keyboardSwitch.value as? String == "1" {
            // Left on by an earlier run: off first, so the page is shot as a new person meets it.
            settingsSwitch(keyboardSwitch).tap()
            sleep(2)
        }
        shots("settings-keyboards-off")
        settingsSwitch(keyboardSwitch).tap()
        sleep(2)
        let fullAccess = settings.switches.element(boundBy: 1)
        XCTAssertTrue(fullAccess.waitForExistence(timeout: 60), "Allow Full Access did not appear")
        if fullAccess.value as? String == "1" {
            settingsSwitch(fullAccess).tap()
            sleep(2)
        }
        shots("settings-keyboards-on")
        settingsSwitch(fullAccess).tap()
        sleep(2)
        shots("settings-full-access-alert")
        // Apple's alert: Don't Allow, then Allow.
        for container in [settings.alerts.firstMatch, settings.sheets.firstMatch] where container.exists {
            let buttons = container.buttons
            buttons.element(boundBy: buttons.count - 1).tap()
            break
        }
        sleep(2)
        shots("settings-full-access-on")

        // Back in Cutling the guide has moved on to Switch to Cutling.
        app.activate()
        sleep(4)
        shot("T0-back-in-cutling")
    }

    // MARK: 4. Switch to Cutling and the closing pages

    @MainActor
    func test4_SwitchAndRest() throws {
        let app = XCUIApplication()
        app.launch()
        waitForGuide(app)
        if !keyboardTestField(in: app).exists, app.buttons["continueButton"].exists { tapContinue(app) }
        let field = keyboardTestField(in: app)
        XCTAssertTrue(field.waitForExistence(timeout: 90), "Switch to Cutling has no field")
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 20)
        sleep(2)
        shots("T1-switch-to-cutling")
        switchToCutlingKeyboard(in: app, showing: "Try Me")
        sleep(2)
        shots("T2-cutling-keyboard-up")
        if let key = cutlingKeyFrame("Try Me", in: app) {
            screenPoint(key.midX, key.midY, in: app).tap()
            sleep(2)
        }
        shots("T3-typed")
        tapContinue(app)
        shots("C1-what-you-can-do")
        tapContinue(app)
        shots("Y1-sync-across-devices")
        tapContinue(app)
        shots("D1-youre-all-set")
    }

    // MARK: Steps

    /// A page of the guide is up: on a busy Mac the first one can take a minute.
    @MainActor private func waitForGuide(_ app: XCUIApplication) {
        let page = app.buttons.matching(NSPredicate(format: "identifier IN {'continueButton', 'openSettingsButton', 'skipButton'}")).firstMatch
        XCTAssertTrue(page.waitForExistence(timeout: 180), "The setup guide did not open")
        clearSystemAlerts(waiting: 4)
        sleep(1)
    }

    /// Continue, once no system alert is up to take the tap.
    @MainActor private func tapContinue(_ app: XCUIApplication) {
        let cont = app.buttons["continueButton"].firstMatch
        XCTAssertTrue(cont.waitForExistence(timeout: 90), "Continue not found")
        clearSystemAlerts(waiting: 2)
        cont.tap()
        sleep(2)
    }

    /// The Keyboards row of Cutling's page, by iOS's word for it in the language Settings is in.
    @MainActor private func keyboardsRow() -> XCUIElement {
        settings.cells.containing(NSPredicate(format: "label == %@", keyboardsWord)).firstMatch
    }

    /// From Settings' first page to Cutling's, for a system whose Open Settings does not land there: the list of apps is
    /// the last row of the first page on iOS 18 and later, and iOS 17 lists the apps on the first page itself.
    @MainActor private func walkToCutlingPage() {
        let cutling = settings.cells.containing(NSPredicate(format: "label == %@", appName)).firstMatch
        for _ in 0..<8 where !cutling.exists { settings.swipeUp(velocity: .fast) }
        if !cutling.exists {
            let cells = settings.cells
            cells.element(boundBy: cells.count - 1).tap()
            sleep(2)
            for _ in 0..<12 where !cutling.exists { settings.swipeUp(velocity: .fast) }
        }
        tree("settings-walk")
        if cutling.exists { cutling.tap() }
        sleep(2)
    }
}
