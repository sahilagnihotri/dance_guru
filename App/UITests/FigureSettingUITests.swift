import XCTest

/// DG-26: the Settings "Figures" picker changes what the Learn screen draws.
final class FigureSettingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testFiguresPickerSwitchesBetweenHumansAndMannequins() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        let lead = app.buttons["role.leader"]
        XCTAssertTrue(lead.waitForExistence(timeout: 5))
        lead.tap()

        let basic8 = app.buttons["step.tango.basic8"]
        XCTAssertTrue(basic8.waitForExistence(timeout: 5))
        basic8.tap()
        let couple = app.descendants(matching: .any)["couple.view"]
        XCTAssertTrue(couple.waitForExistence(timeout: 5))
        expect(couple, shows: "Human figures", "human figures are the default")

        app.tabBars.buttons["Settings"].tap()
        choose("Mannequin", in: "settings.figures", app: app)
        app.tabBars.buttons["Learn"].tap()
        expect(couple, shows: "Mannequins", "the Learn screen follows the setting")

        app.tabBars.buttons["Settings"].tap()
        choose("Human", in: "settings.figures", app: app)
        app.tabBars.buttons["Learn"].tap()
        expect(couple, shows: "Human figures", "and switches back")
    }

    @MainActor
    private func expect(_ element: XCUIElement, shows value: String, _ message: String) {
        let shown = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: element)
        XCTAssertEqual(XCTWaiter.wait(for: [shown], timeout: 10), .completed,
                       "\(message): couple view shows \(element.value ?? "nothing")")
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
