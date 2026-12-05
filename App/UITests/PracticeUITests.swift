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
        XCTAssertTrue(level.waitForExistence(timeout: 5), "the level menu is in the navigation bar of Practice")
        XCTAssertEqual(level.value as? String, "Beginner")
        XCTAssertEqual(app.buttons["practice.style"].value as? String, "Argentine tango: Tango")
        level.tap()
        XCTAssertFalse(app.buttons["Advanced"].exists, "no tango figure is Advanced, so it is not offered")
        let intermediate = app.buttons["Intermediate"].firstMatch
        XCTAssertTrue(intermediate.waitForExistence(timeout: 5), "Intermediate is offered")
        intermediate.tap()
        XCTAssertEqual(level.value as? String, "Intermediate")

        app.tabBars.buttons["Learn"].tap()
        app.tabBars.buttons["Practice"].tap()
        XCTAssertTrue(level.waitForExistence(timeout: 5))
        XCTAssertEqual(level.value as? String, "Intermediate", "the level is remembered")

        // The menus show before you start only; after Stop they are back.
        app.buttons["practice.useBuiltIn"].tap()
        XCTAssertTrue(app.staticTexts["practice.tempo"].waitForExistence(timeout: 5))
        XCTAssertFalse(level.exists, "no level menu while dancing")
        XCTAssertFalse(app.buttons["practice.style"].exists, "no style menu while dancing")
        app.buttons["practice.stop"].tap()
        XCTAssertTrue(level.waitForExistence(timeout: 5), "the level menu is back after Stop")

        // DG-160, DG-123: ballroom has the five step, an Advanced figure, so its level menu offers Advanced.
        app.buttons["practice.style"].tap()
        let ballroom = app.buttons["style.ballroom.tango"].firstMatch
        XCTAssertTrue(ballroom.waitForExistence(timeout: 5), "ballroom tango is in the style menu")
        ballroom.tap()
        XCTAssertEqual(app.buttons["practice.style"].value as? String, "Ballroom: Tango")
        level.tap()
        let advanced = app.buttons["Advanced"].firstMatch
        XCTAssertTrue(advanced.waitForExistence(timeout: 5), "ballroom offers Advanced")
        advanced.tap()
        XCTAssertEqual(level.value as? String, "Advanced")
        app.buttons["practice.useBuiltIn"].tap()
        XCTAssertTrue(app.staticTexts["practice.count"].waitForExistence(timeout: 5), "Advanced builds a sequence")
        app.buttons["practice.stop"].tap()
    }

    /// DG-90 and DG-105: the built-in rhythm of Ballroom tango shows its competition tempo range, and the
    /// Argentine tango one shows no hint, as no range is sourced for it. To falsify: make the Practice
    /// controls skip the `practice.tempoHint` text, and the ballroom hint is missing.
    @MainActor
    func testBuiltInRhythmShowsTheCompetitionTempoOnlyForBallroomTango() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        app.buttons["role.leader"].tap()
        app.tabBars.buttons["Practice"].tap()
        let hint = app.staticTexts["practice.tempoHint"]

        let builtIn = app.buttons["practice.useBuiltIn"]
        XCTAssertTrue(builtIn.waitForExistence(timeout: 5))
        builtIn.tap()
        XCTAssertTrue(app.staticTexts["practice.tempo"].waitForExistence(timeout: 5))
        XCTAssertFalse(hint.exists, "Argentine tango has no sourced tempo range")
        app.buttons["practice.stop"].tap()

        // Two dances offer a "Tango", and the menu lists Argentine tango first, so the last one is Ballroom.
        let style = app.buttons["practice.style"]
        XCTAssertTrue(style.waitForExistence(timeout: 5))
        style.tap()
        let tangos = app.buttons.matching(NSPredicate(format: "label == 'Tango'"))
        XCTAssertTrue(tangos.firstMatch.waitForExistence(timeout: 5), "Tango is offered")
        tangos.element(boundBy: tangos.count - 1).tap()
        XCTAssertEqual(style.value as? String, "Ballroom: Tango")

        XCTAssertTrue(builtIn.waitForExistence(timeout: 5))
        builtIn.tap()
        XCTAssertTrue(hint.waitForExistence(timeout: 5), "Ballroom tango shows its tempo range")
        XCTAssertEqual(hint.label, "Competition tempo, 124 to 132 BPM", "the opening tempo is inside the range")
        XCTAssertEqual(app.staticTexts["practice.tempo"].label.hasSuffix("BPM"), true)
    }
}
