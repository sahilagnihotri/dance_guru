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
}
