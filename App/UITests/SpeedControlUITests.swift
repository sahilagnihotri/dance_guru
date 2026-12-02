import XCTest

/// DG-34: the speed control sits under the figures, so it can be used without scrolling.
final class SpeedControlUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testSpeedControlIsOnScreenAndStepsToTenPercent() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        let lead = app.buttons["role.leader"]
        XCTAssertTrue(lead.waitForExistence(timeout: 5))
        lead.tap()
        let basic8 = app.buttons["step.tango.basic8"]
        XCTAssertTrue(basic8.waitForExistence(timeout: 5))
        basic8.tap()

        let slower = app.buttons["learn.slower"]
        let faster = app.buttons["learn.faster"]
        let value = app.staticTexts["learn.speedValue"]
        XCTAssertTrue(slower.waitForExistence(timeout: 5))
        XCTAssertTrue(slower.isHittable, "slower is on screen without scrolling")
        XCTAssertTrue(faster.isHittable, "faster is on screen without scrolling")
        XCTAssertTrue(value.isHittable, "the speed value is on screen without scrolling")
        XCTAssertEqual(value.value as? String, "50 percent", "a lesson starts at half speed")

        slower.tap()
        slower.tap()
        XCTAssertEqual(value.value as? String, "10 percent")
        XCTAssertFalse(slower.isEnabled, "no slower than 10%")

        faster.tap()
        XCTAssertEqual(value.value as? String, "25 percent")
        for _ in 0..<5 { if faster.isEnabled { faster.tap() } }
        XCTAssertEqual(value.value as? String, "125 percent")
        XCTAssertFalse(faster.isEnabled, "no faster than 125%")
    }
}
