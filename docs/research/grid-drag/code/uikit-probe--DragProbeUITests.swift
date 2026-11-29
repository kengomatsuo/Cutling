import XCTest

final class DragProbeUITests: XCTestCase {
    private func mark(_ s: String) { print("MARK \(Date().timeIntervalSince1970) \(s)") }
    @MainActor private func run(_ mode: Int) {
        let app = XCUIApplication()
        app.launchArguments += ["-DRAGPROBE", "YES", "-PROBEMODE", "\(mode)"]
        app.launch(); sleep(3)
        let cards = app.staticTexts.matching(identifier: "cutlingCard").allElementsBoundByIndex
            .filter { $0.frame.minY > 0 }.sorted { ($0.frame.minY.rounded(), $0.frame.minX) < ($1.frame.minY.rounded(), $1.frame.minX) }
        XCTAssertGreaterThanOrEqual(cards.count, 4, "no probe cards")
        let from = cards[0].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let to = cards[3].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        mark("press")
        from.press(forDuration: 0.6, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 2.0)
        mark("released")
        sleep(1)
    }
    @MainActor func testProbe1() { run(1) }
    @MainActor func testProbe2() { run(2) }
    @MainActor func testProbe3() { run(3) }
}

final class UIKitDragUITests: XCTestCase {
    @MainActor private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-SNAPSHOT_MODE", "-PROMO_MODE", "-PROMO_LANG", "en", "-DRAGUIKIT", "YES",
                                "-lastWhatsNewSeen", WhatsNewSkip.releaseID, "-hasCompletedSetup", "YES", "-hasSeenInteractiveTutorial", "YES"]
        app.launch()
        XCTAssertTrue(app.descendants(matching: .any)["cutlingCard"].firstMatch.waitForExistence(timeout: 30))
        sleep(2)
        return app
    }
    @MainActor private func cards(_ app: XCUIApplication) -> [XCUIElement] {
        app.staticTexts.matching(identifier: "cutlingCard").allElementsBoundByIndex
            .filter { $0.frame.minY > 0 && $0.frame.minX >= 0 }
            .sorted { ($0.frame.minY.rounded(), $0.frame.minX) < ($1.frame.minY.rounded(), $1.frame.minX) }
    }
    @MainActor func testUIKitDrag() {
        let app = launch()
        let c = cards(app)
        let before = c.prefix(6).map(\.label)
        print("MARK \(Date().timeIntervalSince1970) press")
        c[0].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.6, thenDragTo: c[3].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), withVelocity: .slow, thenHoldForDuration: 2.0)
        print("MARK \(Date().timeIntervalSince1970) released")
        sleep(1)
        let after = cards(app).prefix(6).map(\.label)
        print("ORDER before \(before) after \(after)")
    }
    @MainActor func testUIKitHoldMenu() {
        let app = launch()
        cards(app)[1].press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["Duplicate"].firstMatch.waitForExistence(timeout: 5), "No menu after a hold")
    }
}
