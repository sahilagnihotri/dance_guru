import XCTest

/// Plan task 16: a new leader picks tango for beginners, practises two phrases to the built-in
/// rhythm while recording, and finds the video in the Library.
final class EndToEndUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testLeaderPractisesTwoPhrasesOfTangoAndFindsTheVideoInTheLibrary() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        app.buttons["role.leader"].tap()

        // Start from milonga so choosing tango is a real change, not the default.
        app.tabBars.buttons["Settings"].tap()
        choose("Milonga", in: "settings.style", app: app)
        choose("Tango", in: "settings.style", app: app)
        choose("Beginner", in: "settings.level", app: app)

        app.tabBars.buttons["Practice"].tap()
        let builtIn = app.buttons["practice.useBuiltIn"]
        XCTAssertTrue(builtIn.waitForExistence(timeout: 5))
        builtIn.tap()
        let count = app.staticTexts["practice.count"]
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["practice.tempo"].label, "120 BPM", "tango's built-in rhythm")

        app.buttons["practice.record"].tap()
        XCTAssertTrue(app.buttons["practice.stopRecording"].waitForExistence(timeout: 5), "recording has started")
        // A tango phrase is 4 bars, 8 s at 120 BPM. Phrase 3 means two whole phrases have played.
        let third = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == 'Phrase 3'"), object: count)
        XCTAssertEqual(XCTWaiter.wait(for: [third], timeout: 30), .completed,
                       "two phrases play; count is \(count.label), \(count.value ?? "")")
        app.buttons["practice.stopRecording"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["practice.saved"].waitForExistence(timeout: 10))

        app.tabBars.buttons["Library"].tap()
        let row = app.buttons.matching(identifier: "library.row").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the practice is in the Library")
        XCTAssertTrue(row.label.contains("Tango"), row.label)
        XCTAssertTrue(row.label.contains("0:1") || row.label.contains("0:2"),
                      "the video lasts about two phrases (16 s or more): \(row.label)")
        row.tap()
        XCTAssertTrue(app.descendants(matching: .any)["library.player"].waitForExistence(timeout: 5))
    }

    /// Opens a Form picker and taps an option. Form pickers show as a menu button.
    @MainActor
    private func choose(_ option: String, in picker: String, app: XCUIApplication) {
        let control = app.buttons[picker]
        XCTAssertTrue(control.waitForExistence(timeout: 5), "\(picker) is on screen")
        control.tap()
        let item = app.buttons[option].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5), "\(option) is offered")
        item.tap()
        XCTAssertTrue(control.label.contains(option), "\(picker) shows \(option): \(control.label)")
    }
}
