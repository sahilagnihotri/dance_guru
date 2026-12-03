import XCTest

final class PracticeUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testDeniedMicOffersBuiltInRhythm() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        app.launchArguments = ["-ui-testing"]
        app.launch()

        app.buttons["role.leader"].tap()
        app.tabBars.buttons["Practice"].tap()
        app.buttons["practice.listen"].tap()

        // The system asks for the microphone; refuse it.
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let deny = springboard.alerts.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Don'")).firstMatch
        XCTAssertTrue(deny.waitForExistence(timeout: 10), "the microphone permission alert appears")
        deny.tap()

        XCTAssertTrue(app.staticTexts["practice.micDenied"].waitForExistence(timeout: 5),
                      "a refused microphone is explained, not a blank screen")
        XCTAssertFalse(app.buttons["practice.listen"].exists, "listening is not offered again while refused")
        app.buttons["practice.useBuiltIn"].tap()

        let tempo = app.staticTexts["practice.tempo"]
        XCTAssertTrue(tempo.waitForExistence(timeout: 5))
        XCTAssertEqual(tempo.label, "120 BPM", "tango's built-in rhythm starts at 120 BPM")

        // The rhythm drives the figures: the count moves on by itself.
        let count = app.staticTexts["practice.count"]
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        let first = count.label
        let moved = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", first), object: count)
        XCTAssertEqual(XCTWaiter.wait(for: [moved], timeout: 10), .completed, "count stuck at \(first)")
        XCTAssertTrue(count.label.hasPrefix("Count "), "the figures follow the rhythm, not waiting for it")

        app.buttons["practice.stop"].tap()
        XCTAssertTrue(app.buttons["practice.useBuiltIn"].waitForExistence(timeout: 5))
    }

    /// DG-71: the level is chosen on Practice itself, offering only levels with figures, and the choice
    /// is remembered when the dancer leaves the tab and comes back.
    @MainActor
    func testChangingTheLevelOnPractice() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        app.buttons["role.leader"].tap()
        app.tabBars.buttons["Practice"].tap()

        let level = app.buttons["practice.level"]
        XCTAssertTrue(level.waitForExistence(timeout: 5), "the Level choice is at the top of Practice")
        XCTAssertEqual(level.value as? String, "Beginner")
        XCTAssertEqual(app.buttons["practice.style"].value as? String, "Tango")
        level.tap()
        XCTAssertFalse(app.buttons["Advanced"].exists, "no figure is Advanced, so it is not offered")
        let intermediate = app.buttons["Intermediate"].firstMatch
        XCTAssertTrue(intermediate.waitForExistence(timeout: 5), "Intermediate is offered")
        intermediate.tap()
        XCTAssertEqual(level.value as? String, "Intermediate")

        app.tabBars.buttons["Learn"].tap()
        app.tabBars.buttons["Practice"].tap()
        XCTAssertTrue(level.waitForExistence(timeout: 5))
        XCTAssertEqual(level.value as? String, "Intermediate", "the level is remembered")

        // While the figures run the header hides; it comes back after Stop.
        app.buttons["practice.useBuiltIn"].tap()
        XCTAssertTrue(app.staticTexts["practice.tempo"].waitForExistence(timeout: 5))
        XCTAssertFalse(level.exists, "the header hides while dancing")
        app.buttons["practice.stop"].tap()
        XCTAssertTrue(level.waitForExistence(timeout: 5), "the header is back after Stop")
    }
}
