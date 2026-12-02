import XCTest

/// Under UI tests the app records a synthesised 120 BPM tango instead of the microphone, and the fake
/// Shazam names every song "Test Tango". The microphone permission is still the real one.
final class MusicUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openSongs(_ app: XCUIApplication) {
        app.launchArguments = ["-ui-testing"]
        app.launch()
        app.buttons["role.leader"].tap()
        app.tabBars.buttons["Library"].tap()
        let kind = app.segmentedControls["library.kind"]
        XCTAssertTrue(kind.waitForExistence(timeout: 5))
        kind.buttons["Songs"].tap()
    }

    @MainActor
    private func answerMicAlert(allow: Bool) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let label = allow ? "label BEGINSWITH 'Allow'" : "label BEGINSWITH 'Don'"
        let button = springboard.alerts.buttons.matching(NSPredicate(format: label)).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "the microphone permission alert appears")
        button.tap()
    }

    @MainActor
    func testRecordNameAndDeleteASong() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        openSongs(app)

        XCTAssertTrue(app.staticTexts["music.empty"].waitForExistence(timeout: 5))
        app.buttons["music.record"].firstMatch.tap()
        answerMicAlert(allow: true)

        XCTAssertTrue(app.staticTexts["music.hint"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["music.timer"].exists)
        // Longer than the 10 second minimum.
        let stop = app.buttons["music.stop"]
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS '0:12'"),
                                             object: app.staticTexts["music.timer"])
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 20), .completed, "the timer runs")
        stop.tap()

        let row = app.buttons["music.row"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 60), "the saved song is listed")
        XCTAssertTrue(row.label.contains("Test Tango"), "named by Shazam: \(row.label)")
        row.tap()

        let tempo = app.staticTexts["music.tempo"]
        XCTAssertTrue(tempo.waitForExistence(timeout: 5))
        XCTAssertEqual(tempo.label, "120 BPM", "the beat of the recorded rhythm was found")
        XCTAssertEqual(app.staticTexts["music.title"].label, "Test Tango")

        app.buttons["music.delete"].tap()
        XCTAssertTrue(app.staticTexts["music.empty"].waitForExistence(timeout: 5), "the song is gone")
        XCTAssertFalse(app.buttons["music.row"].exists)
    }

    @MainActor
    func testRefusedMicrophoneIsExplained() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        openSongs(app)

        app.buttons["music.record"].firstMatch.tap()
        answerMicAlert(allow: false)

        XCTAssertTrue(app.staticTexts["music.micDenied"].waitForExistence(timeout: 5),
                      "a refused microphone is explained, not a blank sheet")
        XCTAssertTrue(app.buttons["music.openSettings"].exists)
        XCTAssertFalse(app.buttons["music.stop"].exists, "nothing records")
        app.buttons["music.close"].tap()
        XCTAssertTrue(app.staticTexts["music.empty"].waitForExistence(timeout: 5), "nothing saved")
    }
}
