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
        // Pause past count 1, so a role switch that restarts playback would show a different count.
        let count = app.staticTexts["learn.count"]
        let pastOne = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != 'Count 1'"), object: count)
        XCTAssertEqual(XCTWaiter.wait(for: [pastOne], timeout: 20), .completed, "playback should move past count 1")
        play.tap()
        XCTAssertEqual(play.label, "Play")

        let cue = app.staticTexts["learn.cue"]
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
