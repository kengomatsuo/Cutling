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

import Contacts
import XCTest

@MainActor
final class PromoOrganicFilmsUITests: XCTestCase {
    private let env = ProcessInfo.processInfo.environment
    private let cutling = XCUIApplication(bundleIdentifier: "com.matsuokengo.Cutling")
    private let messages = XCUIApplication(bundleIdentifier: "com.apple.MobileSMS")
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
        // A tap on the globe goes back to the keyboard used last; with two keyboards in the list that is Cutling. A press that
        // lands on the globe menu's Keyboard Settings opens Settings, so the app is brought back and the tap tried again.
        for _ in 0..<3 where !cutlingKeyboardIsUp(in: app, showing: key) {
            if app.state != .runningForeground { app.activate(); sleep(2) }
            let globe = keyboardGlobe(in: app)
            guard globe.waitForExistence(timeout: 5) else { break }
            let g = globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            mark("globe at \(Int(g.screenPoint.x)),\(Int(g.screenPoint.y))")
            g.tap()
            sleep(2)
        }
        if app.state != .runningForeground { app.activate(); sleep(2) }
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

    /// Opens a page in Safari until `ready` shows: a Safari that is still launching can keep its Start Page.
    private func openPage(_ url: String, until ready: () -> XCUIElement) {
        for _ in 0..<4 {
            XCUIDevice.shared.system.open(URL(string: url)!)
            _ = safari.wait(for: .runningForeground, timeout: 30)
            sleep(4)
            clearWelcome(safari)
            if ready().waitForExistence(timeout: 8) { return }
        }
    }

    // MARK: - Seed

    private func seed(keepOpen: Bool = false) {
        let json = String(data: try! JSONSerialization.data(withJSONObject: seedList), encoding: .utf8)!
        cutling.launchArguments = ["-PROMO_SEED", json, "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasSeenInteractiveTutorial", "YES",
                                   "-hasCompletedSetup", "YES", "-AppleLanguages", "(\(language))", "-AppleLocale", locale]
        cutling.launch()
        XCTAssertTrue(cutling.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30), "No cards")
        sleep(2)
        if !keepOpen { cutling.terminate() }
    }

    // MARK: - Messages

    private func messageField() -> XCUIElement {
        let body = messages.descendants(matching: .any).matching(identifier: "messageBodyField").firstMatch
        XCTAssertTrue(body.waitForExistence(timeout: 15), "No message field")
        return body
    }

    /// The stock thread of +1 (555) 564-8583 is the only one the simulator's Messages shows (rows written into sms.db never
    /// appear), so every customer is that thread: the contact owning the number becomes the customer before Messages opens
    /// (PromoNamesFilmsUITests does the same). The customer's own words are the film's caption, not a bubble in the take.
    private static let threadNumber = "+15555648583"

    private func assignThread(to customer: String) throws {
        let store = CNContactStore()
        let keys = [CNContactGivenNameKey, CNContactFamilyNameKey, CNContactPhoneNumbersKey] as [CNKeyDescriptor]
        var all: [CNContact] = []
        try store.enumerateContacts(with: CNContactFetchRequest(keysToFetch: keys)) { contact, _ in all.append(contact) }
        let digits = { (n: CNPhoneNumber) in n.stringValue.filter(\.isNumber) }
        let want = Self.threadNumber.filter(\.isNumber)
        let isCustomer = { (c: CNContact) in self.language == "ja" ? (c.familyName == customer && c.givenName.isEmpty) : (c.givenName == customer && c.familyName.isEmpty) }
        let request = CNSaveRequest()
        var given = false
        for contact in all {
            let owns = contact.phoneNumbers.contains { digits($0.value) == want }
            let gets = isCustomer(contact) && !given
            if gets { given = true }
            guard owns != gets else { continue }
            let edit = contact.mutableCopy() as! CNMutableContact
            edit.phoneNumbers = contact.phoneNumbers.filter { digits($0.value) != want }
            if gets { edit.phoneNumbers.append(CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: Self.threadNumber))) }
            request.update(edit)
        }
        if !given {
            // A customer with no card yet gets one, one name only, as a shop saves a customer.
            let card = CNMutableContact()
            if language == "ja" { card.familyName = customer } else { card.givenName = customer }
            card.phoneNumbers = [CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: Self.threadNumber))]
            request.add(card, toContainerWithIdentifier: nil)
        }
        try store.execute(request)
    }

    /// The customer's thread, the cursor in the message field.
    private func thread(_ name: String) throws {
        try assignThread(to: name)
        messages.terminate()
        messages.launch()
        let row = messages.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS '564-8583' OR label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 15), "No thread list")
        sleep(2)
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

    /// A long message copied in Messages (the pool simulator has no Notes), then one saved prompt in ChatGPT's message box
    /// in Safari takes it for {clipboard}.
    func testPrompt() throws {
        seed()
        let note = words["note"] as? String ?? ""
        let contact = words["contact"] as? String ?? ""
        let prompt = (words["sends"] as? [[String: Any]])?.first?["key"] as? String
            ?? seedList.first { ($0["value"] as? String ?? "").contains("{clipboard}") }?["name"] as? String ?? ""
        UIPasteboard.general.string = ""
        // The text to copy: a page of notes in Safari (the pool simulator has no Notes, and Messages shows no seeded message).
        let textQuery = { self.safari.webViews.descendants(matching: .any).matching(NSPredicate(format: "elementType == %d OR elementType == %d", XCUIElement.ElementType.textView.rawValue, XCUIElement.ElementType.textField.rawValue)).firstMatch }
        openPage("http://localhost:\(env["ORGANIC_PORT"] ?? "8768")/notes-\(language).html", until: textQuery)
        let text = safari.webViews.descendants(matching: .any).matching(NSPredicate(format: "elementType == %d OR elementType == %d", XCUIElement.ElementType.textView.rawValue, XCUIElement.ElementType.textField.rawValue)).firstMatch
        XCTAssertTrue(text.waitForExistence(timeout: 15), "No notes page")
        shot("notes")
        mark("ready")
        sleep(2)
        let f = text.frame
        press("hold message", CGRect(x: f.minX + 60, y: f.minY + 120, width: 20, height: 20), in: safari, hold: 1.0)
        sleep(1)
        let menu = { (labels: [String]) in self.safari.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", labels)).firstMatch }
        let selectAll = menu(["Select All", "Pilih Semua", "すべてを選択"])
        // A long press selects a word; on iOS 27 the edit menu can wait for a tap on the selection.
        if !selectAll.waitForExistence(timeout: 3) {
            press("tap selection", CGRect(x: f.minX + 60, y: f.minY + 120, width: 20, height: 20), in: safari)
            sleep(1)
        }
        // The edit menu pages its items: Select All can sit behind its next-page arrow, the rightmost button on the menu's row.
        for _ in 0..<3 where !selectAll.waitForExistence(timeout: 2) {
            let anyItem = safari.menuItems.firstMatch
            guard anyItem.exists else { break }
            let row = anyItem.frame.midY
            let next = safari.buttons.allElementsBoundByIndex.filter { abs($0.frame.midY - row) < 12 }.max { $0.frame.midX < $1.frame.midX }
            guard let next else { break }
            press("menu next", next, in: safari)
            sleep(1)
        }
        if !selectAll.waitForExistence(timeout: 3) { shot("no-select-all"); print(safari.debugDescription) }
        XCTAssertTrue(selectAll.exists, "No Select All")
        press("select all", selectAll, in: safari)
        sleep(1)
        let copy = menu(["Copy", "Salin", "コピー"])
        XCTAssertTrue(copy.waitForExistence(timeout: 5), "No Copy")
        sleep(1)
        press("copy", copy, in: safari)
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
        guard let page = words["page"] as? [String: Any], let fields = page["fields"] as? [[String: Any]] else { return XCTFail("No page") }
        let first = fields.first?["key"] as? String ?? ""
        // The seed's own launch, kept open: the app opens on the grid the seed just wrote.
        seed(keepOpen: true)
        let named = cutling.descendants(matching: .any).matching(identifier: "cutlingCard").matching(NSPredicate(format: "label CONTAINS %@", first)).firstMatch
        let card = named.waitForExistence(timeout: 10) ? named : cutling.staticTexts.matching(NSPredicate(format: "label == %@", first)).firstMatch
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
        openPage("http://localhost:\(env["ORGANIC_PORT"] ?? "8768")/arrival-\(language).html", until: { self.safari.webViews.textFields.firstMatch })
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
        try thread(contact)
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
            try thread(name)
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
