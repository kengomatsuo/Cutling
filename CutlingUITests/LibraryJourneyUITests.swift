//
//  LibraryJourneyUITests.swift
//  CutlingUITests
//
//  The grid and its cards in one running app: one launch with the library seed (`-SNAPSHOT_MODE -PROMO_MODE -LIBRARY_JOURNEY`, the
//  promo set of eleven cutlings plus enough more that the grid scrolls on an iPad), then the features in the order a person meets
//  them, each asserted where it happens: the grid at rest in light and dark, the text sizes, a copy, the card's menu, the editor
//  round trip, pinning, drag (three places, across a row, a flick, in place, cancel, edge scroll, to the search field), search and
//  its block on reordering, Select (the two-finger slide, the tip, delete) and Recently Deleted. Light and dark and the text size
//  switch in the running app (the device's appearance; a Darwin notification the debug app listens for, JourneyHooks.swift).
//  Its last step is the only relaunch: the order a drag saved can only be read from a store loaded again, and the walkthrough
//  only starts on a launch with it unseen.
//  It replaces GridStatesUITests, GridDragUITests (the Shortcuts reference tiles and the idle probe went with it), GridLayoutUITests,
//  PinningUITests, TutorialGridUITests and the grid tests of StressUITests. Screenshots go to $FORMAT_TEST_SHOTS as lj_<name>.png.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

@MainActor
final class LibraryJourneyUITests: JourneyCase {
    override var shotPrefix: String { "lj" }
    /// The cards the grid shows at rest, in reading order.
    private var restNames: [String] = []

    /// `-debugFreeLimit NO`: the keyboard journey's debug switch lives in the app's own defaults, and a journey that stops
    /// before switching it off left the next walk a free copy at its limit, where the walkthrough rightly never starts.
    private static let common = ["-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-UnlockAsPastBuyer", "-hasCompletedSetup", "YES",
                                 "-debugFreeLimit", "NO"]
    private static let seed = ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en", "-LIBRARY_JOURNEY", "-SHOW_ALL_TIPS",
                               "-hasSeenInteractiveTutorial", "YES"] + common

    /// In Select mode the drag-to-select tip stays where it is: closing it would move the cards under the slide.
    override func obstacle(_ page: Page) -> CGRect? { selectClose(page) != nil ? nil : super.obstacle(page) }

    // MARK: Places

    private func selectClose(_ page: Page) -> CGRect? {
        page.button { ($0.identifier == "xmark" || $0.label == "Close" || $0.label == "Cancel") && $0.frame.minY < 160 && $0.identifier != "xmark.circle.fill" }
    }

    /// A phone's search closed. While it is open the title and the toolbar are gone and an X stands at the right end of the field's row (not in
    /// the accessibility tree), so the X is tapped by its place, 0.926 of the width along the field's row, until the toolbar is back. An iPad's
    /// toolbar never leaves, so nothing is tapped there.
    private func closeSearch() {
        for _ in 0..<3 {
            let page = read()
            if page.button(label: "More options") != nil { break }
            guard let field = page.searchField else { continue }
            point(page.size.width * 0.926, field.midY).tap()
            if wait(timeout: 4, { $0.button(label: "More options") != nil }) != nil { break }
        }
        until("the search closed") { $0.button(label: "More options") != nil && !$0.cards.isEmpty }
    }

    private func moveToPlace(_ names: [String], from: Int, to: Int) -> [String] {
        var moved = names
        moved.insert(moved.remove(at: from), at: to)
        return moved
    }

    // MARK: Acting

    private func tapMore() {
        // The More tip's popover takes the first tap as its dismissal (a wait closes it); the toolbar's buttons move while a search closes.
        tapWhenStill("the More options button") { page in self.obstacle(page) == nil ? page.button(label: "More options") : nil }
    }

    private func openMenu(onCard index: Int) -> Page {
        // Pressed only once the last menu's closing has settled: a press while it still fades is not taken by the card.
        _ = settled()
        let page = until("card \(index) to hold") { $0.cards.count > index }
        press(page.cards[index].frame, 1.2)
        menuSide = page.cards[index].frame.midX
        if let menu = wait(timeout: 4, { $0.button(label: "Duplicate") != nil }) { return menu }
        note("card \(index)'s menu did not open on the first press; pressing again")
        press(page.cards[index].frame, 1.2)
        return until("the card's menu") { $0.button(label: "Duplicate") != nil }
    }

    /// A tap on the dimmed page, at the edge on the side away from where the menu opened, closes a menu without touching a line of it.
    private func tapOutside(awayFrom x: CGFloat? = nil) {
        let size = read().size
        let right = x.map { $0 < size.width / 2 } ?? false
        point(size.width * (right ? 0.97 : 0.03), size.height * 0.5).tap()
    }

    private var menuSide: CGFloat = 0

    private func closeMenu() {
        tapOutside(awayFrom: menuSide)
        until("the card's menu closed") { $0.button(label: "Duplicate") == nil }
    }

    private func menuAction(_ name: String, onCard index: Int) {
        _ = openMenu(onCard: index)
        tapMenuLine(name)
        until("the menu closed after \(name)") { $0.button(label: "Duplicate") == nil }
    }

    /// The grid back at its top: flicked down until another flick shows the same cards.
    private func toTop() {
        var previous = settled().names
        for _ in 0..<8 {
            app.swipeDown(velocity: .fast)
            let now = settled().names
            if now == previous { return }
            previous = now
        }
        XCTFail("The grid did not come to rest at its top")
    }

    /// A card dragged to another card's place; waits for the grid to take the order that follows, or to come to rest unchanged.
    private func dragCard(_ from: Int, to place: (Page) -> CGPoint, expecting expected: ([String]) -> [String], velocity: XCUIGestureVelocity = .slow,
                          hold: TimeInterval = 1.0, relative: Bool = false, what: String, file: StaticString = #filePath, line: UInt = #line) {
        let page = read()
        let before = page.names
        XCTAssertGreaterThan(before.count, from, "Too few cards for \(what)", file: file, line: line)
        drag(from: page.cards[from].frame, to: place(page), velocity: velocity, hold: hold)
        let want = expected(before)
        if want == before {
            // Settled: the order read again after the drop is the order before it, or it is still moving and read again.
            // (Under a keyboard the grid shows other cards after a drop: the cards seen both times are compared in their order.)
            func same(_ a: [String], _ b: [String]) -> Bool {
                relative ? a.filter(b.contains) == b.filter(a.contains) && a.first == b.first : a == b
            }
            var after = settled()
            // A hold that never leaves the card opens its menu: closed, and the order read from the grid under it.
            if after.button(label: "Duplicate") != nil { closeMenu(); after = settled() }
            if !same(after.names, before) { after = until("\(what): the order unchanged", timeout: 6, file: file, line: line) { same($0.names, before) } }
            XCTAssertTrue(same(after.names, before), "\(what): the order changed: \(after.names) after \(before)", file: file, line: line)
        } else {
            until("\(what): \(want.prefix(6))", timeout: 8, file: file, line: line) { $0.names == want }
        }
    }

    private func centre(_ index: Int) -> (Page) -> CGPoint {
        { page in CGPoint(x: page.cards[index].frame.midX, y: page.cards[index].frame.midY) }
    }

    /// The search field tapped until the keyboard is up (a tip's popover or a grid still settling takes the first tap).
    private func focusSearch() {
        for _ in 0..<3 {
            var page = read()
            if let close = obstacle(page) { tap(close); page = read() }
            if page.nodes.contains(where: { $0.elementType == .keyboard && $0.frame.height > 0 && $0.frame.minY < page.size.height }) { return }
            page = until("the search field") { $0.searchField != nil }
            tap(page.searchField!)
            if wait(timeout: 4, { page in page.nodes.contains { $0.elementType == .keyboard && $0.frame.height > 0 && $0.frame.minY < page.size.height } }) != nil { return }
        }
        // (An iPad's keyboard is not always in the tree; typeText fails by itself when the field has no focus.)
    }

    private func typeInSearch(_ text: String) {
        app.typeText(text)
    }

    // MARK: The journey

    func testLibraryJourney() throws {
        started = Date()
        var order: [String] = []

        step("launch and the grid at rest") {
            app = XCUIApplication()
            app.launchArguments += Self.seed
            app.launch()
            // iOS 17 hides the grid from the accessibility tree while a tip's popover shows: the launch tip is closed first.
            let tipClose = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
            if tipClose.waitForExistence(timeout: 8), app.otherElements["TipView"].exists || app.descendants(matching: .any)["TipView"].exists { tipClose.tap() }
            let page = until("the seeded cards", timeout: 90) { $0.cards.count >= 6 && $0.searchField != nil }
            restNames = page.names
            XCTAssertFalse(page.hasText("Pinned"), "A Pinned header shows with nothing pinned")
            XCTAssertEqual(page.overlaps, [], "Cards overlap at rest")
            XCTAssertEqual(Set(page.names).count, page.names.count, "A card shows twice")
            shot("01-rest-light")
        }

        step("light and dark in the running app") {
            setLook(dark: true)
            let page = read()
            XCTAssertEqual(page.overlaps, [], "Cards overlap in dark")
            shot("02-rest-dark")
            setLook(dark: false)
        }

        step("text sizes in the running app") {
            @MainActor func post(_ size: String) {
                CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                                     CFNotificationName("com.matsuokengo.Cutling.test.textSize.\(size)" as CFString), nil, nil, true)
            }
            @MainActor func switchTo(_ size: String, _ label: String) {
                let before = read().layoutSignature
                post(size)
                let page = until("the grid laid out at \(label)") { $0.layoutSignature != before && !$0.cards.isEmpty }
                _ = page
                toTop()
                XCTAssertEqual(read().overlaps, [], "Cards overlap at \(label)")
            }
            switchTo("accessibilityL", "AX-L")
            shot("03-ax-l")
            app.swipeUp()
            XCTAssertEqual(settled().overlaps, [], "Cards overlap at AX-L scrolled")
            toTop()
            switchTo("accessibilityXXXL", "AX5")
            shot("04-ax5-light")
            setLook(dark: true)
            XCTAssertEqual(read().overlaps, [], "Cards overlap at AX5 in dark")
            shot("05-ax5-dark")
            setLook(dark: false)
            app.swipeUp()
            XCTAssertEqual(settled().overlaps, [], "Cards overlap at AX5 scrolled")
            toTop()
            switchTo("default", "the default size")
            until("the grid back at its rest layout") { $0.names == self.restNames }
        }

        step("the Copy button copies") {
            let page = settled()
            let first = page.cards[0]
            guard let copy = page.copyButton(of: first) else { return XCTFail("No Copy button on the first card") }
            tap(copy)
            let after = read()
            XCTAssertEqual(after.names, page.names, "A tap changed the grid")
            shot("06-copied")
        }

        step("a held card opens its menu and moves nothing") {
            // The copy's confirmation covers the card's name for a moment.
            let before = until("the copy's confirmation gone", timeout: 20) { $0.names == self.restNames }.names
            let menu = openMenu(onCard: 2)
            for line in ["Duplicate", "Pin", "Delete"] { XCTAssertNotNil(menu.button(label: line), "No \(line) in the card's menu") }
            XCTAssertNotNil(menu.button(id: "editButton") ?? menu.button(label: "Edit"), "No Edit in the card's menu")
            shot("07-menu")
            closeMenu()
            XCTAssertEqual(settled().names, before, "A hold changed the order")
        }

        step("the More menu") {
            tapMore()
            until("the More menu") { $0.button(label: "Select Cutlings") != nil && $0.button(label: "Recently Deleted") != nil }
            shot("08-more-menu")
            tapOutside()
            until("the More menu closed") { $0.button(label: "Select Cutlings") == nil }
        }

        step("scrolled, the title collapses") {
            let top = read().cards[0].frame.minY
            app.swipeUp()
            let page = settled()
            XCTAssertNotEqual(page.cards.first?.frame.minY, top, "The grid did not scroll")
            shot("09-scrolled")
            toTop()
        }

        step("the editor round trip keeps the grid where it was") {
            app.swipeUp()
            let page = settled()
            let before = page.cards
            // A tap on the first card clear of the bars opens its editor (a scrolled grid has cards half under the title).
            guard let card = page.cards.first(where: { $0.frame.minY > 130 && $0.frame.maxY < page.size.height - 130 }) else { return XCTFail("No card clear of the bars") }
            tap(CGRect(x: card.frame.midX, y: card.frame.minY + card.frame.height * 0.7, width: 0, height: 0))
            until("the editor", timeout: 20) { $0.has(id: "detailView") }
            shot("10-editor")
            let editor = until("the editor's back button") { $0.backButton != nil }
            tap(editor.backButton!)
            until("the grid after the editor", timeout: 20) { !$0.has(id: "detailView") && $0.cards.count >= before.count }
            let after = settled().cards
            XCTAssertEqual(after.map(\.label), before.map(\.label), "The grid shows other cards after the editor")
            for (a, b) in zip(before, after) {
                XCTAssertLessThanOrEqual(abs(a.frame.minY - b.frame.minY), 1, "The grid moved while the editor was open: \(a.label) \(a.frame) then \(b.frame)")
                XCTAssertLessThanOrEqual(abs(a.frame.minX - b.frame.minX), 1, "The grid moved sideways while the editor was open: \(a.label)")
            }
            toTop()
        }

        step("pinning") {
            menuAction("Pin", onCard: 2)
            var page = until("a Pinned header after Pin") { $0.hasText("Pinned") }
            let firstPinned = page.names[0]
            shot("11-pinned-one")
            menuAction("Pin", onCard: 5)
            page = until("a fold button with two pinned") { $0.button(label: "Hide Pinned") != nil }
            let pinned = Array(page.names.prefix(2))
            shot("12-pinned-two")
            tap(page.button(label: "Hide Pinned")!)
            page = until("the folded group") { $0.button(label: "Show Pinned") != nil && !pinned.contains(where: $0.names.contains) }
            shot("13-pinned-folded")
            tap(page.button(label: "Show Pinned")!)
            until("the group open again") { $0.button(label: "Hide Pinned") != nil && Array($0.names.prefix(2)) == pinned }
            // The first pinned card is the first card under the header: unpin it, then the second goes back too.
            menuAction("Unpin", onCard: 0)
            until("one unpinned") { $0.hasText("Pinned") && $0.names[0] != firstPinned }
            menuAction("Unpin", onCard: 0)
            until("the Pinned header gone after the last Unpin") { !$0.hasText("Pinned") }
            shot("14-unpinned")
        }

        step("a pinned card trades places only with pinned cards") {
            menuAction("Pin", onCard: 2)
            until("one pinned") { $0.hasText("Pinned") }
            shot("15-pinned-before-drag")
            dragCard(0, to: centre(3), expecting: { $0 }, what: "a pinned card dropped on an unpinned one")
            menuAction("Unpin", onCard: 0)
            until("unpinned again") { !$0.hasText("Pinned") }
        }

        step("drag three places") {
            dragCard(0, to: centre(3), expecting: { self.moveToPlace($0, from: 0, to: 3) }, what: "the card three places along")
            shot("16-dragged")
        }

        step("drag across a row") {
            dragCard(0, to: centre(1), expecting: { self.moveToPlace($0, from: 0, to: 1) }, what: "the card trading places with its neighbour")
        }

        step("a flick lands like a drag") {
            dragCard(0, to: centre(5), expecting: { self.moveToPlace($0, from: 0, to: 5) }, velocity: .fast, hold: 0.3, what: "the flicked card five places along")
        }

        step("let go in place moves nothing") {
            dragCard(2, to: { page in
                let f = page.cards[2].frame
                return CGPoint(x: f.minX + f.width * 0.55, y: f.minY + f.height * 0.55)
            }, expecting: { $0 }, hold: 0.5, what: "a release in place")
        }

        step("a drag let go off the grid moves nothing") {
            dragCard(3, to: { CGPoint(x: $0.size.width / 2, y: $0.size.height * 0.02) }, expecting: { $0 }, what: "a drag let go over the title")
            shot("17-cancelled")
        }

        step("a drag let go on the search field moves nothing") {
            let page = read()
            let before = page.names
            let field = page.searchField ?? .zero
            drag(from: page.cards[0].frame, to: CGPoint(x: field.midX, y: field.midY))
            // The search field takes the card's text as any text field takes a dropped text (the grid's own drop refuses it, the field's does not).
            var after = until("the grid or the search field after the drop") { !$0.cards.isEmpty || $0.button(label: "Clear text") != nil }
            if let clear = after.button(label: "Clear text") {
                note("the search field took the dropped card's text")
                tap(clear)
                after = until("the cards back after clearing") { !$0.cards.isEmpty }
                closeSearch()
            }
            // (Once the search closes the grid shows another number of rows: the cards seen both times are compared.)
            let now = settled().names
            XCTAssertEqual(Array(now.prefix(before.count)), Array(before.prefix(now.count)), "A drag let go on the search field changed the order")
        }

        step("held at the bottom edge the grid scrolls") {
            let page = read()
            // The first card wholly on screen: a card cut by the top edge would be held where there is no card.
            let card = page.cards.first { $0.frame.minY >= 0 } ?? page.cards[0]
            let firstName = card.label, firstY = card.frame.minY
            // The edge zone is a fixed distance from the bottom: 0.9 of an iPhone is 96 pt away, of an iPad 136 pt, outside it.
            // On a phone the search field sits at the bottom: a drop on it would type the card's text, so the hold stays above it.
            var edge = page.size.height - 60
            if let field = page.searchField, field.minY > page.size.height / 2 { edge = min(edge, field.minY - 6) }
            drag(from: card.frame, to: CGPoint(x: page.size.width / 2, y: edge), hold: 4.0)
            let after = settled()
            XCTAssertNotEqual(after.cards.first { $0.label == firstName }?.frame.minY, firstY, "Held at the bottom edge the grid did not scroll")
            shot("18-edge-scroll")
            toTop()
        }

        step("search, and no reorder while it is typed") {
            let page = read()
            focusSearch()
            typeInSearch("e")
            let results = until("search results for e") { $0.cards.count >= 3 && $0.names != page.names }
            shot("19-search")
            let found = results.names
            dragCard(0, to: centre(2), expecting: { $0 }, relative: true, what: "a drag while searching")
            _ = found
            typeInSearch("zzzzzz")
            until("a search with no results") { $0.cards.isEmpty }
            shot("20-search-none")
            // The field rides up as the keyboard rises: the X is tapped once it has stopped moving, not where it first stood.
            tapWhenStill("the search's Clear text") { $0.button(label: "Clear text") }
            until("the cards back after clearing the search") { $0.cards.count >= 3 }
            closeSearch()
        }

        var deleted: [String] = []
        var withTip: CGFloat = 0
        step("Select: the two-finger slide, the tip, tap and delete") {
            tapMore()
            tapMenuLine("Select Cutlings")
            var page = until("Select mode") { self.selectClose($0) != nil && $0.button(label: "Select Cutlings") == nil }
            shot("21-select-empty")
            // The drag-to-select tip stands above the cards while Select is on (the forced tip stays through the slide).
            page = until("the drag-to-select tip") { page in page.nodes.contains { $0.label.contains("Drag to select") } }
            withTip = page.cards[0].frame.minY
            shot("22-select-tip")
            let cards = page.cards
            let first = cards[0].frame, last = cards[min(5, cards.count - 1)].frame
            let synthesized = TwoFingerSlide.slide(from: CGPoint(x: first.midX, y: first.midY - 20), to: CGPoint(x: last.midX, y: last.midY - 20))
            XCTAssertTrue(synthesized, "The two-finger slide could not be synthesized")
            page = until("three or more cards selected by the slide") { $0.cards.filter(\.selected).count >= 3 }
            shot("23-select-slide")
            note("slide selected \(page.cards.enumerated().filter { $0.element.selected }.map(\.offset))")
            // A tap on a selected card deselects it; the rest by tap too, down to none.
            for _ in 0..<12 {
                guard let chosen = read().cards.first(where: \.selected) else { break }
                let count = read().cards.filter(\.selected).count
                tap(chosen.frame)
                until("a card deselected by a tap") { $0.cards.filter(\.selected).count < count }
            }
            page = read()
            XCTAssertEqual(page.cards.filter(\.selected).count, 0, "Cards stay selected")
            let one = page.cards[1], three = page.cards[3]
            deleted = [one.label, three.label]
            tap(one.frame)
            until("card 1 selected") { $0.cards.count > 1 && $0.cards[1].selected }
            tap(three.frame)
            page = until("cards 1 and 3 selected") { $0.cards.count > 3 && $0.cards[3].selected }
            shot("24-select-two")
            let trash = page.button { ($0.identifier.contains("trash") || $0.label.lowercased().contains("delete") || $0.label.lowercased().contains("trash")) && $0.frame.midY > page.size.height * 0.7 }
            guard let trash else { return XCTFail("No trash button in Select mode") }
            tap(trash)
            page = until("the delete confirmation") { $0.button { $0.label == "Delete" && $0.frame != trash } != nil }
            shot("25-delete-confirm")
            tap(page.button { $0.label == "Delete" && $0.frame != trash }!)
            let ended = until("the two selected cards gone and Select ended", timeout: 20) {
                !$0.names.contains(deleted[0]) && !$0.names.contains(deleted[1]) && $0.button(label: "More options") != nil
            }
            XCTAssertLessThan(ended.cards[0].frame.minY, withTip, "The cards keep a gap where the tip was after Select ended")
        }

        step("Recently Deleted holds them") {
            tapMore()
            tapMenuLine("Recently Deleted")
            let page = until("the two deleted cutlings in Recently Deleted", timeout: 20) { page in
                deleted.allSatisfy { name in page.nodes.contains { $0.label == name || $0.label.hasPrefix(name + ",") } }
            }
            shot("26-recently-deleted")
            _ = page
            let way = until("a way back from Recently Deleted") { $0.backButton != nil || $0.button(label: "Done") != nil || $0.button(label: "Close") != nil }
            tap(way.backButton ?? way.button(label: "Done") ?? way.button(label: "Close")!)
            until("the grid after Recently Deleted") { $0.button(label: "More options") != nil && !$0.cards.isEmpty }
        }

        step("the states again in dark") {
            setLook(dark: true)
            toTop()
            shot("27-dark-rest")
            _ = openMenu(onCard: 2)
            shot("28-dark-menu")
            closeMenu()
            menuAction("Pin", onCard: 2)
            until("pinned") { $0.hasText("Pinned") }
            shot("29-dark-pinned")
            menuAction("Unpin", onCard: 0)
            until("unpinned") { !$0.hasText("Pinned") }
            tapMore()
            tapMenuLine("Select Cutlings")
            until("Select mode") { self.selectClose($0) != nil }
            // The drag-to-select tip arrives above the cards and pushes them down: the cards are read once it stands.
            until("the drag-to-select tip") { page in page.nodes.contains { $0.label.contains("Drag to select") } }
            let cards = settled().cards
            tap(cards[1].frame)
            // The grid can move under the first selection (the tip leaving): the second card is read again once the first is selected.
            let one = until("card 1 selected") { $0.cards.count > 1 && $0.cards[1].selected }
            tap(one.cards[4].frame)
            until("two selected") { $0.cards.filter(\.selected).count == 2 }
            shot("30-dark-select-two")
            if let close = selectClose(read()) { tap(close) }
            until("Select ended") { $0.button(label: "More options") != nil }
            focusSearch()
            typeInSearch("e")
            until("search results") { !$0.cards.isEmpty }
            shot("31-dark-search")
            typeInSearch("zzzzzz")
            until("no results") { $0.cards.isEmpty }
            shot("32-dark-search-none")
            // The field rides up as the keyboard rises: the X is tapped once it has stopped moving, not where it first stood.
            tapWhenStill("the search's Clear text") { $0.button(label: "Clear text") }
            closeSearch()
            setLook(dark: false)
            order = settled().names
        }

        // The store is read from disk again, and the walkthrough starts: neither can happen in a running app.
        step("relaunch: the order survived, and the walkthrough's grid steps") {
            app.terminate()
            app = XCUIApplication()
            app.launchArguments += ["-UITEST", "-RESET_TIPS", "-hasSeenInteractiveTutorial", "NO"] + Self.common
            app.launch()
            let page = until("the grid after the relaunch", timeout: 60) { $0.cards.count >= 6 }
            XCTAssertEqual(Array(page.names.prefix(order.count)), Array(order.prefix(page.names.count)), "The order did not survive a relaunch")
            @MainActor func next() {
                tapWhenStill("the walkthrough's Next") { page in
                    page.button { $0.identifier == "tutorialNext" || ($0.label == "Next" && $0.identifier.isEmpty) }
                }
            }
            next()
            tapWhenStill("the + on the add step") { $0.button(label: "Add cutling") }
            until("the new cutling's editor", timeout: 20) { $0.has(id: "detailView") || $0.nodes.contains { $0.elementType == .textField } }
            app.typeText("Thanks")
            until("the name typed") { page in page.nodes.contains { $0.elementType == .textField && ($0.value as? String) == "Thanks" } }
            tapWalkthroughNextAboveKeyboard(in: app)
            until("the text step", timeout: 20) { page in page.nodes.contains { $0.label.contains("As you type") } }
            shot("33-tutorial-text-step")
        }
    }
}
