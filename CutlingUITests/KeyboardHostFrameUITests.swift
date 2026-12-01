//
//  KeyboardHostFrameUITests.swift
//  CutlingUITests
//
//  `cutlingKeys(from:)` places the keyboard's keys, which iOS 27 reports in the keyboard's own coordinates, by the host element
//  above them. These tests give it trees shaped as the Safari step of KeyboardJourneyUITests read them on the iPhone 17 Pro Max
//  (host chains from the failed runs t1796080777588-49a0, t1796080777675-a645 and t1796082281227-133d). No app launches.
//
//  Copyright (c) 2026 Kenneth Johannes Fang. All rights reserved.
//

import XCTest

/// An accessibility snapshot made by hand: the properties the keyboard helpers read, and the children.
private final class FakeSnapshot: NSObject, XCUIElementSnapshot {
    let identifier: String
    let frame: CGRect
    let value: Any? = nil
    let title = ""
    let label: String
    let elementType: XCUIElement.ElementType
    let isEnabled = true
    let horizontalSizeClass = XCUIElement.SizeClass.unspecified
    let verticalSizeClass = XCUIElement.SizeClass.unspecified
    let placeholderValue: String? = nil
    let isSelected = false
    let hasFocus = false
    let children: [any XCUIElementSnapshot]
    var dictionaryRepresentation: [XCUIElement.AttributeName: Any] { [:] }

    init(_ type: XCUIElement.ElementType = .other, id: String = "", label: String = "", _ frame: CGRect, children: [FakeSnapshot] = []) {
        elementType = type
        identifier = id
        self.label = label
        self.frame = frame
        self.children = children
    }
}

final class KeyboardHostFrameUITests: XCTestCase {

    private let screen = CGRect(x: 0, y: 0, width: 440, height: 956)

    /// The Cutling keyboard under Safari's keyboard container the way the journey's tree shows it: `container` holds the host (the same size as
    /// the root, which reads 0,0 and repeats down eight levels), and the Reply key sits 145 pt down in the root's own coordinates.
    private func safariTree(container: CGRect, host: CGRect) -> FakeSnapshot {
        let size = CGSize(width: 440, height: 272)
        let reply = FakeSnapshot(.button, id: "CutlingKeyboardView", label: "Reply", CGRect(x: 223, y: 145, width: 210.67, height: 64))
        let add = FakeSnapshot(.button, id: "CutlingKeyboardView", label: "Add", CGRect(x: 6, y: 220, width: 52, height: 45))
        var inner = FakeSnapshot(.other, CGRect(origin: .zero, size: size), children: [reply, add])
        for _ in 0..<7 { inner = FakeSnapshot(.other, CGRect(origin: .zero, size: size), children: [inner]) }
        let hostView = FakeSnapshot(.other, CGRect(origin: host.origin, size: size), children: [inner])
        let hostParent = FakeSnapshot(.other, CGRect(origin: host.origin, size: size), children: [hostView])
        let box = FakeSnapshot(.other, container, children: [hostParent])
        return FakeSnapshot(.application, screen, children: [FakeSnapshot(.window, screen, children: [FakeSnapshot(.other, screen, children: [box])])])
    }

    /// The keyboard at rest: the keys are placed by the host, which lies on the screen.
    @MainActor
    func testKeysAreOffsetByTheHostWhileTheKeyboardRests() {
        let tree = safariTree(container: CGRect(x: 0, y: 592, width: 440, height: 364), host: CGRect(x: 0, y: 609, width: 440, height: 272))
        let reply = cutlingKeys(from: tree)?.first { $0.label == "Reply" }?.frame
        XCTAssertEqual(reply, CGRect(x: 223, y: 754, width: 210.67, height: 64))
    }

    /// iOS slid the keyboard down after the hardware key events of typeText and brought it back a moment later; the elements stayed
    /// in the tree, with the host below the screen's bottom edge. The Reply key then came out at y=1118 and the tap at y=1168 went
    /// nowhere, so a keyboard in that place does not count as up.
    @MainActor
    func testKeyboardSlidBelowTheScreenReadsAsNotUp() {
        let tree = safariTree(container: CGRect(x: 0, y: 856, width: 440, height: 389), host: CGRect(x: 0, y: 973, width: 440, height: 272))
        XCTAssertNil(cutlingKeys(from: tree), "keys of a keyboard below the screen: \(String(describing: cutlingKeys(from: tree)?.map(\.frame)))")
    }

    /// The iPad runs t1796082997207-4e38 and t1796082997289-ca9a read only the shortcut bar and empty input-view containers while the
    /// Cutling keyboard was on the screen: that is a keyboard without elements, and what the journey starts Cutling again for.
    @MainActor
    func testKeyboardWithOnlyEmptyContainersIsWithoutElements() {
        let pad = CGRect(x: 0, y: 0, width: 1024, height: 1366)
        let bar = FakeSnapshot(.other, id: "SystemInputAssistantView", CGRect(x: 0, y: 963, width: 1024, height: 55))
        let input = FakeSnapshot(.other, id: "inputView", CGRect(x: 0, y: 980, width: 1024, height: 386))
        let tree = FakeSnapshot(.application, pad, children: [FakeSnapshot(.window, pad, children: [bar, input])])
        XCTAssertTrue(Screen(tree, keys: nil).keyboardWithoutElements)
        XCTAssertFalse(Screen(tree, keys: [("Add", CGRect(x: 0, y: 1200, width: 90, height: 60))]).keyboardWithoutElements)
        let noKeyboard = FakeSnapshot(.application, pad, children: [FakeSnapshot(.window, pad)])
        XCTAssertFalse(Screen(noKeyboard, keys: nil).keyboardWithoutElements, "no keyboard on screen is not an empty one")
    }
}
