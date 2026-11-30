import XCTest

final class LibraryUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testRecordedSessionAppearsInLibrary() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        app.buttons["role.leader"].tap()

        app.tabBars.buttons["Library"].tap()
        XCTAssertTrue(app.staticTexts["No videos yet"].waitForExistence(timeout: 5), "an empty library says so")

        app.tabBars.buttons["Practice"].tap()
        app.buttons["practice.useBuiltIn"].tap()
        app.buttons["practice.record"].tap()
        let stopRecording = app.buttons["practice.stopRecording"]
        XCTAssertTrue(stopRecording.waitForExistence(timeout: 5), "recording has started")
        sleep(2)
        stopRecording.tap()
        XCTAssertTrue(app.descendants(matching: .any)["practice.saved"].waitForExistence(timeout: 10),
                      "the practice says it was saved")

        app.tabBars.buttons["Library"].tap()
        let rows = app.buttons.matching(identifier: "library.row")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5), "the recording is listed")
        XCTAssertEqual(rows.count, 1)
        XCTAssertTrue(rows.firstMatch.label.contains("Tango"), "listed under its style: \(rows.firstMatch.label)")

        rows.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["library.player"].waitForExistence(timeout: 5),
                      "the video is on this device and plays")
        XCTAssertTrue(app.descendants(matching: .any)["library.share"].exists)

        app.buttons["library.delete"].tap()
        XCTAssertTrue(app.staticTexts["No videos yet"].waitForExistence(timeout: 5), "deleting empties the library")
    }
}
