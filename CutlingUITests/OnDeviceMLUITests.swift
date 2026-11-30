//
//  OnDeviceMLUITests.swift
//  CutlingUITests
//
//  Walks the on-device intelligence (ASG121): word suggestions and learning in the keyboard, the editor's Suggested Blanks
//  and Suggest for Words, and a blank labelled in German or Spanish offered dates. Shots: $FORMAT_TEST_SHOTS/ml_<name>.png.
//
import XCTest

@MainActor
final class OnDeviceMLUITests: XCTestCase {
    private let env = ProcessInfo.processInfo.environment
    nonisolated override func setUpWithError() throws { MainActor.assumeIsolated { continueAfterFailure = false } }

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let a = XCTAttachment(data: data, uniformTypeIdentifier: "public.png"); a.name = name; a.lifetime = .keepAlways; add(a)
        if let dir = env["FORMAT_TEST_SHOTS"] { try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("ml_\(name).png")) }
    }

    private func seedJSON() -> String {
        let m = "\u{2060}"
        let list: [[String: String]] = [
            ["name": "Order shipped", "value": "Your order left our warehouse today and is on its way to you. Thanks for your patience!", "icon": "shippingbox.fill", "color": "blue"],
            ["name": "Thanks", "value": "Thank you so much, that really helps.", "icon": "heart"],
            ["name": "Address", "value": "12 Main Street, Springfield", "icon": "house"],
            ["name": "Opening hours", "value": "Open Monday to Friday, 9 to 5.", "icon": "clock"],
            ["name": "Wi-Fi", "value": "Network cafe-guest, password sunshine42", "icon": "wifi"],
            ["name": "Refund", "value": "Your refund was issued and arrives in five days.", "icon": "creditcard"],
            ["name": "Lieferung", "value": "Ihre Bestellung kommt am {\(m)Lieferdatum} an.", "icon": "shippingbox"],
            ["name": "Entrega", "value": "Su pedido llega el {\(m)Fecha del pedido}.", "icon": "box.truck"],
        ]
        return String(data: try! JSONSerialization.data(withJSONObject: list), encoding: .utf8)!
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-PROMO_SEED", seedJSON(), "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch(); app.terminate()
        addCutlingKeyboardInSettings()
        app.launch()
        return app
    }

    private func keys(_ app: XCUIApplication) -> [String] { cutlingKeys(in: app)?.map(\.label) ?? [] }

    private func tapKey(_ name: String, in app: XCUIApplication) {
        var frame: CGRect?
        for _ in 0..<10 { frame = cutlingKeys(in: app)?.first { $0.label == name || $0.label.hasPrefix(name) }?.frame; if frame != nil { break }; usleep(500_000) }
        XCTAssertNotNil(frame, "No \(name) key: \(keys(app))")
        sleep(1)
        // The top of the key: a card in the last visible row is cut off by the keys under it, so its middle is not on screen.
        screenPoint(frame!.midX, frame!.minY + 15, in: app).tap()
    }

    /// Back to the system keyboard through the globe (one tap goes to the keyboard used last).
    private func toSystemKeyboard(_ app: XCUIApplication) {
        for _ in 0..<6 where !app.keys["a"].exists {
            let g = keyboardGlobe(in: app)
            if g.waitForExistence(timeout: 5) { g.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
            sleep(2)
        }
    }

    func testKeyboardWords() throws {
        let app = launch()
        let field = openKeyboardTestField(in: app)
        field.typeText("Has the parcel left the warehouse ")
        shot("kb0_typed_system")
        continueAfterFailure = true
        switchToCutlingKeyboard(in: app)
        continueAfterFailure = false
        sleep(3)
        let k = keys(app); print("KEYS warehouse: \(k)")
        shot("kb1_warehouse_suggestions")
        XCTAssertEqual(k.first?.hasPrefix("Order shipped"), true, "Order shipped not first after 'warehouse ': \(k)")
        // Teach: words no cutling holds, then pick Thanks.
        toSystemKeyboard(app)
        let n = (field.value as? String)?.count ?? 40
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: n))
        field.typeText("sorry your parcel is late ")
        shot("kb2_typed_late_system")
        switchToCutlingKeyboard(in: app)
        sleep(3)
        print("KEYS before teach: \(keys(app))")
        shot("kb3_before_pick")
        tapKey("Thanks", in: app)
        sleep(2)
        shot("kb4_after_pick")
        toSystemKeyboard(app)
        let m = (field.value as? String)?.count ?? 80
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: m))
        field.typeText("late ")
        switchToCutlingKeyboard(in: app)
        sleep(3)
        let k2 = keys(app); print("KEYS late: \(k2)")
        shot("kb5_late_learned")
        XCTAssertEqual(k2.first?.hasPrefix("Thanks"), true, "Thanks not first after 'late ': \(k2)")
    }

    /// A Date blank's keys read as dates ("Nov 30, 2026" for Today): the day's name is not in the key's label, so the year is.
    private func hasDateKeys(_ app: XCUIApplication) -> Bool {
        let year = String(Calendar.current.component(.year, from: .now))
        return keys(app).filter { $0.contains(year) }.count >= 3
    }

    func testFillInKinds() throws {
        let app = launch()
        _ = openKeyboardTestField(in: app)
        continueAfterFailure = true
        switchToCutlingKeyboard(in: app, showing: "Lieferung")
        continueAfterFailure = false
        tapKey("Lieferung", in: app); sleep(2)
        print("KEYS de: \(keys(app))"); shot("fill_de")
        XCTAssertTrue(hasDateKeys(app), "No dates for Lieferdatum: \(keys(app))")
        // leave the step, then the Spanish one
        for label in ["Cancel", "Close", "Back", "Abbrechen"] { if let f = cutlingKeys(in: app)?.first(where: { $0.label == label })?.frame { screenPoint(f.midX, f.midY, in: app).tap(); break } }
        sleep(2)
        tapKey("Entrega", in: app); sleep(2)
        print("KEYS es: \(keys(app))"); shot("fill_es")
        XCTAssertTrue(hasDateKeys(app), "No dates for Fecha del pedido: \(keys(app))")
    }

    func testEditor() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-PROMO_SEED", seedJSON(), "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30))
        app.buttons["addCutlingButton"].firstMatch.tap()
        let text = app.descendants(matching: .any)["newTextCutling"].firstMatch
        if text.waitForExistence(timeout: 5) { text.tap() } else { app.buttons["Text Cutling"].firstMatch.tap() }
        let row = app.descendants(matching: .any)["textPageRow"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10)); sleep(1)
        let tip = app.buttons["Close"].firstMatch
        if tip.waitForExistence(timeout: 2) { tip.tap() }
        shot("ed0_form_empty")
        row.tap()
        let tv = app.textViews.firstMatch
        XCTAssertTrue(tv.waitForExistence(timeout: 10))
        let c = app.buttons["Continue"].firstMatch
        if c.waitForExistence(timeout: 3) { c.tap() }
        tv.typeText("Hi Sari, thanks for your message. I've checked order A-20481: it left our warehouse on Nov 29 and should reach you within three days.")
        shot("ed1_page_typed")
        // The suggested blanks sit in the form's Text section, under the text, not on the full-page editor.
        app.buttons["Done"].firstMatch.tap()
        let chip = app.buttons.matching(NSPredicate(format: "label CONTAINS ': A-20481'")).firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 10), "No Suggested Blanks chip for A-20481")
        shot("ed2_form_chips")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS ': Nov 29'")).firstMatch.exists, "No chip for the date")
        chip.tap(); sleep(2)
        shot("ed3_chip_tapped")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS ': A-20481'")).firstMatch.exists, "The chip stayed after its blank was made")
        app.swipeUp(); sleep(1)
        shot("ed4_form_words")
        let add = app.textFields["Add a word"].firstMatch
        if add.exists { add.tap(); add.typeText("parcel\n"); sleep(1); shot("ed5_word_added") }
    }
}
