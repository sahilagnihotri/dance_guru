import XCTest

final class FirstLaunchUITests: XCTestCase {
    @MainActor
    func testFirstLaunchAsksForRole() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()

        let follow = app.buttons["role.follower"]
        XCTAssertTrue(follow.waitForExistence(timeout: 5), "first launch should ask for the role")
        XCTAssertFalse(app.tabBars.buttons["Learn"].exists, "tabs must wait until a role is chosen")
        follow.tap()

        XCTAssertTrue(app.tabBars.buttons["Learn"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Settings"].tap()
        XCTAssertTrue(app.staticTexts["Follower"].waitForExistence(timeout: 5), "settings should show the chosen role")
    }
}
