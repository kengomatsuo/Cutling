//
//  PromoOrganicFilmsUITests.swift
//  CutlingUITests
//
//  The takes of the organic films (undirect docs/plans/app-store-growth, board ASG280): real recordings of the Cutling keyboard
//  in Apple's Notes, Messages and Safari. Every word comes from one file, ORGANIC_WORDS (undirect-promo
//  monholt-films-2/src/organic-words.json), read for ORGANIC_FILM in ORGANIC_LANG, and the grid is seeded through
//  `-PROMO_SEED`, so a new film is words and a test method, no new seed code. scripts/organic-film-takes.sh records each test
//  and seeds the customers' incoming messages into Messages; `MARK <wall clock> <what>` lines place the cut.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

@MainActor
final class PromoOrganicFilmsUITests: XCTestCase {
    private let env = ProcessInfo.processInfo.environment
    private let cutling = XCUIApplication(bundleIdentifier: "com.matsuokengo.Cutling")
    private let messages = XCUIApplication(bundleIdentifier: "com.apple.MobileSMS")
    private let notes = XCUIApplication(bundleIdentifier: "com.apple.mobilenotes")
    private let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")

    private var language: String { env["ORGANIC_LANG"] ?? "en" }
    private var locale: String { ["id": "id_ID", "ja": "ja_JP"][language] ?? "en_US" }
    private var dir: String { env["ORGANIC_DIR"] ?? NSTemporaryDirectory() }

    /// This film's words in this language.
    private lazy var words: [String: Any] = {
        guard let path = env["ORGANIC_WORDS"], let film = env["ORGANIC_FILM"],
              let data = FileManager.default.contents(atPath: path),
              let all = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let byLang = all[film] as? [String: Any], let mine = byLang[language] as? [String: Any] else {
            XCTFail("No words for \(env["ORGANIC_FILM"] ?? "?") \(language) in \(env["ORGANIC_WORDS"] ?? "?")")
            return [:]
        }
        return mine
    }()
    private var seedList: [[String: Any]] { words["seed"] as? [[String: Any]] ?? [] }

    override func setUpWithError() throws { continueAfterFailure = false }

    // MARK: - Log and touches

    private func mark(_ what: String) { print("MARK \(Date().timeIntervalSince1970) \(what)") }

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(language)_\(name).png"))
    }

    private func press(_ label: String, _ rect: CGRect, in app: XCUIApplication, hold: TimeInterval = 0.12) {
        mark("\(label) at \(Int(rect.midX)),\(Int(rect.midY))")
        screenPoint(rect.midX, rect.midY, in: app).press(forDuration: hold)
    }

    private func press(_ label: String, _ element: XCUIElement, in app: XCUIApplication, hold: TimeInterval = 0.12) {
        press(label, element.frame, in: app, hold: hold)
    }

    private func keyFrame(_ name: String, in app: XCUIApplication) -> CGRect {
        var found: CGRect?
        for _ in 0..<12 {
            found = cutlingKeyFrame(name, in: app)
            if found != nil { break }
            usleep(500_000)
        }
        XCTAssertNotNil(found, "No \(name) on the Cutling keyboard (buttons: \(cutlingKeys(in: app)?.map(\.label) ?? []))")
        return found ?? .zero
    }

    /// The Cutling keyboard up in the focused field, showing `key`.
    private func cutlingUp(_ app: XCUIApplication, showing key: String) {
        if !cutlingKeyboardIsUp(in: app, showing: key) {
            let globe = keyboardGlobe(in: app)
            if globe.waitForExistence(timeout: 5) {
                let g = globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                mark("globe at \(Int(g.screenPoint.x)),\(Int(g.screenPoint.y))")
                g.tap()
                sleep(2)
            }
        }
        if !cutlingKeyboardIsUp(in: app, showing: key) {
            continueAfterFailure = true
            switchToCutlingKeyboard(in: app, showing: key)
            continueAfterFailure = false
        }
        XCTAssertTrue(cutlingKeyboardIsUp(in: app, showing: key), "Cutling keyboard did not come up")
    }

    /// A key tapped, then whatever its fill-in asks: the choice named, else the check mark when the grid has gone.
    private func useKey(_ key: String, choice: String?, label: String, in app: XCUIApplication) {
        press(label, keyFrame(key, in: app), in: app)
        sleep(2)
        if let choice {
            press("\(label) choice", keyFrame(choice, in: app), in: app)
            sleep(1)
        }
        if cutlingKeyFrame(key, in: app) == nil, let keys = cutlingKeys(in: app), !keys.isEmpty {
            let lowest = keys.map { Int($0.frame.midY) }.max() ?? 0
            if let done = keys.filter({ abs(Int($0.frame.midY) - lowest) < 8 }).max(by: { $0.frame.midX < $1.frame.midX }) {
                press("\(label) check", done.frame, in: app)
                sleep(1)
            }
        }
    }

    /// Dismisses a first-run sheet or alert in one query each.
    private func clearWelcome(_ app: XCUIApplication) {
        let labels = ["Continue", "Not Now", "OK", "Done", "Stay logged out", "Close", "Lanjutkan", "Lain Kali", "Tutup", "Tetap keluar",
                      "続ける", "今はしない", "閉じる", "ログアウトしたままにする", "Don’t Allow", "Jangan Izinkan", "許可しない"]
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<4 {
            let inApp = app.buttons.matching(NSPredicate(format: "label IN %@", labels)).firstMatch
            let alert = springboard.alerts.buttons.matching(NSPredicate(format: "label IN %@", labels)).firstMatch
            if inApp.exists && inApp.isHittable { inApp.tap(); sleep(1) } else if alert.exists { alert.tap(); sleep(1) } else { return }
        }
    }

    // MARK: - Seed

    private func seed() {
        let json = String(data: try! JSONSerialization.data(withJSONObject: seedList), encoding: .utf8)!
        cutling.launchArguments = ["-PROMO_SEED", json, "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasSeenInteractiveTutorial", "YES",
                                   "-hasCompletedSetup", "YES", "-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        cutling.launch()
        XCTAssertTrue(cutling.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
        sleep(2)
        cutling.terminate()
    }

    // MARK: - Messages

    private func messageField() -> XCUIElement {
        let body = messages.descendants(matching: .any).matching(identifier: "messageBodyField").firstMatch
        XCTAssertTrue(body.waitForExistence(timeout: 15), "No message field")
        return body
    }

    /// The thread of `name` (its number saved under that name by the job script), the cursor in the field.
    private func thread(_ name: String) {
        messages.terminate()
        messages.launch()
        sleep(2)
        let row = messages.cells.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 15), "No thread for \(name)")
        if !row.isHittable {
            messages.coordinate(withNormalizedOffset: CGVector(dx: 397.0 / 440, dy: 104.0 / 956)).tap()
            sleep(2)
        }
        mark("thread \(name)")
        row.tap()
        let body = messageField()
        for _ in 0..<3 where (body.value(forKey: "hasKeyboardFocus") as? Bool) != true {
            body.tap()
            _ = messages.keyboards.firstMatch.waitForExistence(timeout: 4)
        }
        sleep(1)
    }

    private func send(_ tag: String) {
        let button = messages.buttons["sendButton"]
        let at = button.waitForExistence(timeout: 5) ? button.frame : CGRect(x: 376, y: 897, width: 20, height: 20)
        press("send press \(tag)", at, in: messages)
        sleep(2)
        shot("sent-\(tag)")
        mark("sent \(tag)")
    }

    private func clearDraft() {
        let body = messageField()
        if let text = body.value as? String, !text.isEmpty { body.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 300)) }
    }

    // MARK: - Takes

    /// A note copied whole in Notes, then one saved prompt in ChatGPT's message box in Safari takes it for {clipboard}.
    func testPrompt() throws {
        seed()
        let note = words["note"] as? String ?? ""
        let prompt = (words["sends"] as? [[String: Any]])?.first?["key"] as? String
            ?? seedList.first { ($0["value"] as? String ?? "").contains("{clipboard}") }?["name"] as? String ?? ""
        // The note is written before the camera's part: a new note, its text pasted in.
        notes.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        notes.launch()
        sleep(3)
        clearWelcome(notes)
        let compose = notes.buttons.matching(NSPredicate(format: "identifier == 'com.apple.notes.toolbar.compose' OR label IN %@",
                                                         ["New note", "Catatan baru", "新規メモ", "Compose"])).firstMatch
        XCTAssertTrue(compose.waitForExistence(timeout: 15), "No New note button")
        compose.tap()
        sleep(2)
        UIPasteboard.general.string = note
        let body = notes.textViews.firstMatch
        XCTAssertTrue(body.waitForExistence(timeout: 10), "No note body")
        body.press(forDuration: 1.0)
        let paste = notes.menuItems.matching(NSPredicate(format: "label IN %@", ["Paste", "Tempel", "ペースト"])).firstMatch
        XCTAssertTrue(paste.waitForExistence(timeout: 5), "No Paste")
        paste.tap()
        sleep(2)
        notes.keyboards.firstMatch.exists ? notes.buttons.matching(NSPredicate(format: "label IN %@", ["Done", "Selesai", "完了"])).firstMatch.tap() : ()
        sleep(1)
        UIPasteboard.general.string = ""
        shot("note")
        mark("ready")
        sleep(2)
        // Select All and Copy from the edit menu, as a person copies a whole note.
        let text = notes.textViews.firstMatch
        press("hold note", text.frame.insetBy(dx: 40, dy: text.frame.height * 0.3), in: notes, hold: 1.0)
        let selectAll = notes.menuItems.matching(NSPredicate(format: "label IN %@", ["Select All", "Pilih Semua", "すべてを選択"])).firstMatch
        XCTAssertTrue(selectAll.waitForExistence(timeout: 5), "No Select All")
        sleep(1)
        press("select all", selectAll, in: notes)
        sleep(1)
        let copy = notes.menuItems.matching(NSPredicate(format: "label IN %@", ["Copy", "Salin", "コピー"])).firstMatch
        XCTAssertTrue(copy.waitForExistence(timeout: 5), "No Copy")
        sleep(1)
        press("copy", copy, in: notes)
        sleep(2)
        shot("copied")
        // ChatGPT in Safari: its message box, the Cutling keyboard, the prompt.
        mark("open chatgpt")
        XCUIDevice.shared.system.open(URL(string: "https://chatgpt.com/")!)
        _ = safari.wait(for: .runningForeground, timeout: 30)
        sleep(6)
        clearWelcome(safari)
        let box = safari.webViews.textViews.firstMatch.exists ? safari.webViews.textViews.firstMatch
            : safari.webViews.descendants(matching: .any).matching(NSPredicate(format: "elementType == %d OR elementType == %d",
                XCUIElement.ElementType.textView.rawValue, XCUIElement.ElementType.textField.rawValue)).firstMatch
        XCTAssertTrue(box.waitForExistence(timeout: 20), "No ChatGPT message box")
        shot("chatgpt")
        press("box", box, in: safari)
        sleep(2)
        clearWelcome(safari)
        cutlingUp(safari, showing: prompt)
        mark("cutling up")
        sleep(1)
        useKey(prompt, choice: nil, label: "prompt", in: safari)
        sleep(3)
        shot("typed")
        mark("typed")
        sleep(2)
        mark("end")
    }

    /// The passport cutling's Auto-Delete in the app, then an arrival card in Safari filled one tap per field.
    func testArrival() throws {
        seed()
        guard let page = words["page"] as? [String: Any], let fields = page["fields"] as? [[String: Any]] else { return XCTFail("No page") }
        let first = fields.first?["key"] as? String ?? ""
        cutling.launchArguments = ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasSeenInteractiveTutorial", "YES", "-hasCompletedSetup", "YES",
                                   "-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        cutling.launch()
        let card = cutling.descendants(matching: .any).matching(identifier: "cutlingCard").matching(NSPredicate(format: "label CONTAINS %@", first)).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 30), "No \(first) card")
        sleep(2)
        mark("ready")
        sleep(2)
        press("card", card, in: cutling)
        sleep(2)
        // Auto-Delete's date picker shows only while the switch is on: scrolled to, in any language.
        let autoDelete = cutling.datePickers.firstMatch
        for _ in 0..<4 where !(autoDelete.exists && autoDelete.isHittable && autoDelete.frame.maxY < 820) {
            cutling.swipeUp(velocity: .slow)
            sleep(1)
        }
        shot("autodelete")
        mark("autodelete")
        sleep(4)
        // The page in Safari, each field tapped and filled by its key.
        mark("open page")
        XCUIDevice.shared.system.open(URL(string: "http://localhost:\(env["ORGANIC_PORT"] ?? "8768")/arrival-\(language).html")!)
        _ = safari.wait(for: .runningForeground, timeout: 30)
        sleep(4)
        clearWelcome(safari)
        let inputs = safari.webViews.textFields
        XCTAssertTrue(inputs.firstMatch.waitForExistence(timeout: 15), "No form")
        shot("form")
        for (index, field) in fields.enumerated() {
            let key = field["key"] as? String ?? ""
            let input = safari.webViews.textFields.element(boundBy: index)
            press("field \(index)", input, in: safari)
            sleep(2)
            if index == 0 { cutlingUp(safari, showing: key); mark("cutling up") }
            useKey(key, choice: nil, label: "key \(index)", in: safari)
            sleep(2)
        }
        shot("filled")
        mark("filled")
        sleep(3)
        mark("end")
    }

    /// One customer, the five texts of a delivery, each tapped and sent.
    func testDriver() throws {
        seed()
        let contact = words["contact"] as? String ?? ""
        let sends = words["sends"] as? [[String: Any]] ?? []
        thread(contact)
        cutlingUp(messages, showing: sends.first?["key"] as? String ?? "")
        mark("ready")
        sleep(2)
        for (index, item) in sends.enumerated() {
            let key = item["key"] as? String ?? ""
            mark("beat \(index)")
            useKey(key, choice: item["choice"] as? String, label: "text \(index)", in: messages)
            sleep(1)
            send("\(index)")
            sleep(1)
        }
        sleep(2)
        mark("end")
    }

    /// One customer after another, each question answered by one key and sent.
    func testShop() throws {
        seed()
        let customers = words["customers"] as? [[String: Any]] ?? []
        for (index, customer) in customers.enumerated() {
            let name = customer["name"] as? String ?? ""
            let reply = customer["reply"] as? String ?? ""
            thread(name)
            cutlingUp(messages, showing: reply)
            mark(index == 0 ? "ready" : "ready \(index)")
            sleep(2)
            useKey(reply, choice: customer["choice"] as? String, label: "reply \(index)", in: messages)
            sleep(2)
            shot("filled-\(index)")
            send("\(index)")
            sleep(2)
            mark("end \(index)")
        }
        mark("end")
    }
}
