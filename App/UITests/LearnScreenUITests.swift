import XCTest

final class LearnScreenUITests: XCTestCase {
    @MainActor
    func testLearnScreenSwitchesRoleWithoutLosingThePlace() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()

        let lead = app.buttons["role.leader"]
        XCTAssertTrue(lead.waitForExistence(timeout: 5))
        lead.tap()

        let basic8 = app.buttons["step.tango.basic8"]
        XCTAssertTrue(basic8.waitForExistence(timeout: 5), "Basic 8 should be in the tango list")
        basic8.tap()

        XCTAssertTrue(app.descendants(matching: .any)["learn.reviewBadge"].waitForExistence(timeout: 5),
                      "Basic 8 is not teacher reviewed yet, so the badge must show")

        let play = app.buttons["learn.play"]
        XCTAssertTrue(play.waitForExistence(timeout: 5))
        XCTAssertEqual(play.label, "Pause", "the step starts playing")
        play.tap()
        XCTAssertEqual(play.label, "Play")

        let cue = app.staticTexts["learn.cue"]
        let count = app.staticTexts["learn.count"]
        let leaderCue = cue.label
        let pausedCount = count.label
        XCTAssertFalse(leaderCue.isEmpty)

        app.segmentedControls["learn.role"].buttons["Follower"].tap()
        XCTAssertNotEqual(cue.label, leaderCue, "every Basic 8 movement has a different cue for each role")
        XCTAssertEqual(count.label, pausedCount, "switching role keeps the playback position")

        app.segmentedControls["learn.viewPicker"].buttons["Footprints"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["learn.footprints"].waitForExistence(timeout: 5))
    }
}
