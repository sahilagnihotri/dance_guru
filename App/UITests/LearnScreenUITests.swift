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

    /// The simulator has no ARKit world tracking, so this covers the way in and out and the fallback.
    /// The AR floor itself is a device check (TODO DG-21).
    @MainActor
    func testFloorModeOpensAndExplainsWhenThereIsNoCamera() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        app.buttons["role.leader"].tap()
        let basic8 = app.buttons["step.tango.basic8"]
        XCTAssertTrue(basic8.waitForExistence(timeout: 5))
        basic8.tap()

        let floor = app.buttons["learn.floor"]
        XCTAssertTrue(floor.waitForExistence(timeout: 5), "Learn offers floor mode")
        floor.tap()
        XCTAssertTrue(app.descendants(matching: .any)["floor.unavailable"].waitForExistence(timeout: 5),
                      "without world tracking the screen says floor mode needs an iPhone camera")
        app.buttons["floor.done"].tap()
        XCTAssertTrue(app.staticTexts["learn.cue"].waitForExistence(timeout: 5), "Done returns to the step")
        XCTAssertFalse(app.descendants(matching: .any)["floor.unavailable"].exists)
    }

    /// DG-71: the style is chosen on Learn itself. Picking Milonga lists the traspie and drops tango's Basic 8.
    @MainActor
    func testPickingMilongaOnLearnListsTheTraspie() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        app.buttons["role.leader"].tap()

        XCTAssertTrue(app.buttons["step.tango.basic8"].waitForExistence(timeout: 5), "tango is the default style")
        XCTAssertFalse(app.buttons["steplist.dance"].exists, "one dance means no Dance choice")
        let style = app.buttons["steplist.style"]
        XCTAssertTrue(style.waitForExistence(timeout: 5), "the Style choice is at the top of Learn")
        XCTAssertEqual(style.value as? String, "Tango")
        style.tap()
        let milonga = app.buttons["Milonga"].firstMatch
        XCTAssertTrue(milonga.waitForExistence(timeout: 5), "Milonga is offered")
        milonga.tap()
        XCTAssertEqual(style.value as? String, "Milonga")

        let traspie = app.buttons["step.milonga.traspie"]
        for _ in 0..<5 where !traspie.isHittable { app.swipeUp() }
        XCTAssertTrue(traspie.waitForExistence(timeout: 5), "the milonga list has the traspie")
        XCTAssertTrue(app.descendants(matching: .any)["steplist.steps.intermediate"].exists,
                      "the traspie sits under Intermediate steps")
        XCTAssertFalse(app.buttons["step.tango.basic8"].exists, "tango figures are gone")
    }
}
