import XCTest

/// Plan task 16: a new leader picks tango for beginners on Practice, practises two phrases to the built-in
/// rhythm while recording, and finds the video in the Library.
final class EndToEndUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testLeaderPractisesTwoPhrasesOfTangoAndFindsTheVideoInTheLibrary() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        app.buttons["role.leader"].tap()

        // Style and level are chosen on Practice itself (DG-71). Start from milonga so choosing tango is a
        // real change, not the default. SwiftUI does not pass an item's accessibility id on to the system
        // menu, so items are picked by label. Argentine tango and Ballroom both offer a "Tango" (DG-66):
        // the menu lists Argentine tango first, so the last "Tango" is the ballroom one.
        let builtIn = app.buttons["practice.useBuiltIn"]
        openTab("Practice", until: builtIn, app: app)
        choose("Milonga", in: "practice.style", shows: "Argentine tango: Milonga", app: app)
        choose("Tango", occurrence: .last, in: "practice.style", shows: "Ballroom: Tango", app: app)
        choose("Tango", occurrence: .first, in: "practice.style", shows: "Argentine tango: Tango", app: app)
        choose("Beginner", in: "practice.level", shows: "Beginner", app: app)
        builtIn.tap()
        let count = app.staticTexts["practice.count"]
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["practice.tempo"].label, "120 BPM", "tango's built-in rhythm")

        app.buttons["practice.record"].tap()
        XCTAssertTrue(app.buttons["practice.stopRecording"].waitForExistence(timeout: 5), "recording has started")
        // A tango phrase is 4 bars, 8 s at 120 BPM. Phrase 3 means two whole phrases have played.
        let third = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == 'Phrase 3'"), object: count)
        XCTAssertEqual(XCTWaiter.wait(for: [third], timeout: 30), .completed,
                       "two phrases play; count is \(count.label), \(count.value ?? "")")
        app.buttons["practice.stopRecording"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["practice.saved"].waitForExistence(timeout: 10))

        app.tabBars.buttons["Library"].tap()
        let row = app.buttons.matching(identifier: "library.row").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the practice is in the Library")
        XCTAssertTrue(row.label.contains("Tango"), row.label)
        XCTAssertTrue(row.label.contains("0:1") || row.label.contains("0:2"),
                      "the video lasts about two phrases (16 s or more): \(row.label)")
        row.tap()
        XCTAssertTrue(app.descendants(matching: .any)["library.player"].waitForExistence(timeout: 5))
    }

    /// Taps a tab until `shown` appears. Twice in full target runs (ui-b round 2, ui-c round 3) the tap
    /// on Practice right after the Settings Beginner menu closed was synthesized at hit point {-1, -1}: the tab
    /// button was not hittable while the menu was still going away, the tab never changed and
    /// `practice.useBuiltIn` was not found (line 25). So wait for the tab to be hittable, and tap again
    /// only when the screen did not change. A Practice tab that never shows the button still fails.
    @MainActor
    private func openTab(_ name: String, until shown: XCUIElement, app: XCUIApplication) {
        let tab = app.tabBars.buttons[name]
        for attempt in 1...3 {
            let hittable = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == true"), object: tab)
            _ = XCTWaiter.wait(for: [hittable], timeout: 5)
            tab.tap()
            if shown.waitForExistence(timeout: 5) { return }
            XCTContext.runActivity(named: "\(name) tab tap \(attempt) did not change the screen") { _ in }
        }
        XCTFail("\(name) tab never showed \(shown)")
    }

    enum Occurrence { case first, last }

    /// Opens a navigation bar menu and taps the item labelled `option`; when two sections share a label,
    /// `occurrence` says which. The menu reports its choice as its value.
    @MainActor
    private func choose(_ option: String, occurrence: Occurrence = .first, in picker: String, shows value: String,
                        app: XCUIApplication) {
        let control = app.buttons[picker]
        XCTAssertTrue(control.waitForExistence(timeout: 5), "\(picker) is on screen")
        control.tap()
        let items = app.buttons.matching(NSPredicate(format: "label == %@", option))
        XCTAssertTrue(items.firstMatch.waitForExistence(timeout: 5), "\(option) is offered")
        let item = occurrence == .first ? items.element(boundBy: 0) : items.element(boundBy: items.count - 1)
        item.tap()
        XCTAssertEqual(control.value as? String, value, "\(picker) shows \(option)")
    }
}
