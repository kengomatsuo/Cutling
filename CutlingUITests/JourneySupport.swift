//
//  JourneySupport.swift
//  CutlingUITests
//
//  What LibraryJourneyUITests and EditorsJourneyUITests share: one read of the app's screen (a single accessibility snapshot,
//  flattened), the waits that poll it, taps, presses and drags at the places it reports, steps that print their time, and
//  screenshots. Like KeyboardJourneyUITests, a journey never sleeps and never waits on an element that may not appear: it reads
//  the screen, acts on what is there, and waits on the one thing its next step needs.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

/// One read of the app's screen.
@MainActor
final class Page {
    struct Card {
        let label: String
        let frame: CGRect
        let selected: Bool
    }

    let size: CGSize
    let nodes: [XCUIElementSnapshot]

    init(_ tree: XCUIElementSnapshot) {
        size = tree.frame.size
        var flat: [XCUIElementSnapshot] = []
        func walk(_ node: XCUIElementSnapshot) { flat.append(node); node.children.forEach(walk) }
        walk(tree)
        nodes = flat
    }

    func has(id: String) -> Bool { nodes.contains { $0.identifier == id && $0.frame.width > 0 } }
    /// The topmost element with the identifier: a navigation stack keeps the pages under the shown one in the tree.
    func frame(id: String) -> CGRect? { nodes.last { $0.identifier == id && $0.frame.width > 0 }?.frame }
    func hasText(_ label: String) -> Bool { nodes.contains { $0.elementType == .staticText && $0.label == label && $0.frame.width > 0 } }
    func hasText(containing part: String) -> Bool { nodes.contains { $0.elementType == .staticText && $0.label.contains(part) } }

    func button(_ matches: @MainActor (XCUIElementSnapshot) -> Bool) -> CGRect? {
        nodes.last { ($0.elementType == .button || $0.elementType == .menuItem) && $0.frame.width > 0 && matches($0) }?.frame
    }
    func button(label: String) -> CGRect? { button { $0.label == label } }
    func button(id: String) -> CGRect? { button { $0.identifier == id } }
    func element(label: String) -> XCUIElementSnapshot? { nodes.last { $0.label == label && $0.frame.width > 0 } }
    func node(id: String) -> XCUIElementSnapshot? { nodes.last { $0.identifier == id && $0.frame.width > 0 } }

    /// The elements inside the topmost element with this identifier.
    func inside(id: String) -> [XCUIElementSnapshot] {
        guard let root = node(id: id) else { return [] }
        var flat: [XCUIElementSnapshot] = []
        func walk(_ node: XCUIElementSnapshot) { flat.append(node); node.children.forEach(walk) }
        walk(root)
        return flat
    }

    /// The grid's cards in reading order, whatever element type they come as: the elements whose identifier starts with
    /// cutlingCard and that are card-sized (a card's icon, name and ••• button carry the identifier and are small).
    lazy var cards: [Card] = {
        var seen = Set<String>()
        return nodes
            .filter { $0.identifier.hasPrefix("cutlingCard") && $0.frame.width > 120 && $0.frame.height > 100
                && $0.frame.maxY > 0 && $0.frame.minY < size.height && $0.frame.minX >= 0 && seen.insert("\($0.frame)").inserted }
            .map { Card(label: $0.label, frame: $0.frame, selected: $0.isSelected) }
            .sorted { ($0.frame.minY.rounded(), $0.frame.minX) < ($1.frame.minY.rounded(), $1.frame.minX) }
    }()
    var names: [String] { cards.map(\.label) }

    /// The card's corner button: it copies the card (a tap on the card opens its editor).
    func copyButton(of card: Card) -> CGRect? {
        // The card's parts are one element to VoiceOver, so its button carries the card's identifier and the label Copy.
        nodes.last { ($0.identifier == "copyButton" || ($0.identifier == "cutlingCard" && $0.label == "Copy"))
            && card.frame.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }?.frame
    }

    /// The pushed page's back button: the bar's first button (a wide layout keeps it outside the bar, as BackButton).
    var backButton: CGRect? {
        button(id: "BackButton") ?? nodes.last { $0.elementType == .navigationBar && $0.frame.width > 0 }
            .flatMap { bar in bar.children.first { $0.elementType == .button }?.frame }
    }

    var searchField: CGRect? { nodes.last { $0.elementType == .searchField && $0.frame.width > 0 }?.frame }

    /// Cards whose frames overlap one another: a card's text running past its card shows as the card being taller than its neighbours.
    var overlaps: [String] {
        var found: [String] = []
        for (i, a) in cards.enumerated() {
            for b in cards[(i + 1)...] where a.frame.insetBy(dx: 1, dy: 1).intersects(b.frame.insetBy(dx: 1, dy: 1)) {
                found.append("\(a.label) \(a.frame.integral) and \(b.label) \(b.frame.integral)")
            }
        }
        return found
    }

    /// The frames of everything that moves when the grid's layout does: for waiting on a change of text size or of scroll position.
    var layoutSignature: String {
        (cards.map { "\($0.frame)" } + nodes.filter { $0.elementType == .staticText && $0.frame.width > 0 }.prefix(12).map { "\($0.frame)" }).joined(separator: "|")
    }
}

/// The base of a journey: reads, waits, acts and reports.
@MainActor
class JourneyCase: XCTestCase {
    let env = ProcessInfo.processInfo.environment
    var app = XCUIApplication()
    var started = Date()
    /// Prefix of this journey's screenshots in $FORMAT_TEST_SHOTS.
    var shotPrefix: String { "journey" }
    /// The last action's place, for the message of a step that did not follow it.
    var lastAction = ""

    nonisolated override func setUpWithError() throws {
        MainActor.assumeIsolated {
            continueAfterFailure = false
            dismissesSystemPrompts()
            XCUIDevice.shared.orientation = .portrait
        }
    }

    nonisolated override func tearDown() {
        MainActor.assumeIsolated { XCUIDevice.shared.appearance = .light }
    }

    // MARK: Reading and waiting

    /// What a failure message adds about the screen, for a journey to override.
    func diagnostic(_ page: Page) -> String { "" }

    /// What stands over the screen and is closed while a step waits: a tip's popover (a journey adds its own).
    func obstacle(_ page: Page) -> CGRect? { page.button { $0.identifier == "xmark.circle.fill" } }

    func read() -> Page { Page(try! app.snapshot()) }

    /// Reads until `ok` holds; nil when `timeout` seconds pass first. Each read is a snapshot, so the loop never idles. A tip's popover
    /// that covers what the step needs is closed when it shows.
    func wait(timeout: TimeInterval = 15, _ ok: @MainActor (Page) -> Bool) -> Page? {
        let end = Date().addingTimeInterval(timeout)
        var lastClose: CGRect?
        var taps = 0
        repeat {
            let page = read()
            if ok(page) { return page }
            if let close = obstacle(page) {
                // A tip's popover left behind by a screen that was popped as the tip came back takes no tap on its own close button: a
                // tap outside it, on the title's place, closes it as it does any popover.
                taps = close == lastClose ? taps + 1 : 1
                lastClose = close
                if taps > 2 { point(page.size.width / 2, 100).tap() } else { tap(close) }
            }
        } while Date() < end
        return nil
    }

    @discardableResult
    func until(_ what: String, timeout: TimeInterval = 15, file: StaticString = #filePath, line: UInt = #line, _ ok: @MainActor (Page) -> Bool) -> Page {
        if let page = wait(timeout: timeout, ok) { return page }
        let last = read()
        shot("fail")
        let controls = last.nodes.filter { [.button, .menuItem, .switch, .alert, .sheet, .textField, .textView].contains($0.elementType) && $0.frame.width > 0 }
            .prefix(50).map { "\($0.elementType.rawValue):\($0.identifier)|\($0.label)|\(Int($0.frame.minX)),\(Int($0.frame.minY)),\(Int($0.frame.width))x\(Int($0.frame.height))" }
        XCTFail("Not reached in \(Int(timeout)) s: \(what) (last action: \(lastAction); \(diagnostic(last))cards: \(last.names.prefix(12)); controls: \(controls))", file: file, line: line)
        return last
    }

    /// Reads until two reads in a row hold the same layout (a scroll, a drop or a transition has come to rest).
    @discardableResult
    func settled(timeout: TimeInterval = 8) -> Page {
        var previous = read()
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            let page = read()
            // A tip's popover that arrives while the screen settles hides the cards from the tree: it is closed, and the screen is read again.
            if let close = obstacle(page) { tap(close); previous = read(); continue }
            if page.layoutSignature == previous.layoutSignature { return page }
            previous = page
        }
        return previous
    }

    /// A part of the screen as drawn, in points.
    func drawn(_ place: CGRect) -> Data {
        let full = XCUIScreen.main.screenshot().image
        let scale = full.scale
        let rect = CGRect(x: place.minX * scale, y: place.minY * scale, width: place.width * scale, height: place.height * scale)
        guard let cg = full.cgImage?.cropping(to: rect) else { return Data() }
        return UIImage(cgImage: cg).pngData() ?? Data()
    }

    /// Waits until a part of the screen is drawn the same twice. A sheet's elements stand at their last places in the tree while it is still
    /// sliding up, and a tap then is lost.
    func untilStill(_ place: CGRect, _ what: String) {
        var last = drawn(place)
        until("\(what) at rest", timeout: 5) { _ in
            let now = self.drawn(place)
            defer { last = now }
            return now == last
        }
    }

    // MARK: Acting

    func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { screenPoint(x, y, in: app) }
    func point(_ frame: CGRect) -> XCUICoordinate { point(frame.midX, frame.midY) }

    func tap(_ frame: CGRect) {
        lastAction = "tap \(frame.integral)"
        point(frame).tap()
    }

    /// Taps what `find` reports once its place has held for two reads in a row: a control that rides on the keyboard (the walkthrough's
    /// Next) is read at its old place while the keyboard is still coming or going, and a tap there lands on what is under it.
    func tapWhenStill(_ what: String, timeout: TimeInterval = 20, file: StaticString = #filePath, line: UInt = #line, _ find: @MainActor (Page) -> CGRect?) {
        let first = until(what, timeout: timeout, file: file, line: line) { find($0) != nil }
        var frame = find(first)
        let end = Date().addingTimeInterval(8)
        while Date() < end {
            let now = find(read())
            if now == frame, now != nil { break }
            frame = now
        }
        if let frame { tap(frame) }
    }

    func press(_ frame: CGRect, _ seconds: TimeInterval) {
        lastAction = "press \(seconds) s at \(frame.integral)"
        point(frame).press(forDuration: seconds)
    }

    /// Holds at `from`, drags to `to` and holds there before letting go.
    func drag(from: CGRect, to: CGPoint, lift: TimeInterval = 0.45, velocity: XCUIGestureVelocity = .slow, hold: TimeInterval = 1.0) {
        lastAction = "drag from \(from.integral) to \(to)"
        point(from).press(forDuration: lift, thenDragTo: point(to.x, to.y), withVelocity: velocity, thenHoldForDuration: hold)
    }

    /// A menu line springs open and takes no touch until it has settled: tapped once its place has held for 0.5 s, with a press that lasts a moment.
    @discardableResult
    func tapMenuLine(_ matches: @escaping @MainActor (XCUIElementSnapshot) -> Bool, _ what: String, file: StaticString = #filePath, line: UInt = #line) -> Page {
        var page = until("\(what) in the menu", file: file, line: line) { $0.button(matches) != nil }
        var place = page.button(matches)
        var heldSince = Date()
        let giveUp = Date().addingTimeInterval(4)
        while Date().timeIntervalSince(heldSince) < 0.5, Date() < giveUp {
            page = read()
            let now = page.button(matches)
            if now != place { place = now; heldSince = Date() }
        }
        if let place {
            lastAction = "menu line \(what) at \(place.integral)"
            point(place).press(forDuration: 0.15)
        }
        return page
    }

    func tapMenuLine(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        tapMenuLine({ $0.label == label }, label, file: file, line: line)
    }

    // MARK: Looks

    /// Dark or light, set on the device while the app runs; waits until the grid's background has turned.
    func setLook(dark: Bool) {
        XCUIDevice.shared.appearance = dark ? .dark : .light
        let end = Date().addingTimeInterval(10)
        while Date() < end, backgroundIsDark() != dark { _ = read() }
        XCTAssertEqual(backgroundIsDark(), dark, "The app did not turn \(dark ? "dark" : "light") while running")
    }

    /// The screen's left edge, between the cards, is the page's background.
    func backgroundIsDark() -> Bool {
        guard let image = XCUIScreen.main.screenshot().image.cgImage else { return false }
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = unsafe CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        context?.draw(image, in: CGRect(x: -2, y: -(image.height / 2), width: image.width, height: image.height))
        return (Int(pixel[0]) + Int(pixel[1]) + Int(pixel[2])) / 3 < 100
    }

    // MARK: Reporting

    func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = env["FORMAT_TEST_SHOTS"] { try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(shotPrefix)_\(name).png")) }
    }

    /// Runs one step and prints how long it took, so a step that idles shows by name.
    func step(_ name: String, _ body: @MainActor () -> Void) {
        let begin = Date()
        body()
        print("JOURNEY step \(name): \(Date().timeIntervalSince(begin).formatted(.number.precision(.fractionLength(1)))) s (at \(Int(Date().timeIntervalSince(started))) s)")
    }

    func note(_ text: String) { print("JOURNEY \(text)") }
}

extension XCUIElement {
    /// Taps the copy button of the card this element belongs to. The card's identifier reaches each of its parts (icon,
    /// name, button), so `self` may be any of them: the button is the Copy element in the card's top row, to the right of
    /// this part and no more than a card's width away.
    func tapCardCopyButton() {
        var last = frame
        for _ in 0..<10 {
            usleep(300_000)
            if frame == last { break }
            last = frame
        }
        let part = frame
        let copies = XCUIApplication().descendants(matching: .any)
            .matching(NSPredicate(format: "label == 'Copy' OR label == 'Copied'")).allElementsBoundByIndex
        let mine = copies.filter {
            let f = $0.frame
            return f.minX >= part.minX - 4 && f.minX < part.minX + 260 && f.midY > part.minY - 90 && f.midY < part.maxY + 10
        }.min { abs($0.frame.midY - part.midY) + abs($0.frame.minX - part.minX) < abs($1.frame.midY - part.midY) + abs($1.frame.minX - part.minX) }
        XCTAssertNotNil(mine, "No copy button beside \(label) at \(part)")
        mine?.tap()
    }
}
