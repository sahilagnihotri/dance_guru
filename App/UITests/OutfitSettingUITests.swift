import XCTest

/// DG-67: the Settings Dress and Shoes pickers change what the follower wears on the Learn stage, live.
final class OutfitSettingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testDressAndShoesPickersRepaintTheFollower() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        let lead = app.buttons["role.leader"]
        XCTAssertTrue(lead.waitForExistence(timeout: 5))
        lead.tap()

        let basic8 = app.buttons["step.tango.basic8"]
        XCTAssertTrue(basic8.waitForExistence(timeout: 5))
        basic8.tap()
        let outfit = app.descendants(matching: .any)["couple.outfit"]
        XCTAssertTrue(outfit.waitForExistence(timeout: 5))

        // The choice is kept in the synced settings, which a UI test launch starts empty and in memory,
        // so this is the standard outfit; set it anyway so the test does not depend on that.
        wear("Slit", "Tango sandal", app: app)
        expect(outfit, shows: "Slit, Tango sandal", "the standard outfit")

        wear("Open back", nil, app: app)
        expect(outfit, shows: "Open back, Tango sandal", "the Learn stage follows the dress picker")

        wear(nil, "Court shoe", app: app)
        expect(outfit, shows: "Open back, Court shoe", "and the shoes picker")

        wear("Slit", "Tango sandal", app: app)
        expect(outfit, shows: "Slit, Tango sandal", "and goes back")
    }

    /// Chooses a dress and shoes in Settings, either left as it is when nil, then returns to Learn.
    @MainActor
    private func wear(_ dress: String?, _ shoes: String?, app: XCUIApplication) {
        app.tabBars.buttons["Settings"].tap()
        if let dress { choose(dress, in: "settings.dress", app: app) }
        if let shoes { choose(shoes, in: "settings.shoes", app: app) }
        app.tabBars.buttons["Learn"].tap()
    }

    @MainActor
    private func expect(_ element: XCUIElement, shows value: String, _ message: String) {
        let shown = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [shown], timeout: 10), .completed,
                       "\(message): the follower wears \(element.value ?? "nothing")")
    }

    /// Opens a Form picker and taps an option. Form pickers show as a menu button; the Settings form may
    /// need scrolling to reach the outfit section.
    @MainActor
    private func choose(_ option: String, in picker: String, app: XCUIApplication) {
        let control = app.buttons[picker]
        if !control.waitForExistence(timeout: 2) || !control.isHittable { app.swipeUp() }
        XCTAssertTrue(control.waitForExistence(timeout: 5), "\(picker) is on screen")
        control.tap()
        let item = app.buttons[option].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5), "\(option) is offered")
        item.tap()
        XCTAssertTrue(control.label.contains(option), "\(picker) shows \(option): \(control.label)")
    }
}
