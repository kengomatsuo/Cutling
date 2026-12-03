//
//  EditorsJourneyUITests.swift
//  CutlingUITests
//
//  The editors in one running app: one launch with the editors seed (`-FILLIN_TEST -EDITORS_JOURNEY`: the fill-in cutlings, one
//  cutling per format and a picture), then the editors in the order a person meets them, each asserted where it happens: the
//  card's menu and the form, the format chip that detection shows, the image editor, the Text page (its bar, the Format panel, the
//  styles on a variable by every route, a list, a link, the Variables list, a new blank, the pills' editors, Done), a date pill
//  and its editor, the page's drags and edge swipe, a new text with its suggested blanks, and the caret staying put when a letter is
//  typed mid-text (arrow keys, a tap, loaded text). Light and dark switch in the running app. Its last step is the only relaunch: the
//  walkthrough's own text box exists only on a launch with the walkthrough unseen.
//  It replaces TextPageUITests, TextPageGestureUITests, DateEditorUITests, FormatVariablesUITests, PreviewPillsUITests,
//  CaretMidTextUITests, the editor tests of FillInUITests, FormattingUITests.testEditorDetectsFormat and OnDeviceMLUITests.testEditor.
//  Screenshots go to $FORMAT_TEST_SHOTS as ej_<name>.png.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

@MainActor
final class EditorsJourneyUITests: JourneyCase {
    override var shotPrefix: String { "ej" }

    private static let common = ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES", "-RESET_TIPS"]
    private static let seed = ["-FILLIN_TEST", "-EDITORS_JOURNEY", "-hasSeenInteractiveTutorial", "YES", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + common
    private static let words = "fang help ini knp"
    private static let message = "Hi Sari, thanks for your message. I've checked order A-20481: it left our warehouse on Nov 29 and should reach you within three days."

    /// A phone's keyboard goes down on the arrow keys; an iPad's page (in a sheet too, where its bar stands above the keyboard) is placed by them.
    private var phone: Bool { app.frame.width < 600 }

    /// The page's layout follows its width: a wide page keeps its tools in the top bar and has no bar above the keyboard.
    private var wide = false

    override func obstacle(_ page: Page) -> CGRect? {
        super.obstacle(page) ?? (page.has(id: "continueButton") ? nil : page.button(label: "Continue"))
    }

    // MARK: Reading

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func textView(_ page: Page) -> XCUIElementSnapshot? {
        page.nodes.last { $0.elementType == .textView && $0.identifier == "textPage" && $0.frame.width > 0 }
            ?? page.nodes.filter { $0.elementType == .textView && $0.frame.width > 0 }.max { $0.frame.height * $0.frame.width < $1.frame.height * $1.frame.width }
    }

    /// The text view's place, waited for (the text leaves the tree while a sheet is arriving or leaving).
    private func textBox() -> CGRect {
        textView(until("the text on the page", timeout: 10) { self.textView($0) != nil })?.frame ?? .zero
    }

    private func text(_ page: Page) -> String { (textView(page)?.value as? String) ?? "" }

    /// How many pills the page's text holds, read as VoiceOver reads it: a pill is its label, or the attachment character.
    private func pills(_ page: Page) -> Int {
        let value = text(page)
        return value.components(separatedBy: "Name").count - 1 + value.filter { $0 == "\u{FFFC}" }.count
    }

    override func diagnostic(_ page: Page) -> String { "text: \(text(page).suffix(120).debugDescription); " }

    private func keyboardUp(_ page: Page) -> Bool { page.nodes.contains { $0.elementType == .keyboard && $0.frame.height > 0 } }
    private func systemKeys(_ page: Page) -> Int { page.nodes.filter { $0.elementType == .key }.count }

    // MARK: Opening

    /// A card by name, scrolled into view.
    private func reveal(_ name: String, file: StaticString = #filePath, line: UInt = #line) -> (page: Page, card: Page.Card) {
        for _ in 0..<8 {
            let page = read()
            if let card = page.cards.first(where: { $0.label == name && $0.frame.midY < page.size.height * 0.85 && $0.frame.minY > 60 }) { return (page, card) }
            if page.cards.first(where: { $0.label == name }) != nil, page.cards.first(where: { $0.label == name })!.frame.minY <= 60 { app.swipeDown(); settled() }
            else { app.swipeUp(); settled() }
        }
        XCTFail("No \(name) card", file: file, line: line)
        return (read(), Page.Card(label: name, frame: .zero, selected: false))
    }

    /// An editor from a tap on the card, or from Edit in the card's menu (as the preview pills are seen).
    private func openEditor(_ name: String, viaMenu: Bool = false, file: StaticString = #filePath, line: UInt = #line) {
        let (_, card) = reveal(name, file: file, line: line)
        if viaMenu {
            press(card.frame, 1.6)
            tapMenuLine({ $0.identifier == "editButton" || $0.label == "Edit" }, "Edit", file: file, line: line)
        } else {
            // The card's lower half: clear of its corner Copy button.
            tap(CGRect(x: card.frame.midX, y: card.frame.minY + card.frame.height * 0.7, width: 0, height: 0))
        }
    }

    private func closeEditor() {
        let page = until("the editor's back button") { $0.backButton != nil }
        tap(page.backButton!)
        until("the grid after the editor", timeout: 20) { !$0.has(id: "detailView") && !$0.has(id: "textPageRow") && !$0.cards.isEmpty }
    }

    /// From the form to the Text page with the keyboard up.
    @discardableResult
    private func openPage(file: StaticString = #filePath, line: UInt = #line) -> Page {
        for attempt in 0..<3 {
            let form = until("the form's text box", timeout: 20, file: file, line: line) { $0.has(id: "textPageRow") }
            tap(form.frame(id: "textPageRow")!)
            // A tip over the form takes the first tap as its dismissal: tapped again.
            if wait(timeout: attempt == 2 ? 15 : 5, { $0.has(id: "textPage") }) != nil { break }
        }
        let page = until("the Text page with its bar or tools", timeout: 20, file: file, line: line) { $0.has(id: "textPage") && ($0.has(id: "textPageTools") || $0.has(id: "fillInKeyboardBar")) }
        wide = page.has(id: "textPageTools")
        return page
    }

    private func backToForm(file: StaticString = #filePath, line: UInt = #line) {
        let page = read()
        guard let back = page.backButton ?? page.button({ $0.identifier == "BackButton" || $0.label == "Back" }) else { return XCTFail("No back button on the page", file: file, line: line) }
        tap(back)
        until("the form after Back", file: file, line: line) { $0.has(id: "textPageRow") && !$0.has(id: "textPage") }
    }

    // MARK: Bar

    private func inScreen(_ f: CGRect, _ page: Page) -> Bool { f.minX >= 0 && f.maxX <= page.size.width && f.width > 0 }

    /// A bar's button by label or identifier, on screen: a wide page's own are the ones in its tools (the system keyboard's shortcut bar has a
    /// Format of its own).
    private func barNode(_ page: Page, _ label: String, _ id: String?) -> XCUIElementSnapshot? {
        // (A phone's page has a second bar under the text, behind the keyboard: the higher of two is the one in reach.)
        let candidates = wide ? page.inside(id: "textPageTools") : page.nodes
        let keyboardTop = page.nodes.first { $0.elementType == .keyboard && $0.frame.height > 0 }?.frame.minY ?? .infinity
        return candidates.filter { ((!label.isEmpty && $0.label == label) || (id != nil && $0.identifier == id)) && $0.elementType == .button && $0.frame.width > 0 && $0.frame.width < 120 && self.inScreen($0.frame, page) && $0.frame.minY < keyboardTop }
            .min { ($0.frame.minY / 40).rounded() < ($1.frame.minY / 40).rounded() || (($0.frame.minY / 40).rounded() == ($1.frame.minY / 40).rounded() && $0.frame.width < $1.frame.width) }
    }

    private func barFrame(_ page: Page, _ label: String, _ id: String?) -> CGRect? { barNode(page, label, id)?.frame }

    /// An element by identifier, tapped once its place has held for a read (a sheet or a popover still arriving takes no touch).
    private func tapID(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        var place = until("\(id) on screen", file: file, line: line) { $0.has(id: id) }.frame(id: id)
        // Held for two reads 0.3 s apart: a sheet that opens as the keyboard's bar leaves rises a moment after it lands.
        var held = 0
        for _ in 0..<12 where held < 2 {
            usleep(300_000)
            let now = read().frame(id: id)
            held = now == place && now != nil ? held + 1 : 0
            place = now
        }
        if let place { tap(place) }
    }

    private func keyboardFrame(_ page: Page) -> CGRect? { page.nodes.first { $0.elementType == .keyboard && $0.frame.height > 0 }?.frame }

    /// A bar button in view: the bar slides toward it, alternately, until its place is on screen and has held for a read.
    private func barButton(_ label: String, id: String? = nil) -> CGRect? {
        var toward = true
        // A phone's bar rides on the keyboard: until the keyboard is on the screen the bar stands below it, still, and its place would hold for two reads.
        if !wide { _ = wait(timeout: 10) { page in self.keyboardFrame(page).map { $0.minY < page.size.height } ?? false } }
        for attempt in 0..<7 {
            let page = read()
            if let f = barFrame(page, label, id) {
                // Tapped once the bar and the keyboard under it have held their places for a read (the keyboard comes and goes with the key events).
                let again = read()
                if barFrame(again, label, id) == f, keyboardFrame(again) == keyboardFrame(page) { return f }
                continue
            }
            let bar = wide ? any("textPageTools") : any("fillInKeyboardBar")
            guard bar.exists else { return nil }
            if attempt == 3 { toward.toggle() }
            // Dragged along its top quarter: with no keyboard under it (iOS 17 hides it after hardware keys) the bar sits on the
            // home indicator, and a swipe through its middle went to the system's bottom-edge gesture instead of the bar. Slow and
            // held at its end, so the bar stops where the finger does rather than coasting past the button.
            let from = bar.coordinate(withNormalizedOffset: CGVector(dx: toward ? 0.8 : 0.2, dy: 0.25))
            from.press(forDuration: 0.05, thenDragTo: bar.coordinate(withNormalizedOffset: CGVector(dx: toward ? 0.2 : 0.8, dy: 0.25)), withVelocity: .slow, thenHoldForDuration: 0.4)
        }
        return nil
    }

    /// A bar button tapped until what it does shows (a tap that lands while the keyboard is still moving misses the bar).
    private func tapBar(_ label: String, id: String? = nil, until done: @MainActor @escaping (Page) -> Bool) {
        for _ in 0..<3 {
            tapBar(label, id: id)
            if wait(timeout: 4, done) != nil { return }
        }
        XCTFail("\(label.isEmpty ? id ?? "" : label) on the bar did nothing")
    }

    private func tapBar(_ label: String, id: String? = nil) {
        guard let f = barButton(label, id: id) else { return XCTFail("No \(label) on the bar") }
        let now = read()
        note("tapBar \(label) at \(f.integral) keyboards: \(now.nodes.filter { $0.elementType == .keyboard }.map { "\($0.frame.integral)" }) keys: \(systemKeys(now))")
        tap(f)
    }

    /// A style button tapped until it shows the state wanted (a tap that lands while the keyboard is still moving misses the bar).
    private func toggleBar(_ label: String, on: Bool) {
        for _ in 0..<3 {
            tapBar(label)
            if wait(timeout: 4, { _ in self.isOn(label) == on }) != nil { return }
        }
        XCTFail("\(label) did not turn \(on ? "on" : "off") on the bar")
    }

    private func isOn(_ label: String, id: String? = nil) -> Bool {
        barNode(read(), label, id)?.isSelected ?? false
    }

    /// A popover (the wide page's Format card) is closed by a tap beside it; the next place and the Escape key are tried when it stays.
    private func closePopover() {
        let size = read().size
        for place in [CGPoint(x: 0.5, y: 0.45), CGPoint(x: 0.85, y: 0.3), CGPoint(x: 0.5, y: 0.6)] {
            point(size.width * place.x, size.height * place.y).tap()
            if wait(timeout: 3, { !$0.has(id: "formatPanel") && !$0.has(id: "fillInPicker") }) != nil { return }
        }
        app.typeKey(.escape, modifierFlags: [])
    }

    // MARK: Pixels

    /// The first line of the page's text as drawn, where the "Name" pill sits.
    private func firstLine() -> Data {
        guard let frame = read().node(id: "textPage")?.frame else { return Data() }
        let full = XCUIScreen.main.screenshot().image
        let scale = full.scale
        let rect = CGRect(x: frame.minX * scale, y: frame.minY * scale, width: frame.width * scale, height: 30 * scale)
        guard let cg = full.cgImage?.cropping(to: rect) else { return Data() }
        return UIImage(cgImage: cg).pngData() ?? Data()
    }

    /// The share of pixels that differ between two crops of the same size (1 when they can't be compared).
    private func difference(_ a: Data, _ b: Data) -> Double {
        guard let ia = UIImage(data: a)?.cgImage, let ib = UIImage(data: b)?.cgImage, ia.width == ib.width, ia.height == ib.height else { return 1 }
        func pixels(_ image: CGImage) -> [UInt8] {
            var buffer = [UInt8](repeating: 0, count: image.width * image.height * 4)
            let context = unsafe CGContext(data: &buffer, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                           space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return buffer
        }
        let pa = pixels(ia), pb = pixels(ib)
        var changed = 0
        for i in stride(from: 0, to: pa.count, by: 4) where abs(Int(pa[i]) - Int(pb[i])) + abs(Int(pa[i + 1]) - Int(pb[i + 1])) + abs(Int(pa[i + 2]) - Int(pb[i + 2])) > 24 {
            changed += 1
        }
        return Double(changed) / Double(pa.count / 4)
    }

    // MARK: Typing

    /// The system's own keyboard: Cutling's keys are buttons, so keys in the tree mean the system keyboard; the globe goes on to the next.
    private func systemKeyboard() {
        for _ in 0..<4 {
            let page = read()
            if systemKeys(page) > 0 { return }
            guard let globe = page.nodes.last(where: { $0.label.lowercased() == "next keyboard" && $0.frame.midY > page.size.height / 2 && $0.frame.width > 0 })?.frame else {
                _ = wait(timeout: 3) { self.systemKeys($0) > 0 || $0.nodes.contains { $0.label.lowercased() == "next keyboard" } }
                continue
            }
            tap(globe)
            _ = wait(timeout: 4) { self.systemKeys($0) > 0 }
        }
        until("the system keyboard") { self.systemKeys($0) > 0 }
    }

    /// A touch on one of the software keyboard's keys, as the owner typed (typeText arrives as hardware key events, which never
    /// raise autocorrect or the predictive bar).
    private func pressKey(_ letter: String) {
        // The key must be on screen: the hardware key events of the arrow keys can send a phone's keyboard down, its keys staying in the tree below the screen.
        let onScreen: @MainActor (XCUIElementSnapshot, Page) -> Bool = { $0.elementType == .key && $0.label.lowercased() == letter && $0.frame.width > 0 && $0.frame.maxY < $1.size.height }
        let page = until("the \(letter) key on screen", timeout: 8) { page in page.nodes.contains { onScreen($0, page) } }
        guard let key = page.nodes.last(where: { onScreen($0, page) }) else { return }
        tap(key.frame)
    }

    private func clearText() {
        let field = any("textPage")
        field.typeKey("a", modifierFlags: .command)
        field.typeText(XCUIKeyboardKey.delete.rawValue)
        until("the text cleared") { self.text($0).isEmpty || self.text($0) == self.textView($0)?.placeholderValue }
    }

    /// Types the words, puts the caret just after "ini", then a letter and, a read later, the rest: as a person types a word. The caret
    /// stayed where the person types if the text reads "fang help inifang knp".
    /// `placing`: how the caret goes mid-text on a phone: a tap with the keyboard up, or down first (the arrow keys send a phone's keyboard down); an iPad always uses the arrow keys.
    private enum Caret { case arrows, tapKeyboardUp, tapKeyboardDown }

    private func typeInTheMiddle(placing: Caret? = nil, words alreadyTyped: Bool = false, what: String) {
        let placing = phone ? (placing ?? .tapKeyboardUp) : .arrows
        let tapping = placing != .arrows
        systemKeyboard()
        if !alreadyTyped {
            app.typeText(Self.words)
            until("the words typed") { self.text($0) == Self.words }
        }
        let before = text(read())
        if tapping {
            let font = UIFont.preferredFont(forTextStyle: .body)
            let box = textBox()
            // The first touch after typeText (hardware key events) is taken by UIKit's loupe gesture, which throws the caret to the end of
            // the text: a tap just after the end, where the caret already is, hands touch back (the letter went to the end in 3 of 3 plain
            // rounds and into the middle in 3 of 3 rounds after this tap, ab-e34-iphone). A person's fingers never meet it.
            point(box.minX + (before as NSString).size(withAttributes: [.font: font]).width + 6, box.minY + 10).tap()
            until("the keyboard after the tap at the end") { self.keyboardUp($0) }
            // The owner's way: a tap between "ini" and the space, with the keyboard down.
            if placing == .tapKeyboardDown, let done = read().button(id: "textPageDone") { tap(done); until("the keyboard down") { !self.keyboardUp($0) } }
            let page = read()
            let width = ("fang help ini" as NSString).size(withAttributes: [.font: font]).width
            guard let box = textView(page)?.frame else { return XCTFail("No text on the page") }
            point(box.minX + width - 3, box.minY + 10).tap()
            until("the keyboard after the tap") { self.keyboardUp($0) }
            systemKeyboard()
        } else {
            for _ in 0..<4 { app.typeKey(.leftArrow, modifierFlags: []) }
        }
        pressKey("f")
        let afterF = until("the first letter inserted once") { self.text($0).count == before.count + 1 }
        let typedF = text(afterF)
        let words = Array(before), after = Array(typedF)
        var at = 0
        while at < words.count, at < after.count, words[at] == after[at] { at += 1 }
        XCTAssertLessThan(at, words.count, "\(what): the caret was not in the middle when the first letter went in: \(typedF)")
        let expected = String(after[...at]) + "ang" + String(after[(at + 1)...])
        for letter in "ang" {
            pressKey(String(letter))
            _ = read()
        }
        let final = until("\(what): ang typed after the f", timeout: 10) { self.text($0).count == before.count + 4 }
        XCTAssertEqual(text(final), expected, "\(what): the caret left the letter just typed")
        note("caret \(what): \(before) -> \(typedF) -> \(text(final))")
    }

    // MARK: The journey

    func testEditorsJourney() throws {
        started = Date()

        step("launch") {
            app = XCUIApplication()
            app.launchArguments += Self.seed
            app.launch()
            // A first launch shows the More options tip; on iOS 17 its popover hides the grid from the tree until it closes.
            let tipClose = app.buttons.matching(NSPredicate(format: "label == 'Close' OR identifier == 'Close'")).firstMatch
            if tipClose.waitForExistence(timeout: 6) { tipClose.tap() }
            let page = until("the seeded cards", timeout: 90) { $0.names.contains("Reply") }
            XCTAssertTrue(page.names.contains("Reply"), "No Reply card")
            shot("01-grid")
        }

        step("a held card shows its menu and its preview, Edit opens the form") {
            let (_, card) = reveal("Reply")
            press(card.frame, 1.6)
            let menu = until("the card's menu") { $0.button { $0.identifier == "editButton" || $0.label == "Edit" } != nil }
            XCTAssertNotNil(menu.button(label: "Duplicate"), "No Duplicate in the menu")
            shot("02-long-press-preview")
            tapMenuLine({ $0.identifier == "editButton" || $0.label == "Edit" }, "Edit")
            let form = until("the form", timeout: 20) { $0.has(id: "textPageRow") && $0.has(id: "detailView") }
            XCTAssertNotNil(form.frame(id: "textPageRow"), "The form has no way into the Text page")
            shot("03-form")
        }

        step("typing the name shows the keyboard alone: the bar belongs to the Text page") {
            let page = read()
            guard let name = page.nodes.first(where: { $0.elementType == .textField && $0.frame.width > 0 })?.frame else { return XCTFail("No name field") }
            tap(name)
            let typing = until("the keyboard for the name") { self.keyboardUp($0) }
            XCTAssertFalse(typing.has(id: "fillInKeyboardBar"), "The variables bar shows while typing the name")
            shot("04-name-keyboard")
        }

        var unselectedLine = Data()
        step("the Text page opens from the form") {
            let page = openPage()
            XCTAssertTrue(page.has(id: "textPageTools") || page.has(id: "fillInKeyboardBar"), "No variables on the Text page's bars")
            systemKeyboard()
            shot("05-page")
            unselectedLine = firstLine()
        }

        step("Aa opens the Format panel and closes again") {
            // Tapped again if it lands while the keyboard is still rising (iOS 17's bar stood 48 pt lower at the first tap).
            tapBar("Format") { $0.has(id: "formatPanel") }
            // The bar leaves with the keyboard as the panel takes its place.
            var page = until("the Format panel and the bar gone from above it", timeout: 10) { $0.has(id: "formatPanel") && (self.wide || !$0.has(id: "fillInKeyboardBar")) }
            shot("06-format-panel")
            if wide {
                closePopover()
                until("the panel closed") { !$0.has(id: "formatPanel") }
            } else {
                XCTAssertFalse(page.has(id: "fillInKeyboardBar"), "The bar still stands above the Format panel")
                tap(page.button(id: "formatPanelClose")!)
                page = until("the bar back after the panel") { $0.has(id: "fillInKeyboardBar") && !$0.has(id: "formatPanel") }
            }
        }

        step("every route styles a variable the way it styles words") {
            @MainActor func selectPill() {
                let field = any("textPage")
                field.typeKey(.upArrow, modifierFlags: .command)
                for _ in 0..<3 { field.typeKey(.rightArrow, modifierFlags: []) }
                field.typeKey(.rightArrow, modifierFlags: .shift)
            }
            @MainActor func selected() { for _ in 0..<3 { selectPill(); if self.difference(self.firstLine(), unselectedLine) > 0.002 { return } } }
            selected()
            note("text after the pill selected: \(text(read()).debugDescription)")
            let plain = firstLine()
            shot("07-pill-selected")
            @MainActor func styled(_ what: String) { XCTAssertGreaterThan(difference(firstLine(), plain), 0.002, "\(what) left the selected pill looking the same") }
            @MainActor func plainAgain(_ what: String) { XCTAssertLessThan(difference(firstLine(), plain), 0.002, "\(what): the pill did not go back to plain with its selection kept") }
            // The bar's styles, each on and off again with the pill still selected.
            // (A wide page keeps no styles on its tools: the shortcuts and the Format panel below are its routes.)
            for label in wide ? [] : ["Bold", "Italic", "Underline", "Strikethrough", "Highlight"] {
                toggleBar(label, on: true)
                styled("\(label) from the bar")
                toggleBar(label, on: false)
                plainAgain("\(label) from the bar, tapped again")
                selected()
            }
            note("text after the bar routes: \(text(read()).debugDescription)")
            // The keyboard shortcuts.
            for (key, name) in [("b", "Bold"), ("i", "Italic"), ("u", "Underline")] {
                any("textPage").typeKey(key, modifierFlags: .command)
                until("⌘\(key.uppercased()) styled the pill") { _ in self.difference(self.firstLine(), plain) > 0.002 }
                shot("08-shortcut-\(name)")
                any("textPage").typeKey(key, modifierFlags: .command)
                until("⌘\(key.uppercased()) again plain") { _ in self.difference(self.firstLine(), plain) < 0.002 }
                selected()
            }
            note("text after the shortcuts: \(text(read()).debugDescription)")
            // The Aa Format panel: Bold on and off, then on, kept for the save. A wide page's popover covers part of the line, so it is
            // closed before the pixels are compared and opened again for the next tap.
            @MainActor func openPanel() {
                // A popover that is still closing swallows the first tap: tapped again.
                for _ in 0..<2 {
                    tapBar("Format")
                    if wait(timeout: 4, { $0.has(id: "formatPanel") }) != nil { return }
                }
                until("the Format panel") { $0.has(id: "formatPanel") }
            }
            @MainActor func closePanel() {
                let page = read()
                if wide { closePopover() } else { tap(page.button(id: "formatPanelClose")!) }
                until("the panel closed") { !$0.has(id: "formatPanel") }
            }
            @MainActor func panelBold(_ on: Bool, last: Bool) {
                // Once the card has come to rest: a tap while it still rose landed under Bold (iOS 17).
                tapID("format.bold")
                if wide { shot("09-panel-bold-\(on)"); note("panel bold \(on): text \(text(read()).debugDescription)"); closePanel(); note("panel closed: text \(text(read()).debugDescription)") }
                until("Bold from the panel \(on ? "on" : "off")") { _ in on ? self.difference(self.firstLine(), plain) > 0.002 : self.difference(self.firstLine(), plain) < 0.002 }
                if wide, !last { openPanel() }
            }
            openPanel()
            // (A wide page's popover closes by a tap in the text, which changes the selection the pixels are compared with: on and kept there.)
            if wide { panelBold(true, last: true) } else { panelBold(true, last: false); panelBold(false, last: false); panelBold(true, last: true) }
            if !wide { shot("09-panel-bold"); closePanel() }
        }

        var listText = ""
        step("styles, a list and a link on the bar") {
            // The caret to the end, so what is typed follows the text: a tap below the text, which also brings the keyboard back (the key events of
            // the step before send it down).
            note("before the tap below the text: \(text(read()).debugDescription)")
            // A wide page keeps its pill selected through a tap below the text: ⌘↓ puts the caret at the end instead.
            if wide { any("textPage").typeKey(.downArrow, modifierFlags: .command) }
            else if let box = textView(read())?.frame { point(box.midX, box.maxY - 12).tap() }
            note("after the tap below the text: \(text(read()).debugDescription)")
            until("the keyboard up under the bar", timeout: 10) { page in self.keyboardFrame(page).map { $0.minY < page.size.height } ?? false }
            _ = settled()
            if !wide {
                for name in ["Bold", "Underline", "Highlight"] {
                    toggleBar(name, on: true)
                    if name == "Bold" { shot("10-bar-bold"); toggleBar(name, on: false) }
                }
                app.typeText(" marked")
                shot("11-bar-underline-highlight")
                toggleBar("Underline", on: false); toggleBar("Highlight", on: false)
            }
            // The list button; its menu has Bulleted, Dashed and Numbered.
            guard let list = barButton("", id: "editorBarMenu.list.bullet") else { return XCTFail("No list button") }
            tap(list)
            let menu = until("the list menu") { $0.button(label: "Bulleted") != nil }
            XCTAssertNotNil(menu.button(label: "Numbered"), "The list menu lacks Numbered")
            XCTAssertNotNil(menu.button(label: "Dashed"), "The list menu lacks Dashed")
            shot("12-list-menu")
            tap(menu.button(label: wide ? "Numbered" : "Bulleted")!)
            until("the list menu closed") { $0.button(label: "Bulleted") == nil }
            app.typeText(wide ? "\nSecond" : "\nMilk\nEggs")
            let listed = until("the list typed", timeout: 10) { self.text($0).contains(wide ? "2. Second" : "• Milk\n• Eggs") }
            listText = text(listed)
            XCTAssertTrue(isOn("", id: "editorBarMenu.list.bullet") || wide, "The list button does not show as on inside a list")
            shot("13-list-typed")
            if !wide {
                // Return on an empty item ends the list, as in Notes.
                app.typeText("\n\n")
                let ended = until("the list ended") { !self.text($0).hasSuffix("• ") && self.text($0).count > listText.count }
                XCTAssertFalse(text(ended).hasSuffix("• "), "Return on an empty item left the list running")
                // The link button asks in a sheet.
                tapBar("Add Link")
                until("the Add Link sheet", timeout: 10) { $0.has(id: "linkAddress") }
                shot("14-link-sheet")
                tapID("linkCancel")
                until("the sheet closed after Cancel") { !$0.has(id: "linkAddress") }
            }
        }

        step("Variables: a new blank is typed once; the pills open their editors") {
            let before = pills(read())
            tapBar("Variables", id: "editorBar.curlybraces") { $0.has(id: "fillInPicker") }
            var page = read()
            shot("15-picker")
            XCTAssertTrue(page.has(id: "fillInKind-date"), "The Variables list has no Date row")
            tapID("fillInKind-blank")
            page = until("the blank's editor") { $0.has(id: "fillInName") }
            shot("16-new-blank")
            tapID("fillInEditorDone")
            until("one pill for one Done", timeout: 10) { self.pills($0) == before + 1 }
            XCTAssertEqual(pills(settled()), before + 1, "Done typed the new blank more or fewer times than once")
            shot("17-after-insert")
            // The first pill, "Name", opens its editor; the date pill, a line below.
            let box = textBox()
            point(box.minX + 60, box.minY + 12).tap()
            page = until("the Name pill's editor", timeout: 10) { $0.has(id: "fillInName") }
            shot("18-pill-editor")
            tapID("fillInEditorDone")
            until("the editor closed") { !$0.has(id: "fillInEditorDone") }
        }

        step("Done puts the keyboard down") {
            // An iPad's page has no Done check and no second bar, as Notes on iPad has neither.
            if wide { return XCTAssertFalse(read().has(id: "textPageDone"), "A wide page shows a Done check") }
            var page = read()
            if page.button(id: "textPageDone") == nil { tap(textView(page)!.frame); page = until("the keyboard and its Done check") { $0.button(id: "textPageDone") != nil } }
            tap(page.button(id: "textPageDone")!)
            page = until("the keyboard's bar gone after Done") { !$0.has(id: "textPageDone") && !$0.has(id: "fillInKeyboardBar") }
            XCTAssertNotNil(page.button(label: "Variables"), "No bar at the bottom with the keyboard down")
            shot("19-keyboard-down")
        }

        step("Bold stays on the pill after the page is left and opened again") {
            backToForm()
            shot("20-form-after")
            openPage()
            let reopened = firstLine()
            XCTAssertGreaterThan(difference(reopened, unselectedLine), 0.002, "The pill's bold did not survive leaving the page and opening it again")
            shot("21-page-reopened")
        }

        step("a date pill and its editor") {
            clearText()
            // The bar's Today's Date button types the same date pill as the Variables list's Date row (which the list is checked to hold).
            tapBar("", id: "editorBar.calendar") { !self.text($0).isEmpty }
            shot("22-date-inserted")
            @MainActor func row(_ page: Page, _ title: String) -> CGRect? {
                let escaped = NSRegularExpression.escapedPattern(for: title)
                let regex = try! NSRegularExpression(pattern: "^(.*, )?\(escaped)(, .*)?$")
                return page.nodes.first { ($0.elementType == .button || $0.elementType == .cell) && $0.frame.width > 0
                    && regex.firstMatch(in: $0.label, range: NSRange($0.label.startIndex..., in: $0.label)) != nil }?.frame
            }
            /// A row of the sheet's list scrolled into reach: found in the tree wherever it is, the list is dragged toward it (a drag that
            /// is held before it lifts has no momentum, so one never carries a row past the screen), and read again once it has come to rest.
            @MainActor func reach(_ title: String? = nil, id: String? = nil) -> CGRect? {
                for _ in 0..<8 {
                    let page = settled()
                    let f = title.flatMap { row(page, $0) } ?? id.flatMap { page.frame(id: $0) }
                    if let f, f.minY > 0, f.maxY < page.size.height - 20 { return f }
                    let above = f.map { $0.minY <= 0 } ?? false
                    let x = page.size.width / 2
                    let (from, to) = above ? (page.size.height * 0.55, page.size.height * 0.85) : (page.size.height * 0.85, page.size.height * 0.5)
                    point(x, from).press(forDuration: 0.05, thenDragTo: point(x, to), withVelocity: .slow, thenHoldForDuration: 0.3)
                }
                return nil
            }
            @MainActor func openPill() {
                let box = textBox()
                point(box.minX + 28, box.minY + 14).tap()
                until("the date pill's editor", timeout: 10) { $0.has(id: "fillInEditorDone") }
            }
            @MainActor func choose(_ title: String, as name: String) {
                guard let option = reach(title) else { return XCTFail("No \(title) row in the date editor") }
                tap(option)
                shot("23-editor-\(name)")
                tapID("fillInEditorDone")
                until("the date editor closed") { !$0.has(id: "fillInEditorDone") }
                // The pill is back in the text once the editor has closed (the text reads empty while the sheet is leaving).
                let page = until("the pill back in the text after \(title)", timeout: 10) { !self.text($0).isEmpty }
                note("date \(name): \(text(page).debugDescription)")
            }
            openPill()
            shot("23-editor-opened")
            tapID("fillInEditorDone")
            until("the editor closed") { !$0.has(id: "fillInEditorDone") }
            for (title, name) in [("Weekday", "weekday"), ("Date and Time", "datetime"), ("Time", "time"), ("Date", "date"), ("Tomorrow", "tomorrow"), ("Short", "short"), ("ISO 8601", "iso")] {
                openPill()
                choose(title, as: name)
            }
            // A pattern of one's own: Custom shows a field with the guide under it.
            openPill()
            guard let custom = reach("Custom") else { return XCTFail("No Custom row") }
            tap(custom)
            guard let pattern = reach(id: "fillInDatePattern") else { return XCTFail("Custom shows no pattern field") }
            shot("24-editor-custom")
            tap(pattern)
            app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 30) + "EEEE d MMM")
            until("the pattern typed") { ($0.node(id: "fillInDatePattern")?.value as? String) == "EEEE d MMM" }
            shot("25-editor-custom-typed")
            tapID("fillInEditorDone")
            until("the editor closed") { !$0.has(id: "fillInEditorDone") }
            // A day of one's own: the Day section's Custom, then two steps on with its stepper.
            openPill()
            for _ in 0..<7 {
                let page = read()
                let customs = page.nodes.filter { $0.elementType == .button && $0.frame.width > 0 && ($0.label == "Custom" || $0.label.hasSuffix(", Custom") || $0.label.hasPrefix("Custom,")) }
                if customs.count > 1, customs[1].frame.maxY < page.size.height * 0.9, customs[1].frame.minY > 0 { break }
                point(page.size.width / 2, page.size.height * 0.85).press(forDuration: 0.05, thenDragTo: point(page.size.width / 2, page.size.height * 0.5), withVelocity: .slow, thenHoldForDuration: 0.3)
                _ = settled()
            }
            let customs = read().nodes.filter { $0.elementType == .button && $0.frame.width > 0 && ($0.label == "Custom" || $0.label.hasSuffix(", Custom") || $0.label.hasPrefix("Custom,")) }
            XCTAssertGreaterThan(customs.count, 1, "No Custom day row")
            if customs.count > 1 {
                tap(customs[1].frame)
                guard reach(id: "fillInDateStep") != nil else {
                    let page = read()
                    note("no day stepper; date ids: \(page.nodes.filter { $0.identifier.hasPrefix("fillInDate") }.map { "\($0.identifier)|\($0.frame.integral)" }) custom rows: \(customs.map { "\($0.label)|\($0.frame.integral)" })")
                    shot("fail-day-stepper")
                    return XCTFail("No day stepper")
                }
                shot("26-editor-custom-day")
                tapID("fillInDateStep-Increment"); tapID("fillInDateStep-Increment")
                shot("27-editor-custom-day-stepped")
            }
            tapID("fillInEditorDone")
            until("the editor closed") { !$0.has(id: "fillInEditorDone") }
            shot("28-text-custom-day")
        }

        step("the page in dark, in the running app") {
            setLook(dark: true)
            shot("29-dark-page")
            tapBar("Format")
            until("the Format panel in dark") { $0.has(id: "formatPanel") }
            shot("30-dark-format")
            if wide { closePopover() } else { tap(read().button(id: "formatPanelClose")!) }
            until("the panel closed") { !$0.has(id: "formatPanel") }
            tapBar("Variables", id: "editorBar.curlybraces")
            until("the Variables list in dark") { $0.has(id: "fillInPicker") }
            shot("31-dark-picker")
            if let close = read().button(id: "xmark") { tap(close) } else { point(read().size.width / 2, read().size.height * 0.1).tap() }
            until("the picker closed") { !$0.has(id: "fillInPicker") }
            setLook(dark: false)
        }

        step("drags in the text of an existing cutling never close the page; the edge swipe goes back") {
            gestures(new: false)
        }

        step("format chips: detection, never a pick") {
            openEditor("Rich")
            let rich = until("the Rich editor", timeout: 20) { $0.has(id: "detailView") }
            @MainActor func chip(_ page: Page, _ prefix: String) -> CGRect? {
                page.inside(id: "detailView").last { $0.elementType == .button && $0.label.hasPrefix(prefix) && $0.frame.width > 0 }?.frame
            }
            _ = rich
            let formatted = until("a Formatted chip") { chip($0, "Formatted") != nil }
            shot("32-editor-formatted")
            tap(chip(formatted, "Formatted")!)
            until("the chip's menu") { $0.button(label: "Plain Text") != nil || $0.button(label: "Code") != nil }
            shot("33-chip-menu")
            point(read().size.width / 2, read().size.height * 0.1).tap()
            until("the chip's menu closed") { $0.button(label: "Plain Text") == nil && $0.button(label: "Code") == nil }
            closeEditor()
            openEditor("Plain")
            var page = until("the Plain editor", timeout: 20) { $0.has(id: "detailView") }
            page = settled()
            XCTAssertNil(chip(page, "Code") ?? chip(page, "Formatted"), "Plain text should show no chip")
            shot("34-editor-plain")
            closeEditor()
            openEditor("Legacy")
            until("the Legacy editor", timeout: 20) { $0.has(id: "detailView") }
            until("Undecided code detected as Code", timeout: 15) { chip($0, "Code") != nil }
            shot("35-legacy-code")
            closeEditor()
        }

        step("the image editor") {
            openEditor("Coffee")
            until("the image editor", timeout: 20) { page in page.nodes.contains { $0.label.hasPrefix("Image preview") } }
            shot("36-image-editor")
            let page = read()
            XCTAssertNil(page.nodes.first { $0.label == "This image can't be read." }, "The picture can't be read")
            XCTAssertNil(page.nodes.first { $0.label == "No image selected" }, "The editor shows no image")
            closeEditor()
        }

        step("a new text: the page, suggested blanks and the caret mid-text") {
            tapWhenStill("the + button") { $0.button(label: "Add cutling") }
            tapMenuLine("Text Cutling")
            until("the New sheet's form", timeout: 20) { $0.has(id: "textPageRow") }
            shot("37-new-form")
            openPage()
            systemKeyboard()
            // The caret stays put in the middle of the text: arrow keys first, in the page of a new cutling.
            typeInTheMiddle(what: "Text page, arrow keys")
            // By a tap with the keyboard down.
            clearText()
            app.typeText(Self.words)
            until("the words typed") { self.text($0) == Self.words }
            typeInTheMiddle(placing: .tapKeyboardDown, words: true, what: "Text page, a tap")
            // Loaded text: typed, the page left and opened again.
            clearText()
            app.typeText(Self.words)
            until("the words typed") { self.text($0) == Self.words }
            backToForm()
            openPage()
            XCTAssertEqual(text(read()), Self.words, "The reopened page does not hold the text")
            typeInTheMiddle(words: true, what: "Loaded text on the page")
            // Suggested blanks: a message with an order number and a date.
            clearText()
            app.typeText(Self.message)
            until("the message typed") { self.text($0) == Self.message }
            shot("38-message-typed")
            // Back to the form, where the suggested blanks stand: by the Done check where the page has one, else by Back (an iPad's page has no check).
            if let done = read().button(id: "textPageDone") { tap(done); backToForm() } else { backToForm() }
            let chips = until("a Suggested Blanks chip for A-20481", timeout: 20) { page in page.nodes.contains { $0.elementType == .button && $0.label.contains(": A-20481") } }
            shot("39-form-chips")
            XCTAssertTrue(chips.nodes.contains { $0.elementType == .button && $0.label.contains(": Nov 29") }, "No chip for the date")
            tap(chips.nodes.last { $0.elementType == .button && $0.label.contains(": A-20481") }!.frame)
            until("the chip gone after its blank was made", timeout: 10) { page in !page.nodes.contains { $0.elementType == .button && $0.label.contains(": A-20481") } }
            shot("40-chip-tapped")
        }

        step("drags in a new cutling's text; the New sheet still closes by a drag down on its form") {
            openPage()
            clearText()
            app.typeText((1...30).map { "Line \($0)" }.joined(separator: "\n"))
            until("thirty lines typed") { self.text($0).hasSuffix("Line 30") }
            gestures(new: true)
        }

        // The walkthrough's own text box exists only while the walkthrough runs, and it starts only on a launch that finds it unseen.
        step("relaunch: the caret in the walkthrough's box") {
            app.terminate()
            app = XCUIApplication()
            app.launchArguments += ["-UITEST", "-hasSeenInteractiveTutorial", "NO", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + Self.common
            app.launch()
            @MainActor func next() {
                let match: @MainActor (XCUIElementSnapshot) -> Bool = { $0.identifier == "tutorialNext" || ($0.label == "Next" && $0.identifier.isEmpty) }
                tapWhenStill("the walkthrough's Next", timeout: 30) { page in page.button(match) }
            }
            next()
            tapWhenStill("the + on the add step") { $0.button(label: "Add cutling") }
            until("the name field", timeout: 20) { $0.nodes.contains { $0.elementType == .textField && $0.frame.width > 0 } }
            app.typeText("Thanks")
            until("the name typed") { page in page.nodes.contains { $0.elementType == .textField && ($0.value as? String) == "Thanks" } }
            tapWalkthroughNextAboveKeyboard(in: app)
            until("the walkthrough's text step", timeout: 20) { page in page.nodes.contains { $0.label.contains("As you type") } }
            // The form holds several text views: the box is the tall one, tapped by its place.
            let page = until("the text box") { page in page.nodes.contains { $0.elementType == .textView && $0.frame.height > 60 } }
            let box = page.nodes.filter { $0.elementType == .textView }.max { $0.frame.height < $1.frame.height }!.frame
            tap(box)
            until("the keyboard") { self.keyboardUp($0) }
            typeInTheMiddle(placing: .arrows, what: "Walkthrough box")
        }
    }

    // MARK: Gestures

    /// A drag in the text scrolls it and pulls the keyboard down as Notes does, and never closes the editor around the page; the
    /// edge swipe and the back button go back to the form, and a drag down on the New sheet's form still closes the sheet.
    private func gestures(new: Bool) {
        let kind = new ? "new" : "edit"
        func dragDown(slow: Bool) {
            point(app.frame.width / 2, app.frame.height * 0.25)
                .press(forDuration: 0.05, thenDragTo: point(app.frame.width / 2, app.frame.height * 0.92), withVelocity: slow ? 600 : 2500, thenHoldForDuration: 0.05)
        }
        if !keyboardUp(read()) { tap(textBox()); until("the keyboard") { self.keyboardUp($0) } }
        shot("g-\(kind)-1-keyboard-up")
        dragDown(slow: true)
        var page = until("the keyboard pulled down by the drag", timeout: 10) { !self.keyboardUp($0) }
        XCTAssertTrue(page.has(id: "textPage"), "A slow drag down in the text closed the editor")
        shot("g-\(kind)-2-after-slow-drag")
        dragDown(slow: false)
        page = settled()
        XCTAssertTrue(page.has(id: "textPage"), "A flick down in the text closed the editor")
        point(app.frame.width / 2, app.frame.height * 0.8)
            .press(forDuration: 0.05, thenDragTo: point(app.frame.width / 2, app.frame.height * 0.2), withVelocity: 2500, thenHoldForDuration: 0.05)
        page = settled()
        XCTAssertTrue(page.has(id: "textPage"), "A flick up in the text closed the editor")
        // A swipe from the left edge goes back one step, to the form, and no further: a flick, lifted while moving right (a drag that stopped
        // before the lift was cancelled in 6 of 9 runs). From the navigation bar's left edge, which is the sheet's own edge on an iPad.
        let bar = page.nodes.last { $0.elementType == .navigationBar && $0.frame.width > 0 }?.frame ?? CGRect(origin: .zero, size: page.size)
        point(bar.minX + 2, page.size.height / 2)
            .press(forDuration: 0.05, thenDragTo: point(bar.minX + bar.width * 0.8, page.size.height / 2), withVelocity: 1500, thenHoldForDuration: 0)
        page = until("the form after the edge swipe", timeout: 10) { $0.has(id: "textPageRow") && !$0.has(id: "textPage") }
        shot("g-\(kind)-3-after-edge-swipe")
        XCTAssertTrue(page.has(id: "textPageRow"), "A swipe from the left edge went past the form")
        // The back button too.
        openPage()
        backToForm()
        if new {
            // Back on the form, a drag down closes the New sheet again, as before the page was opened.
            point(app.frame.width / 2, app.frame.height * 0.2)
                .press(forDuration: 0.05, thenDragTo: point(app.frame.width / 2, app.frame.height * 0.95), withVelocity: 1500, thenHoldForDuration: 0.05)
            until("the New sheet closed by a drag down", timeout: 10) { !$0.has(id: "textPageRow") && !$0.cards.isEmpty }
        } else {
            closeEditor()
        }
    }
}
