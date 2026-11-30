import XCTest

final class AnnotateUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testSevenTapsOnTheVersionOpenTheAnnotateTool() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        app.buttons["role.leader"].tap()
        app.tabBars.buttons["Settings"].tap()

        let version = app.descendants(matching: .any)["settings.version"].firstMatch
        XCTAssertTrue(version.waitForExistence(timeout: 5))
        for _ in 0..<6 { version.tap() }
        let pad = app.descendants(matching: .any)["annotate.pad"].firstMatch
        XCTAssertFalse(pad.waitForExistence(timeout: 1), "six taps keep the tool hidden")

        version.tap()
        XCTAssertTrue(pad.waitForExistence(timeout: 5), "the seventh tap opens it")
        XCTAssertTrue(app.buttons["annotate.chooseRecording"].exists)
        XCTAssertTrue(app.buttons["annotate.chooseFolder"].exists)

        XCTAssertEqual(pad.label, "Tap here")
        pad.tap()
        let marked = expectation(for: NSPredicate(format: "label == 'Beat'"), evaluatedWith: pad)
        wait(for: [marked], timeout: 3)
        XCTAssertTrue(app.buttons["annotate.export"].exists, "marks can be exported")
    }
}
