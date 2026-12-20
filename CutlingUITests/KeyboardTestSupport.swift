//
//  KeyboardTestSupport.swift
//  CutlingUITests
//
//  Steps every keyboard UI test shares: add the Cutling keyboard in
//  Settings, open the setup guide's test field, and bring the Cutling
//  keyboard up in it.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

/// What this test process already set up in Settings. Adding the keyboard walks Settings (about 55 s), and every keyboard
/// test asked for it again; once it is added with Full Access it stays so for the rest of the run, until a test turns Full
/// Access off through `setFullAccess`.
@MainActor
enum KeyboardSetup {
    static var addedWithFullAccess = false
    /// Whether this run already added the keyboard in Settings after the globe failed to reach it.
    static var walkedSettings = false
}

extension XCTestCase {

    /// Adds the Cutling keyboard with Full Access through Settings when it isn't there yet.
    @MainActor
    func addCutlingKeyboardInSettings(walkSettings: Bool = false) {
        // scripts/ui-test.sh adds the keyboard and grants Full Access and paste in the simulator's own records before the
        // run (TEST_RUNNER_CUTLING_KEYBOARD_READY), so no test needs to walk Settings for it, unless iOS did not take them up.
        if walkSettings { KeyboardSetup.addedWithFullAccess = false }
        else if ProcessInfo.processInfo.environment["CUTLING_KEYBOARD_READY"] == "1" { KeyboardSetup.addedWithFullAccess = true }
        if KeyboardSetup.addedWithFullAccess { return }
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.terminate()
        settings.launch()
        // Settings reopens on the page it was left on: back out to the list.
        let general = settings.cells.staticTexts["General"].firstMatch
        for _ in 0..<6 where !general.waitForExistence(timeout: 3) {
            let back = settings.navigationBars.buttons.firstMatch
            guard back.exists else { break }
            back.tap()
        }
        for label in ["General", "Keyboard", "Keyboards"] {
            let cell = settings.cells.staticTexts[label].firstMatch
            // A small screen (the iPhone SE) keeps the row below the fold.
            for _ in 0..<3 where !cell.waitForExistence(timeout: 3) { settings.swipeUp() }
            XCTAssertTrue(cell.waitForExistence(timeout: 10), "Settings: '\(label)' not found")
            cell.tap()
            sleep(1)
        }
        let cutling = settings.cells.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Cutling'")).firstMatch
        if !cutling.exists {
            let addNew = settings.cells["AddNewKeyboard"].firstMatch
            if !addNew.exists { settings.swipeUp() }
            addNew.tap()
            let option = settings.cells.staticTexts["Cutling"].firstMatch
            if !option.waitForExistence(timeout: 3) { settings.swipeUp() }
            option.tap()
            sleep(1)
        }
        XCTAssertTrue(cutling.waitForExistence(timeout: 5), "Cutling keyboard not added")
        cutling.tap()
        let fullAccess = settings.switches.matching(NSPredicate(format: "label CONTAINS[c] 'Allow Full Access'")).firstMatch
        if fullAccess.waitForExistence(timeout: 3), fullAccess.value as? String == "0" {
            settingsSwitch(fullAccess).tap()
            let allow = settings.alerts.buttons["Allow"].firstMatch
            if allow.waitForExistence(timeout: 3) { allow.tap() }
        }
        settings.terminate()
        KeyboardSetup.addedWithFullAccess = true
    }

    /// A sheet's own close button in its top bar: the xmark on iOS 26 and later, Done before.
    @MainActor
    func sheetCloseButton(in app: XCUIApplication) -> XCUIElement {
        app.navigationBars.buttons.matching(NSPredicate(format: "identifier == 'xmark' OR label IN {'Close', 'Done'}")).firstMatch
    }

    /// Closes a new cutling's sheet with its X and throws away what it holds: a sheet the person typed into asks Discard
    /// Changes or Keep Editing first (NewCutlingSheet.swift), an untouched one closes at once.
    @MainActor
    func discardNewCutlingSheet(in app: XCUIApplication) {
        app.navigationBars.buttons.matching(NSPredicate(format: "identifier == 'xmark' OR label IN {'Close', 'Cancel'}")).firstMatch.tap()
        let discard = app.buttons.matching(NSPredicate(
            format: "identifier == 'discardChanges' OR label IN {'Discard Changes', 'Buang Perubahan', '変更内容を破棄'}")).firstMatch
        if discard.waitForExistence(timeout: 3) { discard.tap() }
    }

    /// The setup guide's Try It field: a text field on iOS 27, a text view on iOS 17, where a vertical TextField is one.
    @MainActor
    func keyboardTestField(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'keyboardTestField' AND (elementType == %d OR elementType == %d)",
                                                             XCUIElement.ElementType.textField.rawValue,
                                                             XCUIElement.ElementType.textView.rawValue)).firstMatch
    }

    /// System prompts that cover the app at moments the test does not choose: the "Sign in with Apple ID" alert a simulator
    /// with no Apple Account raises over any app (it takes the keyboard), and the App Store's rating prompt, which comes a
    /// few seconds after the third paste. A person cancels the first and says Not Now to the second; so does every tap
    /// either one blocks.
    @MainActor
    func dismissesSystemPrompts() {
        addUIInterruptionMonitor(withDescription: "System prompt") { alert in
            for name in ["Cancel", "Not Now"] where alert.buttons[name].exists {
                alert.buttons[name].tap()
                return true
            }
            return false
        }
    }

    /// The App Store's rating prompt, answered Not Now if it is up, in the app or above it.
    @MainActor
    func dismissRatingPrompt(in app: XCUIApplication, waiting seconds: TimeInterval = 0) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for notNow in [app.buttons["Not Now"], springboard.buttons["Not Now"]]
        where seconds > 0 ? notNow.waitForExistence(timeout: seconds) : notNow.exists {
            notNow.tap()
            sleep(1)
        }
    }

    /// The part of a Settings switch row that takes a tap: iOS 27 nests the control inside the labelled switch, iOS 17
    /// reports the labelled switch alone.
    @MainActor
    func settingsSwitch(_ row: XCUIElement) -> XCUIElement {
        let inner = row.switches.firstMatch
        return inner.exists ? inner : row
    }

    /// Opens the setup guide's keyboard test field and focuses it.
    /// `onGrid` runs once the seeded grid shows, before the guide opens; pass `seeded: false`
    /// for an empty store, which has no card to wait for.
    @MainActor
    func openKeyboardTestField(in app: XCUIApplication, seeded: Bool = true, onGrid: () -> Void = {}) -> XCUIElement {
        // A first launch opens the setup guide itself; otherwise open it from the toolbar. The guide is up when a page's
        // Continue shows, or the Switch to Cutling page, whose Continue waits for a typed cutling (its Skip shows instead).
        let guidePage = app.descendants(matching: .any).matching(NSPredicate(format: "identifier IN {'continueButton', 'skipButton', 'keyboardTestField'}")).firstMatch
        if !guidePage.waitForExistence(timeout: 5) {
            if seeded {
                let card = app.descendants(matching: .any).matching(identifier: "cutlingCard").firstMatch
                XCTAssertTrue(card.waitForExistence(timeout: 180), "Seeded cards did not appear")  // a stress store (huge pictures) takes long to draw its first card
            }
            onGrid()
            let kbButton = app.buttons["keyboardToolbarButton"].firstMatch
            XCTAssertTrue(kbButton.waitForExistence(timeout: 5))
            let guide = app.buttons["keyboardSetupGuide"].firstMatch
            // With 5,500 cutlings in the store each query of the app's UI takes many seconds, so every wait is longer.
            let patience: TimeInterval = seeded ? 45 : 5
            // A tap while a large seeded store is still loading can open nothing; tap again.
            for _ in 0..<3 where !guide.exists {
                kbButton.tap()
                if guide.waitForExistence(timeout: patience) { break }
            }
            if !guide.waitForExistence(timeout: patience) { app.swipeUp() }
            XCTAssertTrue(guide.waitForExistence(timeout: patience))
            // The guide opens on a tap of its row, so tap first and then wait; the sheet can still be animating in, so tap
            // again if it did not open. (Waiting before the first tap cost every keyboard test the full 45 s.)
            for _ in 0..<3 {
                guide.tap()
                if guidePage.waitForExistence(timeout: patience) { break }
            }
        }
        // The guide reopens on its last page: step back to the first, then forward to the test page.
        let field = keyboardTestField(in: app)
        for _ in 0..<6 where !field.exists {
            // The guide's own Back: on iOS 17 the Keyboard sheet's bar behind the guide comes first in the tree.
            let back = app.navigationBars.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label == 'Back'")).firstMatch
            guard back.exists else { break }
            back.tap()
            sleep(1)
        }
        for _ in 0..<2 where !field.exists {
            let cont = app.buttons["continueButton"].firstMatch
            XCTAssertTrue(cont.waitForExistence(timeout: 3))
            cont.tap()
            sleep(1)
        }
        XCTAssertTrue(field.waitForExistence(timeout: 3), "Keyboard test field not found")
        // On a loaded Mac the first tap can land before the field takes focus; tap until a keyboard shows.
        // A retry taps only while no keyboard shows: a rising keyboard scrolls the page, and a tap at the
        // field's old place lands on whatever moved there (Continue, or empty space that closes the keyboard).
        // The Cutling keyboard is no system Keyboard element, so a field that comes up on Cutling (the keyboard used last)
        // counts too; waiting for a system keyboard alone ran out three times, a minute a test.
        for _ in 0..<3 {
            if field.isHittable { field.tap() }
            var up = false
            for _ in 0..<20 where !up {
                up = app.keyboards.firstMatch.exists || cutlingKeys(in: app) != nil
                if !up { sleep(1) }
            }
            if up { break }
        }
        sleep(2)
        return field
    }

    /// English is up: letter keys, and neither Kana nor Cutling.
    @MainActor
    func englishIsUp(_ app: XCUIApplication) -> Bool {
        app.keys["Q"].exists || app.keys["q"].exists
    }

    /// Taps the globe until English is up (a tap goes back to the keyboard used before).
    @MainActor
    func backToEnglish(_ app: XCUIApplication) {
        for attempt in 0..<4 where !englishIsUp(app) {
            let globe = keyboardGlobe(in: app)
            // No globe found: every element in the keyboard's half of the screen, by type and label, for the log.
            if attempt == 0, !globe.exists, let root = try? app.snapshot() {
                let half = app.frame.height / 2
                var lines: [String] = []
                func visit(_ n: XCUIElementSnapshot) {
                    if n.frame.midY > half, n.frame.width > 0 { lines.append("\(n.elementType.rawValue)|\(n.identifier)|\(n.label)@\(Int(n.frame.minX)),\(Int(n.frame.minY))") }
                    n.children.forEach(visit)
                }
                visit(root)
                print("KEYBOARD-TREE: " + lines.prefix(60).joined(separator: " ; "))
            }
            if globe.waitForExistence(timeout: 5) { globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
            sleep(2)
        }
    }

    /// The globe key, found by name: simulators place it differently (under the keys on most iPhones,
    /// in the bottom row of a wide one's), so no screen fraction finds it everywhere.
    /// Labels for the languages the tests and films run in.
    @MainActor
    func keyboardGlobe(in app: XCUIApplication) -> XCUIElement {
        let label = NSPredicate(format: "label ==[c] 'Next keyboard' OR label ==[c] 'Papan Ketik Berikutnya' OR label ==[c] '次のキーボード'")
        // Buttons and keys only: an any-type match found a non-key element whose press closed the keyboard.
        // Cutling's own globe (an iPhone SE or iPad, where the keyboard draws it) reaches the tree as another element type,
        // as Cutling's other keys do: looked for among all elements, still only in the screen's lower half.
        return onKeyboard(app.buttons.matching(label), in: app) ?? onKeyboard(app.keys.matching(label), in: app)
            ?? onKeyboard(app.descendants(matching: .any).matching(label), in: app)
            ?? globeByPlace(in: app) ?? app.buttons["no globe key"]
    }

    /// The Cutling keyboard's buttons, with their frames on screen, read from one accessibility snapshot; nil while
    /// Cutling is not up. The root's `CutlingKeyboardView` identifier lands on its leaves (the top row when shown, the grid,
    /// the globe), not on the keys or the root itself. iOS 27 reports the keyboard's elements in its own coordinates (the
    /// root reads 0,0), so a tap at a key's frame lands on the app above; the host of the root's size gives the offset.
    @MainActor
    func cutlingKeys(in app: XCUIApplication, tree given: XCUIElementSnapshot? = nil) -> [(label: String, frame: CGRect)]? {
        guard let tree = given ?? (try? app.snapshot()) else { return nil }
        return cutlingKeys(from: tree)
    }

    /// The keys of `cutlingKeys(in:)`, read from a snapshot alone. A keyboard counts as up only while its host lies whole on the
    /// screen: iOS slides the keyboard down (it keeps its elements in the tree, with the host at the screen's bottom edge or
    /// below) when hardware key events arrive, and brings it back a moment later. Keys placed from that host land off the
    /// screen: Safari's Reply key came out at y=1118 on a 956 pt screen (host chain 0,856,440x389 > 0,973,440x272 where the
    /// resting one is 0,592,440x364 > 0,609,440x272), and the tap went nowhere.
    @MainActor
    func cutlingKeys(from tree: XCUIElementSnapshot) -> [(label: String, frame: CGRect)]? {
        var candidates: [(keys: [(label: String, frame: CGRect)], hostSettled: Bool)] = []
        func find(_ node: XCUIElementSnapshot, _ ancestors: [XCUIElementSnapshot]) {
            if node.identifier == "CutlingKeyboardView" {
                // Up from the marked element: the keyboard's root reads 0,0, and the first element above it
                // of the same size with a real origin is its host on screen. Without such a pair the frames are
                // already on screen.
                var rootSize: CGSize?
                var host: XCUIElementSnapshot?
                for ancestor in ancestors.reversed() {
                    if ancestor.frame.origin == .zero { rootSize = ancestor.frame.size; continue }
                    guard let size = rootSize else { continue }
                    if ancestor.frame.size.matches(size) { host = ancestor }
                    break
                }
                let scope = host ?? ancestors.last ?? node
                let dx = host?.frame.minX ?? 0, dy = host?.frame.minY ?? 0
                var keys: [(label: String, frame: CGRect)] = []
                func collect(_ element: XCUIElementSnapshot) {
                    if element.elementType == .button { keys.append((element.label, element.frame.offsetBy(dx: dx, dy: dy))) }
                    element.children.forEach(collect)
                }
                // The host's own frame is on screen; only what sits under it is in keyboard coordinates.
                scope.children.forEach(collect)
                candidates.append((keys, host.map { $0.frame.minY >= 0 && $0.frame.maxY <= tree.frame.height + 1 } ?? true))
                return
            }
            for child in node.children { find(child, ancestors + [node]) }
        }
        find(tree, [])
        return candidates.first { $0.hostSettled }?.keys
    }

    /// A cutling's key on screen, by the cutling's name. Its label is the name, then the text after a comma (「、」 in Japanese);
    /// an image key's placeholder icon can come first.
    @MainActor
    func cutlingKeyFrame(_ name: String, in app: XCUIApplication) -> CGRect? {
        cutlingKeys(in: app)?.first { $0.label == name || $0.label.hasPrefix(name + ",") || $0.label.hasPrefix(name + "、") || $0.label.hasSuffix(", " + name) }?.frame
    }

    /// A point on screen, in points from the top-left corner.
    @MainActor
    func screenPoint(_ x: CGFloat, _ y: CGFloat, in app: XCUIApplication) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }

    /// The first element of `query` in the lower half of the screen.
    /// Apple's globe carries no identifier and its label is in the app's language ("Siguiente teclado", "Nächste Tastatur"), so
    /// in a language the label list lacks it is found by place: the leftmost button or key of the lowest row in the screen's
    /// lowest quarter (under the keys on a Face ID iPhone, first in the bottom row on an iPad). Read from one snapshot.
    @MainActor
    func globeByPlace(in app: XCUIApplication) -> XCUIElement? {
        guard let tree = try? app.snapshot() else { return nil }
        var found: [(type: XCUIElement.ElementType, frame: CGRect, label: String)] = []
        func walk(_ node: XCUIElementSnapshot) {
            // The lowest quarter of the screen only: with the keyboard's tree empty the bottom half held the page's Continue.
            if node.elementType == .button || node.elementType == .key, node.frame.midY > tree.frame.height * 0.75, node.frame.width > 0,
               node.identifier != "CutlingKeyboardView", node.identifier != "dictation" {
                found.append((node.elementType, node.frame, node.label))
            }
            node.children.forEach(walk)
        }
        walk(tree)
        guard let lowest = found.map({ $0.frame.midY }).max() else { return nil }
        guard let pick = found.filter({ abs($0.frame.midY - lowest) < 8 }).min(by: { $0.frame.minX < $1.frame.minX }) else { return nil }
        guard !pick.label.isEmpty else { return nil }
        return onKeyboard(app.descendants(matching: pick.type).matching(NSPredicate(format: "label == %@", pick.label)), in: app)
    }

    @MainActor
    func onKeyboard(_ query: XCUIElementQuery, in app: XCUIApplication) -> XCUIElement? {
        let half = app.frame.height / 2
        return query.allElementsBoundByIndex.first { $0.exists && $0.frame.midY > half }
    }

    /// Cutling's keys are buttons, not keys, so zero keys with Cutling's root in the tree means Cutling is up;
    /// given a cutling's name, its key must show too. Keys also read zero mid-switch, so it must still hold a second later.
    /// Each look takes a whole-tree snapshot (about 0.75 s on a simulator), so the key count is read only once Cutling
    /// shows, and two looks a second apart settle it: four took about a third of every keyboard test's time.
    @MainActor
    func cutlingKeyboardIsUp(in app: XCUIApplication, showing name: String? = nil) -> Bool {
        var steady = 0
        // One snapshot per look answers both questions; `app.keys.count` was a second whole-tree query each time.
        func systemKeys(_ node: XCUIElementSnapshot) -> Int {
            (node.elementType == .key ? 1 : 0) + node.children.reduce(0) { $0 + systemKeys($1) }
        }
        for _ in 0..<6 {
            let tree = try? app.snapshot()
            let keys = tree.flatMap { cutlingKeys(in: app, tree: $0) }
            let shown = name.map { n in keys?.contains { $0.label == n || $0.label.hasPrefix(n + ",") || $0.label.hasPrefix(n + "、") || $0.label.hasSuffix(", " + n) } ?? false } ?? (keys != nil)
            steady = shown && tree.map(systemKeys) == 0 ? steady + 1 : 0
            if steady >= 2 { return true }
            usleep(steady > 0 ? 1_000_000 : 500_000)
        }
        return false
    }

    /// Switches the focused field to the Cutling keyboard through the globe key; `hold` is how long the finger rests on
    /// a row of the globe menu before letting go.
    @MainActor
    func switchToCutlingKeyboard(in app: XCUIApplication, showing name: String? = nil, hold: TimeInterval = 0.4) {
        // A new simulator's slide-to-type introduction covers the keys and the globe until it is closed.
        let intro = app.keyboards.buttons["Continue"].firstMatch
        if intro.exists { intro.tap(); sleep(1) }
        // A tap on iOS 27's globe goes back to the keyboard used last, never on down the list, so taps alone reach
        // Cutling only when it was one of the last two keyboards used.
        XCTAssertTrue(cutlingKeyboardIsUp(in: app, showing: name) || keyboardGlobe(in: app).waitForExistence(timeout: 10),
                      "No globe key (keys: \(app.keys.count))")
        // The keyboard's own buttons, named in the log, so a run that never reaches Cutling shows what it tapped.
        // Read from one snapshot: two attributes of each element of a query cost a whole-tree query each (about 100 a call).
        if let keyboard = try? app.keyboards.firstMatch.snapshot() {
            func buttons(_ node: XCUIElementSnapshot) -> [String] {
                (node.elementType == .button ? ["\(node.identifier)|\(node.label)"] : []) + node.children.flatMap(buttons)
            }
            print("KEYBOARD-BUTTONS: " + buttons(keyboard).joined(separator: ", "))
        }
        // As a person does it: hold the globe and, in the same touch, slide up its list and let go on Cutling. The list
        // grows up from the globe in Settings' order, Cutling last, so its row is the first one above the globe; each
        // try lets go one row higher until the Cutling keyboard is up.
        // iOS 17's list keeps its one-handed row between the globe and the keyboards, with rows about 49 pt apart: a
        // finger let go on that row leaves the list open and switches nothing, and a tap on the globe there only goes
        // back to the keyboard used last.
        let iOS17 = ProcessInfo.processInfo.operatingSystemVersion.majorVersion < 18
        // Each try waits up to 8 s for Cutling's keys to reach the accessibility tree: iOS lists a freshly switched-in
        // keyboard's elements seconds after it draws, and a next try made in that gap held the globe of Cutling's own
        // keyboard, whose list is taller, so the slide let go on Keyboard Settings and left for Settings.
        func settled() -> Bool {
            let end = Date().addingTimeInterval(12)
            while Date() < end { if cutlingKeyboardIsUp(in: app) { return true }; sleep(1) }
            return false
        }
        // With two keyboards in the list (a store capture keeps US English and Cutling) a tap on the globe is the other
        // one. Up to four taps come before any slide: Cutling sometimes comes up with no accessibility tree, and switching
        // away and back brings the tree, where ten slides first cost the iPhone about 220 s a language.
        for _ in 0..<4 where !cutlingKeyboardIsUp(in: app) {
            let globe = keyboardGlobe(in: app)
            guard globe.waitForExistence(timeout: 5) else { break }
            globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            if settled() { break }
        }
        // Four taps and no Cutling, on a simulator where iOS left out the keyboard the run wrote into its records (a new
        // iPhone SE, whose emoji key stood in the globe's place): it is added in Settings as a person adds it, once.
        if !cutlingKeyboardIsUp(in: app), !KeyboardSetup.walkedSettings {
            KeyboardSetup.walkedSettings = true
            addCutlingKeyboardInSettings(walkSettings: true)
            app.activate()
            sleep(2)
            return switchToCutlingKeyboard(in: app, showing: name, hold: hold)
        }
        for row in 1...10 where !cutlingKeyboardIsUp(in: app) {
            let globe = keyboardGlobe(in: app)
            guard globe.waitForExistence(timeout: 5) else { break }
            let start = globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            let rise: CGFloat = iOS17 ? 119 + 49 * CGFloat(row - 1) : 44 * CGFloat(row)
            start.press(forDuration: 1.0, thenDragTo: start.withOffset(CGVector(dx: 70, dy: -rise)),
                        withVelocity: .slow, thenHoldForDuration: hold)
            if settled() { break }
        }
        // Each tap moves to the next keyboard; wait for each switch to land.
        for _ in 0..<15 where !cutlingKeyboardIsUp(in: app) {
            let globe = keyboardGlobe(in: app)
            // A screen-point tap: the system globe under a Face ID iPhone's keyboard refuses scroll-to-visible.
            if globe.waitForExistence(timeout: 5) { globe.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
            let tip = app.buttons.matching(NSPredicate(format: "label IN {'Continue', '次へ'} AND identifier != 'continueButton'")).firstMatch
            if tip.waitForExistence(timeout: 1) { tip.tap(); sleep(1) }
        }
    }

    /// Sets Allow Full Access for Cutling's keyboard through Settings.
    @MainActor
    func setFullAccess(_ on: Bool) {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.terminate()
        settings.launch()
        // Settings reopens on the page it was left on: back out to the list.
        let general = settings.cells.staticTexts["General"].firstMatch
        for _ in 0..<6 where !general.waitForExistence(timeout: 3) {
            let back = settings.navigationBars.buttons.firstMatch
            guard back.exists else { break }
            back.tap()
        }
        for label in ["General", "Keyboard", "Keyboards"] {
            let cell = settings.cells.staticTexts[label].firstMatch
            XCTAssertTrue(cell.waitForExistence(timeout: 10), "Settings: '\(label)' not found")
            cell.tap()
            sleep(1)
        }
        let row = settings.cells.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Cutling'")).firstMatch
        if !row.waitForExistence(timeout: 5) {
            let addNew = settings.cells["AddNewKeyboard"].firstMatch
            if !addNew.exists { settings.swipeUp() }
            addNew.tap()
            let option = settings.cells.staticTexts["Cutling"].firstMatch
            if !option.waitForExistence(timeout: 3) { settings.swipeUp() }
            option.tap()
            sleep(1)
        }
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Cutling keyboard is not in the list")
        row.tap()
        let access = settings.switches.matching(NSPredicate(format: "label CONTAINS[c] 'Allow Full Access'")).firstMatch
        XCTAssertTrue(access.waitForExistence(timeout: 5), "No Allow Full Access switch")
        if (access.value as? String == "1") != on {
            settingsSwitch(access).tap()
            sleep(1)
            for allow in [settings.alerts.buttons["Allow"].firstMatch, settings.sheets.buttons["Allow"].firstMatch] where allow.waitForExistence(timeout: 2) {
                allow.tap()
            }
            sleep(1)
        }
        XCTAssertEqual(access.value as? String, on ? "1" : "0", "Full Access is not \(on ? "on" : "off")")
        let fullAccessOn = access.value as? String == "1"
        settings.terminate()
        KeyboardSetup.addedWithFullAccess = on && fullAccessOn
    }

    /// Every labelled element in the Cutling keyboard's process that has `label`, with its frame on screen. iOS 27 reports a
    /// keyboard's elements in the keyboard's own coordinates (its root reads 0,0); the first ancestor above that root with
    /// the root's size and a real origin is its host on screen, which gives the offset (as `cutlingKeys(in:)` does).
    @MainActor
    func keyboardElement(_ label: String, in app: XCUIApplication) -> CGRect? {
        guard let tree = try? app.snapshot() else { return nil }
        func find(_ node: XCUIElementSnapshot, _ ancestors: [XCUIElementSnapshot]) -> CGRect? {
            if node.label == label, node.frame.width > 0 {
                var rootSize: CGSize?
                var offset = CGPoint.zero
                for ancestor in ancestors.reversed() {
                    if ancestor.frame.origin == .zero, ancestor.frame.size != app.frame.size { rootSize = ancestor.frame.size; continue }
                    guard let size = rootSize else { continue }
                    if ancestor.frame.size.matches(size) { offset = ancestor.frame.origin }
                    break
                }
                return node.frame.offsetBy(dx: offset.x, dy: offset.y)
            }
            for child in node.children {
                if let found = find(child, ancestors + [node]) { return found }
            }
            return nil
        }
        return find(tree, [])
    }

    @MainActor
    func tapKeyboardElement(_ label: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        var frame: CGRect?
        for _ in 0..<10 {
            frame = keyboardElement(label, in: app)
            if frame != nil { break }
            usleep(500_000)
        }
        guard let frame else {
            print("KBBAR-TREE: " + ((try? app.snapshot()).map { elementLabels(in: $0) } ?? "no tree"))
            XCTFail("No '\(label)' on screen", file: file, line: line)
            return
        }
        screenPoint(frame.midX, frame.midY, in: app).tap()
    }

    func elementLabels(in node: XCUIElementSnapshot) -> String {
        var out: [String] = []
        func walk(_ n: XCUIElementSnapshot) {
            if !n.label.isEmpty || !n.identifier.isEmpty { out.append("\(n.elementType.rawValue)|\(n.identifier)|\(n.label)|\(n.frame)") }
            n.children.forEach(walk)
        }
        walk(node)
        return out.joined(separator: "; ")
    }


    /// A new message in Messages with its body field focused and the Cutling keyboard up, showing `name`. Messages keeps
    /// the last draft (an image pasted by an earlier run included), so the draft is closed and deleted first.
    @MainActor
    func openMessagesWithCutling(showing name: String) -> XCUIApplication {
        let messages = XCUIApplication(bundleIdentifier: "com.apple.MobileSMS")
        if messages.state != .notRunning { messages.terminate() }
        messages.open(URL(string: "sms:")!)
        XCTAssertTrue(messages.wait(for: .runningForeground, timeout: 20))
        sleep(3)
        dismissMessagesWelcome(messages)
        let close = messages.buttons.matching(NSPredicate(format: "label IN {'Close', 'Cancel'} OR identifier IN {'Close', 'cancelButton', 'xmark'}")).firstMatch
        if close.waitForExistence(timeout: 5) {
            close.tap()
            let delete = [messages.buttons["Delete Draft"].firstMatch, messages.sheets.buttons["Delete Draft"].firstMatch].first { $0.waitForExistence(timeout: 3) }
            delete?.tap()
            sleep(2)
        }
        if messages.state != .notRunning { messages.terminate() }
        messages.open(URL(string: "sms:")!)
        XCTAssertTrue(messages.wait(for: .runningForeground, timeout: 20))
        sleep(3)
        dismissMessagesWelcome(messages)
        let field = messageBodyField(in: messages)
        XCTAssertTrue(field.waitForExistence(timeout: 15), "No message field")
        // The new message opens with To: focused, whose keyboard has no third-party keyboards; the body field takes the tap.
        for _ in 0..<3 where (field.value(forKey: "hasKeyboardFocus") as? Bool) != true {
            field.tap()
            sleep(2)
        }
        sleep(1)
        switchToCutlingKeyboard(in: messages, showing: name)
        sleep(1)
        return messages
    }

    /// Messages' first-run "Shared with You" sheet.
    @MainActor
    func dismissMessagesWelcome(_ messages: XCUIApplication) {
        let ok = messages.buttons["OK"].firstMatch
        if ok.waitForExistence(timeout: 3) { ok.tap(); sleep(2) }
    }

    @MainActor
    func messageBodyField(in messages: XCUIApplication) -> XCUIElement {
        let named = messages.descendants(matching: .any).matching(identifier: "messageBodyField").firstMatch
        if named.waitForExistence(timeout: 5) { return named }
        return messages.textViews.firstMatch.exists ? messages.textViews.firstMatch : messages.textFields.element(boundBy: messages.textFields.count > 1 ? 1 : 0)
    }

    /// Puts `text` on the clipboard as a person does: types it into `field`, then Select All and Cut from the edit menu,
    /// which leaves the field as it was. The test runner's own pasteboard writes are not a person's copy, and on iOS 27
    /// the keyboard's Add from Clipboard found nothing after them.
    @MainActor
    func putOnClipboard(_ text: String, typingIn field: XCUIElement, app: XCUIApplication) {
        field.typeText(text)
        sleep(1)
        func menuItem(_ label: String) -> XCUIElement {
            app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND (elementType == %d OR elementType == %d)",
                                                                 label, XCUIElement.ElementType.menuItem.rawValue,
                                                                 XCUIElement.ElementType.button.rawValue)).firstMatch
        }
        for _ in 0..<3 where !menuItem("Cut").exists {
            field.press(forDuration: 1.0)
            let selectAll = menuItem("Select All")
            if selectAll.waitForExistence(timeout: 3) { selectAll.tap(); sleep(1) }
            if menuItem("Cut").waitForExistence(timeout: 3) { break }
        }
        let cut = menuItem("Cut")
        XCTAssertTrue(cut.waitForExistence(timeout: 3), "No Cut in the edit menu")
        cut.tap()
        sleep(1)
    }
}

extension CGSize {
    /// The same size to the point: iOS 17 gives the keyboard's host in Safari 274 pt for a root of 275.
    nonisolated func matches(_ other: CGSize) -> Bool { abs(width - other.width) <= 1 && abs(height - other.height) <= 1 }
}
