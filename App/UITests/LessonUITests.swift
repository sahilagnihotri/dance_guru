import XCTest

final class LessonUITests: XCTestCase {
    /// The Learn list has a Technique section; opening the open embrace lesson names the embrace and shows
    /// its notes already expanded.
    @MainActor
    func testEmbraceLessonShowsNotesAndEmbrace() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()

        let lead = app.buttons["role.leader"]
        XCTAssertTrue(lead.waitForExistence(timeout: 15))
        lead.tap()

        XCTAssertTrue(app.descendants(matching: .any)["steplist.lessons"].waitForExistence(timeout: 15),
                      "the Learn list has a Technique section")
        let open = app.buttons["step.tango.lesson.embrace.open"]
        XCTAssertTrue(open.waitForExistence(timeout: 15), "the open embrace lesson is listed")
        XCTAssertTrue(open.label.contains("Lesson"), "the row says it is a lesson: \(open.label)")
        open.tap()

        let cue = app.staticTexts["learn.cue"]
        XCTAssertTrue(cue.waitForExistence(timeout: 15))
        XCTAssertFalse(cue.label.isEmpty)

        let embrace = app.descendants(matching: .any)["learn.embrace"]
        XCTAssertTrue(reveal(embrace, in: app), "the embrace is named")
        XCTAssertEqual(embrace.label, "Open embrace")

        let note = app.staticTexts["learn.note.0"]
        XCTAssertTrue(reveal(note, in: app), "a lesson opens with its notes showing")
        XCTAssertFalse(note.label.isEmpty)
        XCTAssertTrue(app.descendants(matching: .any)["learn.notes"].exists)
    }


    /// Scrolls the Learn screen up until `element` is on screen, or gives up after a few swipes.
    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        for _ in 0..<6 {
            if element.exists && element.isHittable { return true }
            app.swipeUp()
        }
        return element.exists
    }
}
