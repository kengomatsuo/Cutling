//
//  KeyboardJourneyUITests.swift
//  CutlingUITests
//
//  Every keyboard feature in one running app: one launch with the journey seed (`-FILLIN_TEST -PROGRAMMABLE -SMARTFILL
//  -KEYBOARD_JOURNEY`), then the features in the order a person meets them, each asserted where it happens. The journey never
//  terminates Cutling, never goes to the Home Screen and never sleeps: each step reads the screen once (one snapshot), acts on
//  what is there, and waits on the one thing the next step needs. The keyboard, Full Access and paste are set from files by
//  scripts/ui-test.sh (TEST_RUNNER_CUTLING_KEYBOARD_READY). Its last steps use the Keyboard page's debug switches (Fill-In
//  Suggestions, debug builds): fill-ins off, then the free limit reached, and last Full Access off in iOS Settings.
//  It replaces KeyboardBarUITests, ProgrammableUITests, LongInsertUITests, OnDeviceMLUITests' keyboard tests, the keyboard
//  tests of FillInUITests and SmartFillInUITests, and FormattingUITests.testKeyboardInsertsByFormat.
//  Screenshots go to $FORMAT_TEST_SHOTS as kj_<name>.png when set.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

/// One read of an app's screen: its whole accessibility tree from one snapshot, and what the Cutling keyboard shows in it.
final class Screen {
    let size: CGSize
    let nodes: [XCUIElementSnapshot]
    let keys: [(label: String, frame: CGRect)]?
    let systemKeys: Int
    private let tree: XCUIElementSnapshot

    @MainActor
    init(_ tree: XCUIElementSnapshot, keys: [(label: String, frame: CGRect)]?) {
        self.tree = tree
        self.size = tree.frame.size
        self.keys = keys
        var flat: [XCUIElementSnapshot] = []
        func walk(_ node: XCUIElementSnapshot) { flat.append(node); node.children.forEach(walk) }
        walk(tree)
        nodes = flat
        // A keyboard that iOS has slid below the screen (hardware key events from typeText hide it in some runs) keeps its keys in the
        // tree: only the keys on the screen count, so a hidden keyboard reads as none and the field is tapped for it.
        systemKeys = flat.filter { $0.elementType == .key && $0.frame.midY < tree.frame.height }.count
    }

    /// The keyboard on screen: the host of Cutling's root, whose own frame is on screen (the keys under it are in keyboard coordinates).
    /// For a failure message: each marked root's chain of ancestor frames (the host is picked from it), and where the Reply key came out.
    func hostChains() -> [String] {
        var chains: [String] = []
        func find(_ node: XCUIElementSnapshot, _ ancestors: [XCUIElementSnapshot]) {
            if node.identifier == "CutlingKeyboardView" {
                // The whole chain from the app's window, a run of equal frames written once with its count.
                var parts: [String] = []
                var count = 0
                var previous = ""
                for n in ancestors {
                    let part = "\(n.elementType.rawValue)\(n.identifier.isEmpty ? "" : ":" + n.identifier)@\(Int(n.frame.minX)),\(Int(n.frame.minY)),\(Int(n.frame.width))x\(Int(n.frame.height))"
                    if part == previous { count += 1; continue }
                    if count > 1 { parts[parts.count - 1] += "x\(count)" }
                    parts.append(part); previous = part; count = 1
                }
                if count > 1 { parts[parts.count - 1] += "x\(count)" }
                let chain = parts.joined(separator: " > ")
                if !chains.contains(chain) { chains.append(chain) }
                return
            }
            for child in node.children { find(child, ancestors + [node]) }
        }
        find(tree, [])
        return chains
    }

    lazy var keyboardFrame: CGRect? = {
        // Every marked root, preferring the one whose host is on the screen (a keyboard slid below it can stay in the tree).
        var frames: [CGRect] = []
        func find(_ node: XCUIElementSnapshot, _ ancestors: [XCUIElementSnapshot]) {
            if node.identifier == "CutlingKeyboardView" {
                var rootSize: CGSize?
                var host: XCUIElementSnapshot?
                for ancestor in ancestors.reversed() {
                    if ancestor.frame.origin == .zero { rootSize = ancestor.frame.size; continue }
                    guard let known = rootSize else { continue }
                    if ancestor.frame.size.matches(known) { host = ancestor }
                    break
                }
                frames.append((host ?? ancestors.last ?? node).frame)
                return
            }
            for child in node.children { find(child, ancestors + [node]) }
        }
        find(tree, [])
        return frames.first { $0.minY < size.height } ?? frames.first
    }()
    /// Where the grid's first row starts at rest, once known (the host frame above is not a reliable top on a phone).
    var gridTop: CGFloat?
    /// Where the bottom row (the Add key) starts: keys above it and under the keyboard's top are in view.
    lazy var barTop: CGFloat? = keyboardElement("Add")?.minY

    /// True when the tap point of a key's frame is inside the keyboard: for a grid key, in the grid's area (the tree also holds keys
    /// scrolled out of it); the bars' keys (Next, Insert, the return key) sit under the grid's area.
    /// Where a grid key is tapped: low in the key, since the grid's top edge can cut a key's upper part (a top row that stays empty after
    /// a typed cutling), and above the bottom row, which can cut its lower part.
    func gridTapY(_ f: CGRect) -> CGFloat { min(f.maxY - 14, (barTop ?? .infinity) - 10) }

    func shows(_ f: CGRect, grid: Bool) -> Bool {
        guard let kb = keyboardFrame, f.midX > kb.minX, f.midX < kb.maxX else { return keyboardFrame == nil }
        if grid {
            let y = gridTapY(f)
            return y > (gridTop ?? kb.minY) + 4 && y > f.minY + 10 && y < (barTop ?? kb.maxY)
        }
        let y = f.minY + min(f.height / 2, 14)
        return y > kb.minY && y < kb.maxY
    }

    /// (On a phone the system keyboard's keys can stay in the tree behind Cutling's after the switch; with the system keyboard up
    /// Cutling's root is not in the tree.)
    var cutlingUp: Bool { keys != nil }
    /// A keyboard on the screen whose elements are missing from the tree: the shortcut bar and the empty input-view containers are all of it
    /// (70 nodes on the iPad, the same with Apple's keyboard up). The keyboard process runs and has laid out its keys; iOS does not hand them on.
    var keyboardWithoutElements: Bool {
        keys == nil && systemKeys == 0
            && nodes.contains { ($0.identifier == "inputView" || $0.identifier == "SystemInputAssistantView") && $0.frame.height > 0 && $0.frame.minY < size.height }
    }
    var keyLabels: [String] { keys?.map(\.label) ?? [] }

    func has(id: String) -> Bool { nodes.contains { $0.identifier == id } }
    /// The topmost element with the identifier: a navigation stack keeps the pages under the shown one in the tree, with the same
    /// identifiers (the Welcome page's Continue sits first), so the last in the tree is the one in front.
    func frame(id: String) -> CGRect? { nodes.last { $0.identifier == id && $0.frame.width > 0 }?.frame }
    func count(id: String) -> Int { nodes.filter { $0.identifier == id }.count }
    /// Every static text on screen, in tree order: which page of a guide is in front.
    var pageWords: String { nodes.filter { $0.elementType == .staticText && $0.frame.minY >= 0 && $0.frame.minY < size.height }.map(\.label).joined(separator: "|") }
    /// The topmost Continue takes a tap: a page that must be read to its end keeps it disabled until it has been scrolled to the bottom.
    var continueEnabled: Bool { nodes.last { $0.identifier == "continueButton" }?.isEnabled == true }
    func button(_ matches: (XCUIElementSnapshot) -> Bool) -> CGRect? {
        nodes.first { ($0.elementType == .button || $0.elementType == .menuItem) && matches($0) && $0.frame.width > 0 }?.frame
    }
    func button(label: String) -> CGRect? { button { $0.label == label } }

    /// A switch by its identifier: where to tap it (the control itself when the tree nests one) and what it reads.
    func switchState(id: String) -> (frame: CGRect, on: Bool)? {
        guard let row = nodes.first(where: { ($0.identifier == id || ($0.elementType == .switch && $0.label == id)) && $0.frame.width > 0 }) else { return nil }
        func control(_ node: XCUIElementSnapshot) -> XCUIElementSnapshot? {
            if node.elementType == .switch { return node }
            for child in node.children { if let found = control(child) { return found } }
            return nil
        }
        // The labelled switch spans its row; the control itself is at the row's trailing edge.
        let nested = control(row).flatMap { $0.frame.width < 100 ? $0 : nil }
        let frame = nested?.frame ?? CGRect(x: row.frame.maxX - 45, y: row.frame.midY, width: 0, height: 0)
        return (frame, ((nested ?? row).value as? String) == "1")
    }

    /// A labelled element of the keyboard's process, with its frame on screen. iOS 27 reports a keyboard's elements in the
    /// keyboard's own coordinates (its root reads 0,0); the first ancestor above that root with the root's size and a real
    /// origin is its host on screen, which gives the offset (as `cutlingKeys(in:)` does).
    func keyboardElement(_ label: String, inKeyboardProcess: Bool = false) -> CGRect? {
        var found: [CGRect] = []
        func find(_ node: XCUIElementSnapshot, _ ancestors: [XCUIElementSnapshot]) {
            if node.label == label, node.frame.width > 0 {
                var rootSize: CGSize?
                var offset = CGPoint.zero
                for ancestor in ancestors.reversed() {
                    if ancestor.frame.origin == .zero, ancestor.frame.size != size { rootSize = ancestor.frame.size; continue }
                    guard let known = rootSize else { continue }
                    if ancestor.frame.size.matches(known) { offset = ancestor.frame.origin }
                    break
                }
                if !inKeyboardProcess || rootSize != nil { found.append(node.frame.offsetBy(dx: offset.x, dy: offset.y)) }
            }
            for child in node.children { find(child, ancestors + [node]) }
        }
        find(tree, [])
        // The one on the screen: a keyboard slid below it can stay in the tree with the same labels.
        return found.first { $0.minY < size.height } ?? found.first
    }
}

@MainActor
final class KeyboardJourneyUITests: XCTestCase {
    private let env = ProcessInfo.processInfo.environment
    /// The fixture page of this job's own server (scripts/ui-test.sh passes its port as FIXTURE_PORT).
    private var fixturePage: String { env["LONG_INSERT_PAGE"] ?? "http://localhost:\(env["FIXTURE_PORT"] ?? "8765")/long-insert.html" }
    private var app = XCUIApplication()
    private var field: XCUIElement!
    /// What the test field reads while it is empty (its placeholder).
    private var emptyValue = ""
    private var started = Date()
    /// A tap on the globe goes back to the keyboard used last, Cutling when the field opened on it; false once a tap did not reach Cutling.
    private var globeTapSwitches = true
    /// The last key tap's place, for the message of a step that did not follow it.
    private var lastTap = ""
    /// Where the grid's first row starts at rest, read once the keyboard first shows.
    private var gridTop: CGFloat?

    private static let seed = ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-FILLIN_TEST", "-PROGRAMMABLE", "-SMARTFILL", "-KEYBOARD_JOURNEY",
                               "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES",
                               // The guide opens on its Try It page, and the app puts the clipboard text there (no typing and cutting).
                               "-OPEN_TRY_IT", "-CLIPBOARD_TEXT", "Gate 2207, then the lift to floor 4"]
    /// Every cutling of the journey seed in the grid's order, to tell the grid's keys from the bar's and to slide the right way.
    private static let names = ["Order shipped", "Today's rate", "Plan reply", "Courier link", "Parcel update", "Reply", "Stamp", "Order",
                                "Message", "Chat", "Rich", "Code", "Plain", "Legacy", "Hours", "Shopping", "Steps", "Long", "Shipped note",
                                "Thanks", "Lieferung", "Entrega", "Account number", "Snippet 1"]
    /// The Try It field's text: the memory seed's text at its full 10,000 characters.
    private static let longText: String = {
        let mixed = "Invoice 2026-118 for **Alex Chen**, see [terms](https://example.com/terms). "
            + "お振込みは月末までにお願いいたします。 Überweisung bis Monatsende 🙂 "
            + "func pay(_ amount: Int) -> Bool { amount > 0 } "
        return String(String(repeating: mixed, count: 10_000 / mixed.count + 1).prefix(10_000))
    }()

    nonisolated override func setUpWithError() throws {
        MainActor.assumeIsolated {
            continueAfterFailure = false
            dismissesSystemPrompts()
        }
    }

    // MARK: - Reading and waiting

    private func read(_ host: XCUIApplication? = nil) -> Screen {
        let host = host ?? app
        let tree = try! host.snapshot()
        let screen = Screen(tree, keys: cutlingKeys(in: host, tree: tree))
        screen.gridTop = gridTop
        return screen
    }

    /// Reads the screen until `ok` holds; nil when `timeout` seconds pass first. Each read is a snapshot, so the loop never idles.
    private func wait(_ host: XCUIApplication? = nil, timeout: TimeInterval = 15, answeringPastePrompts: Bool = false,
                      _ ok: (Screen) -> Bool) -> Screen? {
        let end = Date().addingTimeInterval(timeout)
        repeat {
            let screen = read(host)
            if ok(screen) { return screen }
            // The grid's one-time More options tip is a popover that hides the sheet under it from the tree: closed when it shows.
            if let close = screen.button({ $0.identifier == "xmark.circle.fill" }) { tap(at: close, host: host) }
            if answeringPastePrompts { answerPastePrompt(in: screen) }
        } while Date() < end
        return nil
    }

    @discardableResult
    private func until(_ what: String, host: XCUIApplication? = nil, timeout: TimeInterval = 15, answeringPastePrompts: Bool = false,
                       file: StaticString = #filePath, line: UInt = #line, _ ok: (Screen) -> Bool) -> Screen {
        if let screen = wait(host, timeout: timeout, answeringPastePrompts: answeringPastePrompts, ok) { return screen }
        let last = read(host)
        let controls = last.nodes.filter { [.button, .menuItem, .switch, .alert, .sheet].contains($0.elementType) }.prefix(40).map { "\($0.elementType.rawValue):\($0.identifier)|\($0.label)" }
        shot("fail")
        print("JOURNEY host chains: \(last.hostChains()) screen \(last.size)")
        XCTFail("Not reached in \(Int(timeout)) s: \(what) (last tap: \(lastTap); keys: \(last.keyLabels), field: \(fieldText(last) ?? "none"), controls: \(controls))", file: file, line: line)
        return last
    }

    /// An iOS paste prompt, in the app or in SpringBoard, answered when it shows.
    private func answerPastePrompt(in screen: Screen) {
        if let allow = screen.button(label: "Allow Paste") { tap(at: allow, host: app); return }
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        guard let tree = try? springboard.snapshot() else { return }
        let screen = Screen(tree, keys: nil)
        if let allow = screen.button(label: "Allow Paste") ?? screen.button(label: "Allow") { tap(at: allow, host: springboard) }
    }

    private func fieldText(_ screen: Screen) -> String? {
        let node = screen.nodes.first { $0.identifier == "keyboardTestField" && ($0.elementType == .textField || $0.elementType == .textView) }
            ?? screen.nodes.first { $0.label == "Long insert box" }
            ?? screen.nodes.first { $0.elementType == .textView }
        // A phone's keyboard can cover the field so the tree leaves it out: the element itself is then asked.
        guard let value = (node?.value as? String) ?? ((try? field?.snapshot())?.value as? String) else { return nil }
        return value == emptyValue || value == (node?.placeholderValue ?? (try? field?.snapshot())?.placeholderValue) ? "" : value
    }

    private func text(_ screen: Screen) -> String { fieldText(screen) ?? "" }

    private static func matches(_ label: String, _ name: String, prefix: Bool = false) -> Bool {
        label == name || label.hasPrefix(name + ",") || label.hasPrefix(name + "、") || label.hasSuffix(", " + name) || (prefix && label.hasPrefix(name))
    }

    private func hasKey(_ screen: Screen, _ name: String, prefix: Bool = false) -> Bool {
        screen.keys?.contains { Self.matches($0.label, name, prefix: prefix) } ?? false
    }

    // MARK: - Acting

    private func tap(at frame: CGRect, host: XCUIApplication? = nil, yOffset: CGFloat? = nil) {
        screenPoint(frame.midX, yOffset.map { frame.minY + min(frame.height / 2, $0) } ?? frame.midY, in: host ?? app).tap()
    }

    /// One slide of the grid across its viewport (the first row's top to the bottom row); `towardTop` shows what lies above.
    private func slide(_ screen: Screen, towardTop: Bool, host: XCUIApplication?) {
        guard let top = gridTop, let bar = screen.barTop, let x = screen.keys?.first?.frame.midX else { return }
        let high = top + 20, low = bar - 20
        guard low > high + 40 else { return }
        let host = host ?? app
        screenPoint(x, towardTop ? high : low, in: host).press(forDuration: 0.05, thenDragTo: screenPoint(x, towardTop ? low : high, in: host), withVelocity: .slow, thenHoldForDuration: 0.2)
    }

    /// A key's frame in view: read from the screen, and when it is not in view the grid slides toward it (the tree holds keys
    /// scrolled out of the grid, whose frames say which way; else toward where the seed puts it).
    private func frameOfKey(_ name: String, prefix: Bool = false, host: XCUIApplication? = nil) -> CGRect? {
        func isGrid(_ label: String) -> Bool { Self.names.contains { Self.matches(label, $0) } }
        func key(_ s: Screen) -> (label: String, frame: CGRect)? { s.keys?.first { Self.matches($0.label, name, prefix: prefix) } }
        // A keyboard iOS has slid down reads as not up (its host lies below the screen) and comes back within a few seconds: it is waited
        // for, and the field is tapped for it when it does not.
        if read(host).keys == nil, wait(host, timeout: 10, { $0.keys != nil }) == nil { _ = keyboardUp(host) }
        var screen = read(host)
        if let k = key(screen), screen.shows(k.frame, grid: isGrid(k.label)) { return k.frame }
        screen = read(host)  // a bar that is changing shows its new keys one read later
        if let k = key(screen), screen.shows(k.frame, grid: isGrid(k.label)) { return k.frame }
        let order = Self.names
        let target = order.firstIndex { Self.matches(name, $0, prefix: true) || name == $0 }
        func direction(_ s: Screen) -> Bool {  // true: the key lies above what shows, so the grid slides down
            if let k = key(s), let kb = s.keyboardFrame { return k.frame.minY < kb.minY }
            let shown = (s.keys ?? []).filter { s.shows($0.frame, grid: true) }.compactMap { k in order.firstIndex { Self.matches(k.label, $0) } }
            return target.map { t in shown.max().map { t < $0 } ?? false } ?? false
        }
        var above = direction(screen)
        for _ in 0..<2 {
            for _ in 0..<16 {
                slide(screen, towardTop: above, host: host)
                screen = read(host)
                if let k = key(screen), screen.shows(k.frame, grid: isGrid(k.label)) { return k.frame }
                if key(screen) != nil { above = direction(screen) }
            }
            above.toggle()
        }
        return nil
    }

    /// Taps a key (a grid key by its top, which shows even when the bottom row hides the rest; a bar's key in the middle), then waits
    /// for `then`. The tap's place is kept for the failure message of a step that did not follow.
    @discardableResult
    private func tap(_ name: String, prefix: Bool = false, host: XCUIApplication? = nil, timeout: TimeInterval = 15,
                     file: StaticString = #filePath, line: UInt = #line, then: ((Screen) -> Bool)? = nil) -> Screen? {
        let grid = Self.names.contains { Self.matches(name, $0) }
        var place = CGRect.zero
        var now = read(host)
        // A grid still moving (a Suggestions row sliding in after a typed cutling) is tapped once two reads agree on the key's place; a key
        // the move left under the bottom bar (Rich, after the grid grew) is brought into view again first.
        for _ in 0..<3 {
            guard let f = frameOfKey(name, prefix: prefix, host: host) else {
                let last = read(host)
                XCTFail("No \(name) key (keys: \((last.keys ?? []).map { "\($0.label.prefix(16))@\(Int($0.frame.minX)),\(Int($0.frame.minY))" }), keyboard \(String(describing: last.keyboardFrame)), grid top \(String(describing: gridTop)), bar \(String(describing: last.barTop)), hosts \(last.hostChains()))", file: file, line: line)
                return nil
            }
            place = f
            now = read(host)
            for _ in 0..<8 {
                guard let again = now.keys?.first(where: { Self.matches($0.label, name, prefix: prefix) })?.frame else { break }
                let moved = abs(again.minY - place.minY) > 0.5 || abs(again.minX - place.minX) > 0.5
                place = again
                if !moved { break }
                now = read(host)
            }
            if now.shows(place, grid: grid) { break }
        }
        let point = CGPoint(x: place.midX, y: grid ? now.gridTapY(place) : place.midY)
        lastTap = "\(name) at \(point) key frame \(place)"
        screenPoint(point.x, point.y, in: host ?? app).tap()
        guard let then else { return nil }
        return until("after \(name)", host: host, timeout: timeout, answeringPastePrompts: true, file: file, line: line, then)
    }

    /// A labelled element of the keyboard's process (the Add key, a menu line).
    @discardableResult
    private func tapKeyboardLabel(_ label: String, host: XCUIApplication? = nil, file: StaticString = #filePath, line: UInt = #line) -> Screen {
        var screen = until("\(label) on the keyboard", host: host, file: file, line: line) { $0.keyboardElement(label) != nil }
        // A menu springs open and takes no touch until it has settled (a tap on a line 0.6 s after the Add tap left the menu open in
        // one run of three, with the line's place unchanged for two reads): the line is tapped once its place has held for 0.5 s.
        var place = screen.keyboardElement(label)
        var heldSince = Date()
        let giveUp = Date().addingTimeInterval(4)
        while Date().timeIntervalSince(heldSince) < 0.5, Date() < giveUp {
            screen = read(host)
            let now = screen.keyboardElement(label)
            if now != place { place = now; heldSince = Date() }
        }
        if let f = screen.keyboardElement(label) {
            let raw = screen.nodes.first { $0.label == label && $0.frame.width > 0 }?.frame
            let add = (screen.keys?.first { $0.label == "Add" })?.frame
            let rawAdd = screen.nodes.first { $0.label == "Add" && $0.identifier == "CutlingKeyboardView" }?.frame
            lastTap = "\(label) corrected \(f) raw \(String(describing: raw)) Add corrected \(String(describing: add)) Add raw \(String(describing: rawAdd))"
            print("TAPLABEL \(lastTap)")
            // A menu line takes a press that lasts a moment: a quick tap on it left the menu open in some runs.
            screenPoint(f.midX, f.midY, in: host ?? app).press(forDuration: 0.15)
        }
        return screen
    }

    /// Types on the system keyboard. In the app it touches the keys, read from one snapshot: typeText arrives as hardware key events,
    /// and in some runs iOS then slid the keyboard away mid-word, which left the test tapping the field for it and moved the caret. A
    /// web page's box is typed with typeText. Letters and spaces only; `shifted` is whether the keyboard starts with shift on, and a
    /// capital is typed by touching shift first unless it is the first character of a keyboard that starts shifted.
    private func typeIn(_ screen: Screen, _ string: String, host: XCUIApplication? = nil, shifted: Bool = true) {
        if let host { return host.webViews.textViews.firstMatch.typeText(string) }
        let keys = screen.nodes.filter { $0.elementType == .key && $0.frame.width > 0 }
        func point(_ node: XCUIElementSnapshot?) -> XCUICoordinate? { node.map { screenPoint($0.frame.midX, $0.frame.midY, in: app) } }
        let shift = point(screen.nodes.first { ($0.elementType == .key || $0.elementType == .button) && $0.label.lowercased() == "shift" && $0.frame.width > 0 })
        for (index, character) in string.enumerated() {
            if character.isUppercase, !(index == 0 && shifted) { shift?.tap() }
            let label = character == " " ? "space" : String(character).lowercased()
            guard let key = point(keys.first { $0.label.lowercased() == label }) else { XCTFail("No \(label) key to type \(string)"); return }
            key.tap()
        }
    }

    // MARK: - Keyboards

    /// Makes sure a keyboard shows: a field that lost it (the setup guide closes it the first time Cutling reports Full Access)
    /// is tapped again.
    private func keyboardUp(_ host: XCUIApplication? = nil) -> Screen {
        var screen = read(host)
        var emptyLooks = 0
        for _ in 0..<6 where screen.keys == nil && screen.systemKeys == 0 {
            // The keyboard on screen with no elements in the tree for three looks in a row (12 s; a cold keyboard takes about 3 s to
            // show its elements) is iOS not exposing it, on the iPad in about one run in four: the app is started again, which gives
            // the keyboard a new connection. A person with VoiceOver would meet the same empty keyboard.
            emptyLooks = screen.keyboardWithoutElements ? emptyLooks + 1 : 0
            if host == nil, emptyLooks >= 3, emptyTreeRecoveries < 2 {
                emptyLooks = 0
                screen = recoverKeyboardWithoutElements()
                continue
            }
            // At the field's right end: a tap there leaves the caret after the typed text, where a tap in the middle puts it inside.
            if let f = screen.nodes.first(where: { $0.identifier == "keyboardTestField" })?.frame { tap(at: CGRect(x: f.maxX - 12, y: f.midY, width: 0, height: 0), host: host) }
            screen = wait(host, timeout: 6) { $0.keys != nil || $0.systemKeys > 0 } ?? read(host)
        }
        return screen
    }

    /// How many times this run started Cutling again because its keyboard showed without elements in the tree.
    private var emptyTreeRecoveries = 0

    /// The app is terminated and launched again with the journey's seed, and its Try It field focused. Says so in the log, with the
    /// screen, so a run that needed it is told from one that did not.
    private func recoverKeyboardWithoutElements() -> Screen {
        emptyTreeRecoveries += 1
        print("JOURNEY keyboard without elements in the tree at \(String(format: "%.0f", Date().timeIntervalSince(started))) s (iOS does not expose it): starting Cutling again, recovery \(emptyTreeRecoveries)")
        shot("empty-keyboard-tree-\(emptyTreeRecoveries)")
        // Is it Cutling's keyboard or every keyboard: a tap on the globe (bottom left of the keyboard, where the screenshots show it) goes
        // to the keyboard used last, Apple's, and its keys show in the tree or do not.
        if let screen = try? app.snapshot().frame.size {
            screenPoint(50, screen.height - 55, in: app).tap()
            let apple = wait(timeout: 8) { $0.systemKeys > 0 || $0.keys != nil }
            print("JOURNEY after the globe: Apple's keys in the tree \(apple?.systemKeys ?? 0), Cutling's keys \(apple?.keys != nil), still without elements \(read().keyboardWithoutElements)")
            shot("empty-keyboard-tree-globe-\(emptyTreeRecoveries)")
        }
        app.terminate()
        app.launch()
        openField()
        let screen = wait(timeout: 10) { $0.keys != nil || $0.systemKeys > 0 } ?? read()
        print("JOURNEY after starting again: keys \(screen.keys != nil) system keys \(screen.systemKeys) without elements \(screen.keyboardWithoutElements)")
        return screen
    }

    private func globe(_ screen: Screen) -> CGRect? {
        let names: Set<String> = ["next keyboard"]
        return screen.keys?.first { names.contains($0.label.lowercased()) }?.frame
            ?? screen.nodes.filter { names.contains($0.label.lowercased()) && $0.frame.midY > screen.size.height / 2 }.max { $0.frame.midY < $1.frame.midY }?.frame
    }

    /// The Cutling keyboard in the focused field: a tap on the globe once that has worked, else as a person does it: hold the globe
    /// and slide up its list to Cutling's row, one row higher on each try.
    private func toCutling(host: XCUIApplication? = nil) {
        var screen = keyboardUp(host)
        if screen.cutlingUp { return }
        if globeTapSwitches, let g = globe(screen) {
            tap(at: g, host: host)
            if wait(host, timeout: 6, { $0.cutlingUp }) != nil { return }
            globeTapSwitches = false
        }
        for row in 1...10 {
            screen = read(host)
            if screen.cutlingUp { return }  // a switch that landed late
            guard let g = globe(screen) else { break }
            let start = screenPoint(g.midX, g.midY, in: host ?? app)
            start.press(forDuration: 1.0, thenDragTo: start.withOffset(CGVector(dx: 70, dy: -44 * CGFloat(row))), withVelocity: .slow, thenHoldForDuration: 0.4)
            if wait(host, timeout: 3, { $0.cutlingUp }) != nil { globeTapSwitches = true; return }
        }
        let last = read(host)
        print("JOURNEY no Cutling keyboard: keys=\(String(describing: last.keys?.count)) systemKeys=\(last.systemKeys) globe=\(String(describing: globe(last))) keyboard=\(String(describing: last.keyboardFrame))")
        shot("fail-no-cutling-keyboard")
        // Where the keyboard's elements went: the lower half of this app's tree, and the same in SpringBoard's.
        for (name, tree) in [("app", last), ("springboard", read(XCUIApplication(bundleIdentifier: "com.apple.springboard")))] {
            let low = tree.nodes.filter { $0.frame.midY > tree.size.height / 2 }
            print("JOURNEY tree \(name): \(tree.nodes.count) nodes, \(low.count) in the lower half: \(low.prefix(30).map { "\($0.elementType.rawValue):\($0.identifier)|\($0.label)|\(Int($0.frame.minX)),\(Int($0.frame.minY)),\(Int($0.frame.width))x\(Int($0.frame.height))" })")
        }
        // The same app through a new proxy: tells a stale connection to the keyboard's old process from a keyboard that exposes nothing.
        let fresh = read(XCUIApplication(bundleIdentifier: "com.matsuokengo.Cutling"))
        print("JOURNEY fresh proxy: keys=\(String(describing: fresh.keys?.count)) nodes=\(fresh.nodes.count)")
        XCTFail("Cutling keyboard did not come up")
    }

    /// The system keyboard, by a tap on Cutling's globe. It goes to the next keyboard: the system one, or on an iPad Emoji first, which
    /// has no keys in the tree; a tap on that one goes on.
    private func toSystem(host: XCUIApplication? = nil) {
        var screen = keyboardUp(host)
        for _ in 0..<3 where screen.systemKeys == 0 || screen.keys != nil {
            guard let g = globe(screen) else { return XCTFail("No globe key (keys: \(screen.keyLabels))") }
            lastTap = "globe at \(g)"
            tap(at: g, host: host)
            // The switch is done when Cutling is gone: the system keyboard shows keys, Emoji shows none.
            screen = until("the next keyboard after the globe", host: host) { $0.keys == nil }
        }
        until("the system keyboard", host: host) { $0.systemKeys > 0 && $0.keys == nil }
    }

    /// Select All and Cut from the field's edit menu: the field is empty after, and the text is on the clipboard.
    private func cutAll(_ host: XCUIApplication? = nil) {
        field.press(forDuration: 1.0)
        let menu: (Screen) -> Bool = { $0.button(label: "Select All") != nil || $0.button(label: "Cut") != nil }
        // A long press on a field full of text can leave only the loupe's caret; another long press brings the menu, with
        // Select All on it while nothing is selected (a double tap would select a word, and its menu keeps Select All on a
        // later page).
        for _ in 0..<2 where wait(host, timeout: 4, answeringPastePrompts: false, menu) == nil { field.press(forDuration: 1.0) }
        var screen = until("the field's edit menu", host: host, menu)
        // Select All first whenever it is offered: the double tap's selection is one word, which Cut alone would take. A
        // narrow menu keeps it on its next page, behind the › arrow.
        for _ in 0..<2 where screen.button(label: "Select All") == nil {
            guard let more = screen.button({ ["Next Page", "Forward", "Show more items"].contains($0.label) || $0.identifier.lowercased().contains("forward") }) else { break }
            tap(at: more, host: host)
            screen = until("the edit menu's next page", host: host) { $0.button(label: "Select All") != nil || $0.button(label: "Cut") == nil }
        }
        if let all = screen.button(label: "Select All") {
            tap(at: all, host: host)
            screen = until("Cut in the edit menu", host: host) { $0.button(label: "Cut") != nil }
        }
        if let cut = screen.button(label: "Cut") { tap(at: cut, host: host) }
        until("the field cut empty", host: host) { self.text($0).isEmpty }
    }

    private func clearField() {
        if !text(read()).isEmpty { cutAll() }
    }

    // MARK: - Screens

    private func shot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = env["FORMAT_TEST_SHOTS"] { try? data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("kj_\(name).png")) }
    }

    /// Runs one step and prints how long it took, so a step that idles shows by name.
    private func step(_ name: String, _ body: () -> Void) {
        let begin = Date()
        body()
        print("JOURNEY step \(name): \(String(format: "%.1f", Date().timeIntervalSince(begin))) s (at \(String(format: "%.0f", Date().timeIntervalSince(started))) s)")
    }

    /// The setup guide's Try It field focused, from the grid or from the Keyboard sheet. Each decision reads the screen once.
    private func openField() {
        var screen = until("the grid's cards or the guide", timeout: 180) {
            $0.has(id: "cutlingCard") || $0.has(id: "continueButton") || $0.has(id: "keyboardSetupGuide") || $0.has(id: "keyboardTestField")
                || $0.has(id: "keyboardView")
        }
        if !screen.has(id: "continueButton") && !screen.has(id: "keyboardTestField") {
            if !screen.has(id: "keyboardSetupGuide"), let toolbar = screen.frame(id: "keyboardToolbarButton") { tap(at: toolbar) }
            // The Keyboard sheet's list builds its rows as they scroll into view: scrolled until the guide's row is there.
            screen = read()
            // The sheet can come back scrolled (after Open Cutling), and its list builds its rows as they scroll into view: the row is
            // tapped once it is clear of the sheet's top bar. The drags start on a row of the sheet (on an iPad it is a card, and a swipe
            // from the screen's middle can miss it); the first three go toward the top, the rest down through the list.
            func barBottom(_ s: Screen) -> CGFloat {
                s.nodes.filter { $0.elementType == .navigationBar && $0.frame.width > 0 }.map(\.frame.maxY).max() ?? s.size.height * 0.15
            }
            // Toward the top until the list stops moving (the Unlock rows above it can take more than three drags), then down.
            var upward = true, last = ""
            for attempt in 0..<12 where (screen.frame(id: "keyboardSetupGuide")?.minY ?? 0) < barBottom(screen) {
                let guide = screen.frame(id: "keyboardSetupGuide")
                print("JOURNEY guide row search \(attempt): row \(String(describing: guide)) bar \(barBottom(screen)) texts \(screen.nodes.filter { $0.elementType == .staticText && $0.frame.width > 0 }.prefix(8).map { "\($0.label)@\(Int($0.frame.minY))" })")
                // Slow drags below the bar, so the sheet itself does not follow the finger; down to bring the top in, up for what is below.
                let x = guide?.midX ?? screen.size.width / 2, from = barBottom(screen) + 150
                let texts = screen.nodes.filter { $0.elementType == .staticText && $0.frame.width > 0 }.prefix(4).map { "\($0.label)@\(Int($0.frame.minY))" }.joined()
                if texts == last { upward = false }
                last = texts
                let toward = guide != nil || upward ? CGFloat(150) : CGFloat(-150)
                screenPoint(x, from, in: app).press(forDuration: 0.05, thenDragTo: screenPoint(x, from + toward, in: app), withVelocity: .slow, thenHoldForDuration: 0.2)
                screen = read()
            }
            if let row = screen.frame(id: "keyboardSetupGuide") { tap(at: row) }
        }
        // The guide reopens on its last page: back to the Try It page, or forward from the Welcome page.
        var goingBack = true
        for _ in 0..<12 {
            screen = until("a page of the guide") { $0.has(id: "keyboardTestField") || $0.has(id: "continueButton") || $0.has(id: "BackButton") }
            if screen.has(id: "keyboardTestField") { break }
            if goingBack, let back = screen.frame(id: "BackButton") { tap(at: back); continue }
            goingBack = false
            if let next = screen.frame(id: "continueButton") { tap(at: next) }
        }
        field = keyboardTestField(in: app)
        screen = until("the test field") { $0.has(id: "keyboardTestField") }
        emptyValue = (screen.nodes.first { $0.identifier == "keyboardTestField" }?.value as? String) ?? ""
        for _ in 0..<3 {
            if let f = screen.frame(id: "keyboardTestField") { tap(at: f) }
            if let up = wait(timeout: 6, { $0.keys != nil || $0.systemKeys > 0 }) { screen = up; break }
        }
    }

    // MARK: - The journey

    func testKeyboardJourney() throws {
        started = Date()
        let today: String = {
            let f = DateFormatter()
            f.calendar = Calendar(identifier: .gregorian)
            f.dateFormat = "yyyy-MM-dd"
            return f.string(from: Date())
        }()
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        let long = Self.longText

        step("launch and the Try It field") {
            app = XCUIApplication()
            app.launchArguments += Self.seed
            app.launch()
            print("JOURNEY launched at \(String(format: "%.1f", Date().timeIntervalSince(started))) s")
            openField()
            shot("01-grid-and-field")
        }

        step("Cutling's keyboard") {
            toCutling()
        }

        step("the grid at rest") {
            let screen = read()
            let restKeys = (screen.keys ?? []).filter { key in Self.names.contains { Self.matches(key.label, $0) } }
            let top = restKeys.map(\.frame.minY).min() ?? 0
            gridTop = top
            let add = screen.keyboardElement("Add")
            XCTAssertNotNil(add, "No Add key")
            let bottom = (add?.minY ?? 0) - (isPad ? 8 : 6)
            let whole = restKeys.filter { $0.frame.minY >= top - 0.5 && $0.frame.maxY <= bottom + 0.5 }
            let columns = Set(restKeys.map { Int($0.frame.minX.rounded()) }).count
            print("JOURNEY whole=\(whole.count) columns=\(columns) top=\(top) bottom=\(bottom) keys=\(restKeys.count)")
            // Whole rows only, as many as Apple's height leaves room for: two on an iPhone on iOS 26 and later, three under
            // iOS 17's taller keyboard; three of the iPad's columns (15 on a 13-inch iPad).
            if isPad { XCTAssertEqual(whole.count, columns * 3, "Whole keys at rest: three rows of the iPad's columns") }
            else { XCTAssertTrue(whole.count >= 4 && whole.count % 2 == 0, "Whole keys at rest: whole rows of two, at least two rows (\(whole.count))") }
            // The next row peeks under the whole ones, so a person sees the grid goes on.
            let peeking = restKeys.filter { $0.frame.minY < bottom - 4 && $0.frame.maxY > bottom + 4 }
            XCTAssertFalse(peeking.isEmpty, "No row peeks under the whole ones")
            shot("02-rest")
        }

        step("the Add key's menu") {
            // While the menu is open the keyboard's keys leave the tree, so the strip above the first row of keys is read first.
            let resting = read()
            let firstRow = (resting.keys ?? []).filter { resting.shows($0.frame, grid: true) }.map(\.frame.minY).min() ?? 0
            tapKeyboardLabel("Add")
            let menu = until("the Add menu") { $0.keyboardElement("Add from Clipboard") != nil && $0.keyboardElement("Open Cutling") != nil }
            XCTAssertNil(menu.keyboardElement("Enable Full Access for Clipboard"), "Full Access line shown with Full Access on")
            shot("03-menu")
            // A tap outside the menu: below the cards on an iPad, on the grid's first row on an iPhone (the strip above it holds the system's Paste bar).
            let point = isPad ? CGVector(dx: menu.size.width / 2, dy: menu.size.height * 0.85) : CGVector(dx: menu.size.width / 2, dy: firstRow + 40)
            screenPoint(point.dx, point.dy, in: app).tap()
            let closed = until("the menu closed by a tap outside it") { $0.keyboardElement("Open Cutling") == nil && $0.cutlingUp }
            XCTAssertEqual(text(closed), "", "A tap outside the menu typed into the field")
        }

        step("Add from Clipboard") {
            tapKeyboardLabel("Add")
            tapKeyboardLabel("Add from Clipboard")
            let added = until("a Clip key after Add from Clipboard", answeringPastePrompts: true) { $0.keys?.contains { $0.label.hasPrefix("Clip:") } ?? false }
            XCTAssertEqual(text(added), "", "Add from Clipboard typed into the field")
            shot("04-after-add")
        }

        step("formats") {
            // Every tap types: a Formatted key types its text plain; a long press offers Copy, which copies and does not type.
            tap("Rich", then: { self.text($0) == "Bold and link" })
            tap("Code", then: { self.text($0) == "Bold and linkprint(\"a_b\")" })
            tap("Plain", then: { self.text($0) == "Bold and linkprint(\"a_b\") Hello" })
            shot("05-formats-typed")
            // Pressed where its taps land (the part of the key the grid shows), not at its middle, which a shorter grid can hold under its top edge.
            if let f = frameOfKey("Rich") { screenPoint(f.midX, read().gridTapY(f), in: app).press(forDuration: 1.2) }
            // An iPad's shortcut bar has a Copy of its own, in the app's tree; the key's menu line is the one in the keyboard's process.
            func copyLine(_ s: Screen) -> CGRect? { s.keyboardElement("Copy", inKeyboardProcess: true) }
            var menu = until("Copy on the long press") { copyLine($0) != nil }
            // The menu springs open and takes no touch until it has settled: Copy is tapped once its place has held for 0.5 s.
            var heldSince = Date()
            let giveUp = Date().addingTimeInterval(4)
            while Date().timeIntervalSince(heldSince) < 0.5, Date() < giveUp {
                let again = read()
                if copyLine(again) != copyLine(menu) { heldSince = Date() }
                menu = again
            }
            if let copy = copyLine(menu) {
                lastTap = "Copy menu line at \(copy), keyboard-process Copy nodes \(menu.nodes.filter { $0.label == "Copy" }.map { "\($0.elementType.rawValue):\($0.identifier):\($0.frame)" })"
                screenPoint(copy.midX, copy.midY, in: app).press(forDuration: 0.15)
            }
            let after = until("the copy menu closed") { copyLine($0) == nil }
            XCTAssertEqual(text(after), "Bold and linkprint(\"a_b\") Hello", "Copy should not type")
            // The styled keys further down, whose highlight, underline and lists meet a key's two-line cut.
            _ = frameOfKey("Hours")
            shot("06-formatted-keys")
        }

        step("programmable cutlings") {
            @MainActor func finish(_ expected: String) {
                let s = until("\(expected) typed or an Insert key") { self.text($0).contains(expected) || self.hasKey($0, "Insert", prefix: true) }
                if !text(s).contains(expected) { tap("Insert", prefix: true, then: { self.text($0).contains(expected) }) }
            }
            // A fresh latest value is typed at once.
            tap("Today's rate", then: { self.text($0).contains("USD 1 = Rp 16.245 right now.") })
            // One that reads a blank offers its old value on one key with its age.
            tap("Parcel update", then: { self.hasKey($0, "A-20517") })
            tap("A-20517", then: { s in s.keyLabels.contains { $0.hasPrefix("Delivered ·") } })
            shot("07-old-value")
            tap("Delivered ·", prefix: true, then: { self.text($0).contains("Order A-20517 is Delivered.") || self.hasKey($0, "Insert", prefix: true) })
            finish("Order A-20517 is Delivered.")
            // An If follows the choice.
            tap("Plan reply", then: { self.hasKey($0, "Pro") })
            tap("Pro", then: { self.text($0).contains("Plan Pro: support is included.") || self.hasKey($0, "Insert", prefix: true) })
            finish("Plan Pro: support is included.")
            // A lookup table asks for its key and types the row.
            tap("Courier link", then: { s in s.keyLabels.contains { $0.hasPrefix("JNE") } })
            tap("JNE", prefix: true, then: { self.text($0).contains("Track it at jne.co.id/track") || self.hasKey($0, "Insert", prefix: true) })
            finish("Track it at jne.co.id/track")
        }

        step("fill-ins") {
            clearField()
            // A stamp alone types at once; a name typed first fills the first blank.
            tap("Stamp", then: { self.text($0) == "Today: \(today)" })
            toSystem()
            typeIn(read(), " Sarah")
            toCutling()
            let panel = tap("Reply", then: { self.hasKey($0, "Next") })
            XCTAssertEqual(panel.map(text), "Today: \(today) Sarah", "Nothing is typed before the blanks are filled")
            shot("08-name-typed-first")
            tap("Next", then: { self.hasKey($0, "Pro") })
            shot("09-plan")
            tap("Pro", then: { self.text($0) == "Today: \(today) Hi Sarah, your Pro order ships \(today). Thanks!" })
            // Nothing typed first: Type with Your Keyboard, type the name there, come back.
            tap("Reply", then: { self.hasKey($0, "Sarah") && self.hasKey($0, "Type with Your Keyboard") })
            shot("10-saved-value")
            tap("Type with Your Keyboard", then: { $0.systemKeys > 0 })
            typeIn(read(), "Sam", shifted: false)
            toCutling()
            tap("Next", then: { self.hasKey($0, "Insert", prefix: true) })
            tap("Insert", prefix: true, then: {
                self.text($0) == "Today: \(today) Hi Sarah, your Pro order ships \(today). Hi Sam, your Basic order ships \(today). Thanks! Thanks!"
            })
            // The return key: Next on each blank, then the checkmark inserts. A long cutling's bar trims around a blank, never the blank.
            tap("Order", then: { self.hasKey($0, "Next") })
            shot("11-long-bar-first-blank")
            tap("Next", then: { self.hasKey($0, "Cancel") })
            shot("12-long-bar-second-blank")
            tap("Cancel", then: { !self.hasKey($0, "Cancel") })
            let before = text(read()).count
            tap("Reply", then: { self.hasKey($0, "Next") })
            tap("Next", then: { self.hasKey($0, "Insert", prefix: true) })
            tap("Insert", prefix: true, then: { self.text($0).count > before && self.text($0).contains("your Basic order ships") })
        }

        step("smart fill-ins") {
            // With nothing copied the Look key is absent; with a message copied it reads only on its tap.
            clearField()
            UIPasteboard.general.items = []
            let none = tap("Order shipped", then: { self.hasKey($0, "Next") })
            XCTAssertFalse(none.map { self.hasKey($0, "Look in Copied Text", prefix: true) } ?? true, "Look key with nothing copied: \(none?.keyLabels ?? [])")
            shot("13-nothing-copied")
            tap("Cancel", then: { !self.hasKey($0, "Cancel") })
            UIPasteboard.general.string = "Hi, this is Sari Wulandari. Where is my order A-20481? I need it by 4 December 2026."
            tap("Order shipped", then: { self.hasKey($0, "Look in Copied Text", prefix: true) })
            shot("14-look")
            tap("Look in Copied Text", prefix: true, then: { !self.hasKey($0, "Look in Copied Text", prefix: true) })
            let nameStep = read().keyLabels
            tap("Next", then: { $0.keys != nil && $0.keyLabels != nameStep })
            // Date blanks start with the clock's dates.
            let orderStep = read().keyLabels
            // On an iPhone, whose keyboard is Apple's height, two wide keys leave one row: two dates beside Paste (three or more on an iPad).
            let wantDates = isPad ? 3 : 2
            let dates = tap("Next", then: { s in s.keyLabels.filter { $0.contains("2026") }.count >= wantDates })
            shot("15-dates")
            XCTAssertGreaterThanOrEqual(dates?.keyLabels.filter { $0.contains("2026") }.count ?? 0, wantDates, "Fewer date keys than the room holds")
            tap("Cancel", then: { !self.hasKey($0, "Cancel") })
        }

        step("blank kinds") {
            // A blank labelled in German or Spanish is offered dates.
            clearField()
            let year = String(Calendar.current.component(.year, from: .now))
            tap("Lieferung", then: { s in s.keyLabels.filter { $0.contains(year) }.count >= (isPad ? 3 : 2) })
            shot("18-fill-de")
            tap("Cancel", then: { !self.hasKey($0, "Cancel") })
            tap("Entrega", then: { s in s.keyLabels.filter { $0.contains(year) }.count >= (isPad ? 3 : 2) })
            shot("19-fill-es")
            tap("Cancel", then: { !self.hasKey($0, "Cancel") })
        }

        step("10,000 characters in the app's field") {
            clearField()
            tap("Snippet 1")
            // The element's own value: a snapshot's value is cut short on a long text.
            var typed = ""
            let end = Date().addingTimeInterval(30)
            while typed.count < long.count, Date() < end { typed = (field.value as? String) ?? "" }
            XCTAssertEqual(typed.count, long.count, "The app's test field holds \(typed.count) characters")
            XCTAssertEqual(String(typed.suffix(60)), String(long.suffix(60)), "The app's test field ends differently")
        }

        step("the setup guide closes") {
            closeGuide()
        }

        step("another app's field: Safari") {
            let page = fixturePage
            let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
            safari.open(URL(string: page)!)
            XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 20), "Safari did not open")
            // Safari's first-run page can come first: its close button is tapped; the page's box has the label of the fixture's textarea.
            var box = read(safari)
            let boxEnd = Date().addingTimeInterval(40)
            // The box is tapped once its frame has stopped moving: on the phone Safari reports the box 62 pt above where it ends up
            // while the app is still coming forward, and a tap then is lost.
            var previous: CGRect?
            while Date() < boxEnd {
                let frame = box.nodes.first(where: { $0.label == "Long insert box" })?.frame
                if let frame, frame == previous { break }
                previous = frame
                if let close = box.button(label: "close") { tap(at: close, host: safari) }
                box = read(safari)
            }
            XCTAssertTrue(box.nodes.contains { $0.label == "Long insert box" }, "No text box on \(page)")
            if let f = box.nodes.first(where: { $0.label == "Long insert box" })?.frame {
                print("SAFARI box frame \(f) size \(box.size)")
                focusBox(f, in: safari)
            }
            var screen = until("a keyboard in Safari", host: safari, timeout: 20) { $0.keys != nil || $0.systemKeys > 0 }
            if screen.systemKeys == 0 { toSystem(host: safari) }
            safari.webViews.textViews.firstMatch.typeText("Sarah")
            toCutling(host: safari)
            // The fill-in, as the app's field takes it.
            tap("Reply", host: safari, then: { self.hasKey($0, "Next") })
            shot("20-safari-panel")
            tap("Next", host: safari, then: { self.hasKey($0, "Pro") })
            screen = tap("Pro", host: safari, then: { self.text($0).contains("Hi Sarah, your Pro order ships") && self.text($0).contains("Thanks!") }) ?? screen
            // Open Cutling, from another app's field, brings Cutling to the front.
            openCutlingFromKeyboard(in: safari)
            shot("21-cutling-opened")
            // Back to Safari's box for the long text.
            safari.activate()
            var back = until("Safari's box again", host: safari, timeout: 20) { $0.nodes.contains { $0.label == "Long insert box" } }
            if let f = back.nodes.first(where: { $0.label == "Long insert box" })?.frame { tap(at: f, host: safari) }
            // iOS may bring its own keyboard back after Cutling opened from another app's field; the globe goes to Cutling.
            back = until("a keyboard in Safari again", host: safari) { $0.cutlingUp || $0.systemKeys > 0 }
            if !back.cutlingUp { toCutling(host: safari); back = until("Cutling's keyboard in Safari again", host: safari) { $0.cutlingUp } }
            screen = back
            // The long text arrives whole in a web page's box.
            let before = text(screen).count
            tap("Snippet 1", host: safari)
            var typed = ""
            let boxElement = safari.webViews.textViews["Long insert box"].firstMatch
            let typingEnd = Date().addingTimeInterval(30)
            while typed.count - before < long.count, Date() < typingEnd { typed = (boxElement.value as? String) ?? "" }
            XCTAssertTrue((long.count...(long.count + 1)).contains(typed.count - before), "Safari's text box gained \(typed.count - before) characters")
            // The tap on the box after coming back put the cursor at the end, so the long text ends the box.
            XCTAssertEqual(String(typed.suffix(60)), String(long.suffix(60)), "Safari's text box ends differently")
        }

        step("the editor shows each format") {
            app.activate()
            var grid = until("the grid with its cards", timeout: 20) { $0.has(id: "cutlingCard") && !$0.has(id: "keyboardView") }
            if let notNow = grid.button(label: "Not Now") { tap(at: notNow) }
            for name in ["Rich", "Code"] {
                // A card in the grid: the grid is scrolled until it shows (25 cards, the first rows only fit the page).
                func cardFrame(_ s: Screen) -> CGRect? { s.nodes.first { $0.identifier == "cutlingCard" && ($0.label == name || $0.label.hasPrefix(name + ",")) && $0.frame.width > 0 }?.frame }
                grid = read()
                // A card not on screen may sit above where the last editor left the grid: down through it first, then back up.
                for attempt in 0..<14 where cardFrame(grid) == nil || cardFrame(grid)!.maxY > grid.size.height * 0.9 || cardFrame(grid)!.minY < grid.size.height * 0.12 {
                    if let f = cardFrame(grid) { f.maxY > grid.size.height * 0.9 ? app.swipeUp() : app.swipeDown() }
                    else { attempt < 7 ? app.swipeUp() : app.swipeDown() }
                    grid = read()
                }
                guard let card = cardFrame(grid) else { XCTFail("No \(name) card"); return }
                screenPoint(card.midX, card.midY, in: app).press(forDuration: 1.6)
                let menu = until("\(name)'s card menu") { $0.button { $0.identifier == "editButton" || $0.label == "Edit" } != nil }
                if let edit = menu.button({ $0.identifier == "editButton" || $0.label == "Edit" }) { tap(at: edit) }
                let wanted = name == "Rich" ? "Formatted" : "Code"
                let detail = until("\(name)'s editor with its format chip") { $0.has(id: "detailView") && $0.button { $0.label.hasPrefix(wanted) } != nil }
                if name == "Rich", let chip = detail.button({ $0.label.hasPrefix(wanted) }) {
                    tap(at: chip)
                    // The chip's menu lists the formats as buttons.
                    let menu = until("the chip's menu") { $0.button(label: "Plain Text") != nil }
                    shot("22-editor-chip-menu")
                    screenPoint(menu.size.width / 2, menu.size.height * 0.1, in: app).tap()
                    until("the chip's menu closed") { $0.button(label: "Plain Text") == nil }
                }
                // Back until the grid's cards show: on iOS 17 the editor's id left the tree while its page still stood (a
                // back tap made as the chip's menu closed), and the walk went on scrolling the editor for the next card.
                for _ in 0..<3 {
                    let editor = read()
                    if editor.has(id: "cutlingCard"), !editor.has(id: "detailView") { break }
                    if let back = editor.frame(id: "BackButton") { tap(at: back) }
                    else if let first = editor.nodes.first(where: { $0.elementType == .navigationBar })?.children.first(where: { $0.elementType == .button })?.frame { tap(at: first) }
                    if wait(timeout: 4, { $0.has(id: "cutlingCard") && !$0.has(id: "detailView") }) != nil { break }
                }
                until("\(name)'s editor closed") { !$0.has(id: "detailView") && $0.has(id: "cutlingCard") }
            }
        }

        step("word suggestions") {
            setDebugSwitches(["suggestByKeywordsSwitch": true])
            toCutling()
            // A cutling ranks first for the words before the cursor, and a pick teaches the next ranking.
            clearField()
            toSystem()
            typeIn(read(), "Has the parcel left the warehouse ")
            toCutling()
            let warehouse = until("Shipped note first after 'warehouse '") { $0.keyLabels.first?.hasPrefix("Shipped note") == true }
            shot("16-warehouse")
            _ = warehouse
            clearField()
            toSystem()
            typeIn(read(), "sorry your parcel is late ")
            toCutling()
            tap("Thanks", then: { self.text($0).contains("Thank you so much") })
            clearField()
            toSystem()
            typeIn(read(), "late ")
            toCutling()
            until("Thanks first after 'late '") { $0.keyLabels.first?.hasPrefix("Thanks") == true }
            shot("17-late-learned")
        }

        step("fill-ins off in the running app") {
            setDebugSwitches(["debugFillInsOff": true, "suggestByKeywordsSwitch": false])
            toCutling()
            clearField()
            // The switch off: braces are typed as written.
            tap("Stamp", then: { self.text($0) == "Today: {date:yyyy-MM-dd}" })
            tap("Reply", then: {
                self.text($0) == "Today: {date:yyyy-MM-dd} Hi {Name}, your {Plan: Basic | Pro} order ships {date:yyyy-MM-dd}.{cursor} Thanks!"
            })
            shot("23-switch-off")
        }

        step("the free limit reached in the running app") {
            setDebugSwitches(["debugFillInsOff": false, "debugFreeLimit": true])
            toCutling()
            shot("24-rest-free-limit")
            tapKeyboardLabel("Add")
            tapKeyboardLabel("Add from Clipboard")
            let handOff = until("the hand-off at the free limit", answeringPastePrompts: true) { $0.has(id: "keyboardUnlockBar") || $0.nodes.contains { $0.label.hasPrefix("5 of 5 free") } }
            print("HANDOFF nodes \(handOff.nodes.filter { $0.label.hasPrefix("5 of 5") || $0.identifier == "keyboardUnlockBar" }.map { "\($0.elementType.rawValue):\($0.identifier)|\($0.label)" })")
            XCTAssertTrue(handOff.has(id: "keyboardUnlockBar"), "The hand-off bar has no identifier")
            shot("25-hand-off")
            setDebugSwitches(["debugFreeLimit": false])
            toCutling()
        }

        step("Full Access off, the last step") {
            turnFullAccessOff()
            // iOS ends the app and its keyboard when the switch changes (tccd: "Terminating com.matsuokengo.Cutling because access to the
            // kTCCServiceKeyboardNetwork service changed"), so Cutling opens on its library and the field is opened again from there.
            app.activate()
            openField()
            toCutling()
            shot("26-rest-no-full-access")
            // The keys leave the tree while the menu is open: the grid's first row is read before it.
            let rest = read()
            let firstRow = (rest.keys ?? []).filter { rest.shows($0.frame, grid: true) }.map(\.frame.minY).min() ?? 0
            tapKeyboardLabel("Add")
            let menu = until("the menu without Full Access") { $0.keyboardElement("Enable Full Access for Clipboard") != nil && $0.keyboardElement("Open Cutling") != nil }
            XCTAssertNil(menu.keyboardElement("Add from Clipboard"), "Add from Clipboard shown without Full Access")
            shot("27-menu-no-full-access")
            // The same place as the full-access menu's outside tap: below the cards on an iPad, on the grid's first row on an iPhone.
            screenPoint(menu.size.width / 2, isPad ? menu.size.height * 0.85 : firstRow + 40, in: app).tap()
            until("the menu closed") { $0.keyboardElement("Open Cutling") == nil && $0.cutlingUp }
            // An image tap shows the Full Access line; a typed cutling clears it and the top row closes, so the cards move up (the
            // owner's choice over keeping an empty place; Account number's text has no words, so no Suggestions row moves the grid).
            let lined = tap("Chat", then: { $0.keyboardElement("Enable Full Access for Clipboard") != nil }) ?? read()
            shot("28-full-access-line")
            let gridTopWithLine = (lined.keys ?? []).filter { lined.shows($0.frame, grid: true) }.map(\.frame.minY).min() ?? 0
            guard let account = frameOfKey("Account number") else { return XCTFail("No Account number key") }
            // The key is tapped low in it, above the bottom row, which covers its lower part.
            let typed = tap("Account number", then: { $0.keyboardElement("Enable Full Access for Clipboard") == nil && self.text($0).hasSuffix("8830021765") }) ?? read()
            // The grid shortens under the line and keeps its scroll, so the card moves up by the row's height when it closes (48 pt on
            // an iPhone 18 Pro Max), not back to its place before the Chat tap scrolled the grid.
            // The grid takes the line's place: its first row stands higher. (A grid scrolled to its end keeps its end in view, so
            // the card tapped may stay where it was while the rows above it come into view.)
            _ = account
            // Read once the row's spring (0.35 s) has settled: the line leaves first and the grid then rises into its place.
            _ = typed
            sleep(1)
            let settled = read()
            // A card stands in the band the line held: a whole row, or (a grid scrolled to its end keeps its end in view) a row
            // that peeks under the top fade.
            let band = CGRect(x: 0, y: gridTopWithLine - 40, width: settled.size.width, height: 30)
            XCTAssertTrue((settled.keys ?? []).contains { $0.frame.intersects(band) }, "The cards did not take the line's place once it cleared")
            shot("29-after-typing")
            // Without Full Access Open Cutling still opens the app: the keyboard asks the system, and a refusal would leave the menu open.
            let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
            // Safari comes back with its box still focused but no keyboard (the Full Access switch restarted the keyboards while the page
            // was in the background), and a tap on a focused box brings nothing: the page is opened again, so the box takes focus afresh.
            safari.open(URL(string: fixturePage)!)
            var page = until("Safari's box", host: safari, timeout: 20) { $0.nodes.contains { $0.label == "Long insert box" } }
            var boxPlace: CGRect?
            while let frame = page.nodes.first(where: { $0.label == "Long insert box" })?.frame, frame != boxPlace {
                boxPlace = frame
                page = read(safari)
            }
            if let f = boxPlace { focusBox(f, in: safari) }
            until("a keyboard in Safari without Full Access", host: safari, timeout: 20) { $0.keys != nil || $0.systemKeys > 0 }
            toCutling(host: safari)
            openCutlingFromKeyboard(in: safari)
            shot("30-opened-no-full-access")
        }
        print("JOURNEY total \(String(format: "%.0f", Date().timeIntervalSince(started))) s")
    }

    /// A tap on Safari's box that gives it focus: a tap on the box is sometimes lost (the page shows its box and no keyboard comes, seen
    /// in the last step), so it is tapped again when no keyboard shows within 8 s, up to three times.
    private func focusBox(_ frame: CGRect, in safari: XCUIApplication) {
        for _ in 0..<3 {
            tap(at: frame, host: safari)
            if wait(safari, timeout: 8, { $0.keys != nil || $0.systemKeys > 0 }) != nil { return }
        }
    }

    /// The Add key's menu, then Open Cutling: Cutling comes to the front (an iOS confirmation, when it asks, is answered with Open).
    private func openCutlingFromKeyboard(in host: XCUIApplication) {
        tapKeyboardLabel("Add", host: host)
        tapKeyboardLabel("Open Cutling", host: host)
        let end = Date().addingTimeInterval(20)
        while app.state != .runningForeground, Date() < end {
            if let tree = try? host.snapshot(), let open = Screen(tree, keys: nil).button(label: "Open") { tap(at: open, host: host) }
        }
        if app.state != .runningForeground { shot("fail-open-cutling") }
        XCTAssertEqual(app.state, .runningForeground, "Open Cutling did not bring Cutling to the front")
    }

    // MARK: - Switches and iOS Settings

    /// Closes the setup guide by its Continue on each page, once each, and leaves the sheet it was opened from. A page that must be read
    /// to its end (What You Can Do) keeps its Continue disabled until it is scrolled to the bottom, so that page is scrolled until the
    /// button is enabled. A page is reached when the stack of Continue buttons has one more (the last page's Continue closes the guide).
    private func closeGuide() {
            // Switch to Cutling shows Skip instead of Continue while its field holds no typed cutling: Skip goes on as Continue does.
            let opened = read()
            if opened.count(id: "continueButton") == 0, let skip = opened.frame(id: "skipButton") { tap(at: skip) }
            // Continue is tapped where it has come to rest under the keyboard (the sheet moves up with it).
            var pages = until("the guide's Continue", timeout: 20) { $0.count(id: "continueButton") > 0 }.count(id: "continueButton")
            while pages > 0 {
                var s = read()
                for _ in 0..<10 where !s.continueEnabled && s.count(id: "continueButton") > 0 {
                    app.swipeUp(velocity: .fast)
                    s = read()
                }
                var rest = s.frame(id: "continueButton")
                for _ in 0..<8 {
                    let again = read().frame(id: "continueButton")
                    if again == rest { break }
                    rest = again
                }
                guard let next = rest else { break }
                print("GUIDE continue buttons \(s.nodes.filter { $0.identifier == "continueButton" }.map { "\($0.frame) enabled=\($0.isEnabled)" }) tapped \(next)")
                // A new page: the stack's Continue buttons change in number, or (when the keyboard goes down with the page, and
                // the push never shows two at once) the page's words change.
                let words = s.pageWords
                tap(at: next)
                pages = until("the guide's next page or its end") { $0.count(id: "continueButton") != pages || $0.pageWords != words }.count(id: "continueButton")
            }
    }

    /// The Keyboard page's debug switches (Fill-In Suggestions), set in the running app: the setup guide and the keyboard close,
    /// the page opens from the Keyboard sheet, and the guide's Try It field comes back.
    private func setDebugSwitches(_ wanted: [String: Bool]) {
        // The sheet is longer since the unlock rows joined it, so the way to the link takes more slides.
        for _ in 0..<24 {
            let s = read()
            if s.has(id: "fillInSuggestionsSettings") || wanted.keys.contains(where: { s.switchState(id: $0) != nil }) { break }
            print("SETTINGS-NAV keys \(s.keys != nil) system \(s.systemKeys) continue \(s.count(id: "continueButton")) link \(String(describing: s.frame(id: "fillInSuggestionsLink"))) keyboardView \(s.has(id: "keyboardView")) toolbar \(String(describing: s.frame(id: "keyboardToolbarButton"))) size \(s.size)")
            if s.count(id: "continueButton") > 0 || s.has(id: "skipButton") { closeGuide(); continue }
            // A slide that ends on the sheet's Unlock Cutling row opens the unlock sheet: it is closed and the way goes on.
            if s.has(id: "unlockButton"), let close = s.nodes.last(where: { $0.elementType == .button && $0.label == "Close" && $0.frame.width > 0 })?.frame { tap(at: close); continue }
            if s.keys != nil || s.systemKeys > 0 { tap(at: CGRect(x: s.size.width / 2, y: s.size.height * 0.15, width: 0, height: 0)); continue }
            if let link = s.frame(id: "fillInSuggestionsLink") {
                // The row is tapped once it is clear of the sheet's top bar; while the list has it scrolled under the bar, the list is
                // dragged down (slowly, so the sheet itself does not follow the finger).
                let barBottom = s.nodes.filter { $0.elementType == .navigationBar && $0.frame.width > 0 }.map(\.frame.maxY).max() ?? s.size.height * 0.15
                if link.minY >= barBottom { tap(at: link); continue }
                let x = link.midX, from = barBottom + 150
                screenPoint(x, from, in: app).press(forDuration: 0.05, thenDragTo: screenPoint(x, from + 150, in: app), withVelocity: .slow, thenHoldForDuration: 0.2)
                continue
            }
            // The page's list builds its rows as they scroll into view: the link is below until it appears.
            if s.has(id: "keyboardView") { app.swipeUp(); continue }
            if let toolbar = s.frame(id: "keyboardToolbarButton") { tap(at: toolbar) }
        }
        for (id, on) in wanted {
            let state = visibleSwitch(id)
            if state.on != on {
                tap(at: state.frame)
                // On the iPad's sheet a tap at the row's middle can land on its label: the switch sits at the trailing edge.
                if wait(timeout: 4, { $0.switchState(id: id)?.on == on }) == nil {
                    tap(at: CGRect(x: state.frame.maxX - 40, y: state.frame.midY - 10, width: 20, height: 20))
                }
                until("\(id) \(on ? "on" : "off")") { $0.switchState(id: id)?.on == on }
            }
        }
        let page = read()
        if let back = page.frame(id: "BackButton") ?? page.nodes.first(where: { $0.elementType == .navigationBar })?.children.first(where: { $0.elementType == .button })?.frame {
            tap(at: back)
        }
        // The sheet by its own form, wherever its list stands: its rows leave the tree out of view, and the link can lie above or below.
        let again = wait(timeout: 10, { $0.has(id: "keyboardView") && !$0.has(id: "fillInSuggestionsSettings") })
        XCTAssertNotNil(again, "Not back on the Keyboard sheet")
        openField()
    }

    /// A switch of the Fill-In Suggestions page in view, the page scrolled to it.
    private func visibleSwitch(_ id: String) -> (frame: CGRect, on: Bool) {
        for _ in 0..<8 {
            let s = read()
            guard let state = s.switchState(id: id) else { app.swipeUp(); continue }
            if state.frame.midY > s.size.height * 0.12 && state.frame.midY < s.size.height * 0.95 { return state }
            if state.frame.midY >= s.size.height * 0.95 { app.swipeUp() } else { app.swipeDown() }
        }
        shot("fail-switch")
        let seen = read().nodes.filter { $0.elementType == .switch || $0.identifier.hasPrefix("debug") }.map { "\($0.elementType.rawValue):\($0.identifier)|\($0.label)|\($0.frame)" }
        XCTFail("The \(id) switch did not come into view (switches: \(seen))")
        return (.zero, false)
    }

    /// Allow Full Access off for Cutling's keyboard in iOS Settings (General, Keyboard, Keyboards, Cutling). Settings is left running.
    private func turnFullAccessOff() {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.activate()
        func row(_ s: Screen, _ matches: (String) -> Bool) -> CGRect? {
            // The lowest match: a page's title can carry the same words as the row that leads to it (Keyboards).
            s.nodes.filter { $0.elementType == .staticText && matches($0.label) && $0.frame.width > 0 }.max { $0.frame.minY < $1.frame.minY }?.frame
        }
        for _ in 0..<20 {
            let s = read(settings)
            print("SETTINGS-APP \(s.nodes.filter { $0.elementType == .staticText || $0.elementType == .switch }.map { "\($0.label)@\(Int($0.frame.minX)),\(Int($0.frame.minY))" })")
            let shown = Set(s.nodes.filter { $0.elementType == .staticText }.map(\.label))
            func go(_ frame: CGRect) {
                tap(at: frame, host: settings)
                // The next page, not the old one still leaving: the screen's words change.
                _ = wait(settings, timeout: 5) { next in Set(next.nodes.filter { $0.elementType == .staticText }.map(\.label)) != shown }
            }
            if let access = s.nodes.first(where: { $0.elementType == .switch && $0.label.localizedCaseInsensitiveContains("Allow Full Access") }) {
                let control = access.children.first { $0.elementType == .switch } ?? access
                if (control.value as? String) != "0" {
                    // The page is still sliding in when its switch first shows (a tap then left the switch on): tapped once its place has held for 0.5 s.
                    func place(_ s: Screen) -> CGRect? {
                        s.nodes.first { $0.elementType == .switch && $0.label.localizedCaseInsensitiveContains("Allow Full Access") }
                            .map { ($0.children.first { $0.elementType == .switch } ?? $0).frame }
                    }
                    var heldSince = Date(), last = place(s)
                    let giveUp = Date().addingTimeInterval(4)
                    while Date().timeIntervalSince(heldSince) < 0.5, Date() < giveUp {
                        let now = place(read(settings))
                        if now != last { last = now; heldSince = Date() }
                    }
                    tap(at: last ?? control.frame, host: settings)
                    until("Allow Full Access off", host: settings) { screen in
                        screen.nodes.first { $0.elementType == .switch && $0.label.localizedCaseInsensitiveContains("Allow Full Access") }
                            .map { ($0.children.first { $0.elementType == .switch } ?? $0).value as? String == "0" } ?? false
                    }
                }
                return
            }
            if let cutling = row(s, { $0.localizedCaseInsensitiveContains("Cutling") }), s.has(id: "AddNewKeyboard") || row(s, { $0 == "Add New Keyboard…" }) != nil {
                go(cutling)
            } else if let keyboards = row(s, { $0 == "Keyboards" }) {
                go(keyboards)
            } else if let keyboard = row(s, { $0 == "Keyboard" }) {
                go(keyboard)
            } else if let general = row(s, { $0 == "General" }) {
                go(general)
            } else if let back = s.nodes.first(where: { $0.elementType == .navigationBar })?.children.first(where: { $0.elementType == .button })?.frame {
                go(back)
            }
        }
        shot("fail-settings")
        XCTFail("Allow Full Access not reached in Settings")
    }
}
