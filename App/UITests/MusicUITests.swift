import XCTest

/// Under UI tests the app records a synthesised 120 BPM tango instead of the microphone, and the fake
/// Shazam names every song "Test Tango". The microphone permission is still the real one.
final class MusicUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openSongs(_ app: XCUIApplication) {
        app.launchArguments = ["-ui-testing"]
        app.launch()
        app.buttons["role.leader"].tap()
        app.tabBars.buttons["Library"].tap()
        let kind = app.segmentedControls["library.kind"]
        XCTAssertTrue(kind.waitForExistence(timeout: 5))
        kind.buttons["Songs"].tap()
    }

    @MainActor
    private func answerMicAlert(allow: Bool) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let label = allow ? "label BEGINSWITH 'Allow'" : "label BEGINSWITH 'Don'"
        let button = springboard.alerts.buttons.matching(NSPredicate(format: label)).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "the microphone permission alert appears")
        button.tap()
    }

    /// Records 12 seconds of the synth tango from the Songs list and waits for it to be listed.
    @MainActor
    private func recordASong(_ app: XCUIApplication) -> XCUIElement {
        app.buttons["music.record"].firstMatch.tap()
        answerMicAlert(allow: true)
        XCTAssertTrue(app.staticTexts["music.hint"].waitForExistence(timeout: 15), "recording started")
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label MATCHES '.*0:(1[2-9]|[2-5][0-9]).*'"),
                                             object: app.staticTexts["music.timer"])
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 30), .completed, "the timer runs")
        app.buttons["music.stop"].tap()
        let row = app.buttons["music.row"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 60), "the saved song is listed")
        return row
    }

    @MainActor
    private func assertCountMoves(_ app: XCUIApplication, _ why: String) {
        let count = app.staticTexts["practice.count"]
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        let first = count.label
        let moved = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", first), object: count)
        XCTAssertEqual(XCTWaiter.wait(for: [moved], timeout: 5), .completed, "\(why): stuck on \(first)")
    }

    @MainActor
    func testPractiseToARecordedSong() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        openSongs(app)
        recordASong(app).tap()

        // From the song: the Practise button switches to the Practice tab and plays it.
        app.buttons["music.practise"].tap()
        let status = app.staticTexts["practice.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 10))
        XCTAssertEqual(status.label, "Dancing to Test Tango")
        XCTAssertEqual(app.staticTexts["practice.tempo"].label, "120 BPM", "the song's own tempo")
        assertCountMoves(app, "the figures follow the song")
        app.buttons["practice.stop"].tap()

        // From the Practice chooser: the saved song is offered beside the built-in rhythm.
        let useSong = app.buttons["practice.useSong"]
        XCTAssertTrue(useSong.waitForExistence(timeout: 5), "a song with a beat is offered")
        useSong.tap()
        let songRow = app.buttons["practice.songRow"].firstMatch
        XCTAssertTrue(songRow.waitForExistence(timeout: 5))
        XCTAssertTrue(songRow.label.contains("Test Tango"), songRow.label)
        songRow.tap()
        XCTAssertTrue(status.waitForExistence(timeout: 10))
        let playing = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == 'Dancing to Test Tango'"),
                                               object: status)
        XCTAssertEqual(XCTWaiter.wait(for: [playing], timeout: 10), .completed, status.label)
        assertCountMoves(app, "the figures follow the song from the chooser too")
        app.buttons["practice.stop"].tap()
    }

    @MainActor
    func testRecordNameAndDeleteASong() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        openSongs(app)

        XCTAssertTrue(app.staticTexts["music.empty"].waitForExistence(timeout: 5))
        app.buttons["music.record"].firstMatch.tap()
        answerMicAlert(allow: true)

        XCTAssertTrue(app.staticTexts["music.hint"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["music.timer"].exists)
        // Longer than the 10 second minimum.
        let stop = app.buttons["music.stop"]
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label MATCHES '.*0:(1[2-9]|[2-5][0-9]).*'"),
                                             object: app.staticTexts["music.timer"])
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 20), .completed, "the timer runs")
        stop.tap()

        let row = app.buttons["music.row"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 60), "the saved song is listed")
        XCTAssertTrue(row.label.contains("Test Tango"), "named by Shazam: \(row.label)")
        row.tap()

        let tempo = app.staticTexts["music.tempo"]
        XCTAssertTrue(tempo.waitForExistence(timeout: 5))
        XCTAssertEqual(tempo.label, "120 BPM", "the beat of the recorded rhythm was found")
        XCTAssertEqual(app.staticTexts["music.title"].label, "Test Tango")

        // Shazam gave an Apple Music link, so it is offered with the honest note (DG-50). To falsify: make
        // `AppleMusicHint.link` return nil, and the link and note vanish.
        app.swipeUp()
        XCTAssertTrue(app.buttons["music.appleMusic"].waitForExistence(timeout: 5) || app.links["music.appleMusic"].exists)
        XCTAssertTrue(app.staticTexts["music.appleMusicNote"].exists)
        XCTAssertTrue(app.staticTexts["music.appleMusicNote"].label.contains("Listen to music"))
        app.swipeDown()

        // Named by Shazam, so it can go to the dancer's Shazam library (a fake one under UI tests).
        app.buttons["music.addToShazam"].tap()
        let added = app.staticTexts["music.message"]
        XCTAssertTrue(added.waitForExistence(timeout: 5))
        XCTAssertEqual(added.label, "Added to your Shazam library.")

        // The detail list is long now (trim, tap correction, Apple Music note), so Delete is below the fold
        // and a List does not build rows that are off screen: scroll until it exists.
        let delete = app.buttons["music.delete"]
        for _ in 0..<5 where !delete.exists { app.swipeUp() }
        delete.tap()
        let confirm = app.buttons["music.confirmDelete"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "a recording is not deleted on one tap")
        XCTAssertTrue(delete.exists, "nothing deleted before the confirmation: the detail screen is still up")
        confirm.tap()
        XCTAssertTrue(app.staticTexts["music.empty"].waitForExistence(timeout: 5), "the song is gone")
        XCTAssertFalse(app.buttons["music.row"].exists)
    }

    /// Trim (DG-50). Not run by the worker that wrote it. To falsify: make `SongTrim.validate` accept any
    /// length, and the disabled-button assertion fails; make `SongTrim.commit` skip the file swap, and the
    /// "Trimmed to" message or the shorter duration is not shown.
    @MainActor
    func testTrimASong() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        openSongs(app)
        recordASong(app).tap()

        app.buttons["music.trim"].tap()
        let start = app.sliders["music.trimStart"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        // Keeping almost nothing is refused with a reason, and the button stays off.
        start.adjust(toNormalizedSliderPosition: 0.95)
        XCTAssertTrue(app.staticTexts["music.trimProblem"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["music.trimSave"].isEnabled)

        // Dropping about a second from the start keeps more than the ten second minimum.
        start.adjust(toNormalizedSliderPosition: 0.08)
        XCTAssertTrue(app.staticTexts["music.trimKeeps"].waitForExistence(timeout: 5))
        let save = app.buttons["music.trimSave"]
        XCTAssertTrue(save.isEnabled)
        save.tap()
        app.buttons["music.confirmTrim"].firstMatch.tap()

        let message = app.staticTexts["music.message"]
        XCTAssertTrue(message.waitForExistence(timeout: 30), "the trim finishes")
        XCTAssertTrue(message.label.hasPrefix("Trimmed to"), message.label)
        XCTAssertEqual(app.staticTexts["music.tempo"].label, "120 BPM", "the beat is found again in the trimmed song")
    }

    /// Tap to correct the beat (DG-50). Not run by the worker that wrote it. XCUI taps are not steady
    /// enough to promise a correction, so this checks the sheet: the song plays, taps are counted, Save
    /// waits for four, and Save ends in either the corrected tempo or the "not steady" explanation.
    /// To falsify: make `BeatTapModel.canSave` always true (the disabled assertion fails), or make
    /// `BeatTapModel.tap` ignore taps (the count assertion fails).
    @MainActor
    func testTapToCorrectTheBeat() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        openSongs(app)
        recordASong(app).tap()

        app.buttons["music.correctBeat"].tap()
        let tap = app.buttons["music.tapBeat"]
        XCTAssertTrue(tap.waitForExistence(timeout: 5))
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: tap)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 10), .completed, "the song plays, so tapping is on")
        XCTAssertFalse(app.buttons["music.tapSave"].isEnabled, "no taps yet")
        for _ in 0..<4 {
            tap.tap()
            usleep(500_000)
        }
        XCTAssertEqual(app.staticTexts["music.tapCount"].label, "4 taps")
        let save = app.buttons["music.tapSave"]
        XCTAssertTrue(save.isEnabled, "four taps are enough to try")
        save.tap()
        let done = app.staticTexts["music.message"]
        let notSteady = app.staticTexts["music.tapFailed"]
        XCTAssertTrue(done.waitForExistence(timeout: 10) || notSteady.exists, "saved, or told the taps were not steady")
    }

    /// Live naming (DG-50): the fake live namer answers 3 s into the recording, so the title shows before
    /// Stop, and the saved song carries it. Not run by the worker that wrote it. To falsify: make
    /// `SongRecordingModel.heard` ignore matches (the label never appears), or make `analyseAndName`
    /// ignore the live match (the title is still "Test Tango" from the after-save fake, so this half
    /// only guards that naming still works).
    @MainActor
    func testTheTitleShowsBeforeStop() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        openSongs(app)
        app.buttons["music.record"].firstMatch.tap()
        answerMicAlert(allow: true)
        let heard = app.staticTexts["music.liveName"]
        XCTAssertTrue(heard.waitForExistence(timeout: 20), "named before Stop")
        XCTAssertEqual(heard.label, "Heard: Test Tango by Test Orchestra")
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label MATCHES '.*0:(1[2-9]|[2-5][0-9]).*'"),
                                             object: app.staticTexts["music.timer"])
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 30), .completed)
        app.buttons["music.stop"].tap()
        let row = app.buttons["music.row"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 60))
        XCTAssertTrue(row.label.contains("Test Tango"), row.label)
    }

    @MainActor
    func testRefusedMicrophoneIsExplained() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        openSongs(app)

        app.buttons["music.record"].firstMatch.tap()
        answerMicAlert(allow: false)

        XCTAssertTrue(app.staticTexts["music.micDenied"].waitForExistence(timeout: 5),
                      "a refused microphone is explained, not a blank sheet")
        XCTAssertTrue(app.buttons["music.openSettings"].exists)
        XCTAssertFalse(app.buttons["music.stop"].exists, "nothing records")
        app.buttons["music.close"].tap()
        XCTAssertTrue(app.staticTexts["music.empty"].waitForExistence(timeout: 5), "nothing saved")
    }

    /// Settings lists recordings with no library record. A -ui-testing launch empties the UITestMusic
    /// folder, so a fresh launch has none and the screen says so. Falsify: remove the row from
    /// SettingsView, the "none" text, or the clear in SongFiles.forLaunch (then a recording left by an
    /// earlier test is listed and `unlisted.none` never appears).
    @MainActor
    func testSettingsOffersRecordingsNotInTheLibrary() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
        app.buttons["role.leader"].tap()
        app.tabBars.buttons["Settings"].tap()
        let row = app.descendants(matching: .any)["settings.unlisted"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the row is in Settings")
        row.tap()
        XCTAssertTrue(app.staticTexts["unlisted.none"].waitForExistence(timeout: 5), "a fresh launch has no unlisted recording")
        XCTAssertFalse(app.descendants(matching: .any)["unlisted.row"].firstMatch.exists, "an empty list has no rows")
    }

    /// Says whether the Settings row shows `text` as its count, wherever XCUITest puts it.
    @MainActor
    private func unlistedRow(_ row: XCUIElement, shows text: String) -> Bool {
        row.label.hasSuffix(text) || (row.value as? String) == text || row.staticTexts[text].exists
    }

    /// With one recording that has no record (the -ui-unlisted-recording launch), the Settings row counts
    /// it, the list row exposes both buttons by id, a delete removes it, and the Settings count is None
    /// on the way back. Falsify: (a) drop `.accessibilityElement(children: .contain)` from the list row in
    /// UnlistedRecordingsView: `unlisted.add` and `unlisted.delete` are not found; (b) compute the row
    /// count in body again and drop the `changed` call: the row still says 1 after the delete.
    @MainActor
    func testAnUnlistedRecordingCanBeDeletedAndTheCountFollows() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-unlisted-recording"]
        app.launch()
        app.buttons["role.leader"].tap()
        app.tabBars.buttons["Settings"].tap()
        let row = app.descendants(matching: .any)["settings.unlisted"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(unlistedRow(row, shows: "1"), "one recording counted: \(row.label)")
        row.tap()

        XCTAssertTrue(app.descendants(matching: .any)["unlisted.row"].firstMatch.waitForExistence(timeout: 5))
        let add = app.buttons["unlisted.add"].firstMatch
        let delete = app.buttons["unlisted.delete"].firstMatch
        XCTAssertTrue(add.exists, "Add back is reachable by its id")
        XCTAssertTrue(delete.exists, "Delete is reachable by its id")
        delete.tap()
        let confirm = app.buttons["unlisted.confirmDelete"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.staticTexts["unlisted.none"].waitForExistence(timeout: 5), "the list is empty after the delete")

        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        let deadline = Date().addingTimeInterval(5)
        while !unlistedRow(row, shows: "None") && Date() < deadline { Thread.sleep(forTimeInterval: 0.25) }
        XCTAssertTrue(unlistedRow(row, shows: "None"), "the Settings count follows the delete: \(row.label)")
    }

    /// Add back from the list, by its id: the recording joins the Songs library and the Settings count is
    /// None. Falsify: drop `.accessibilityElement(children: .contain)` on the list row (no `unlisted.add`).
    @MainActor
    func testAnUnlistedRecordingCanBeAddedBack() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-ui-testing", "-ui-unlisted-recording"]
        app.launch()
        app.buttons["role.leader"].tap()
        app.tabBars.buttons["Settings"].tap()
        let row = app.descendants(matching: .any)["settings.unlisted"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        let add = app.buttons["unlisted.add"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 5), "Add back is reachable by its id")
        add.tap()
        let message = app.staticTexts["unlisted.message"]
        XCTAssertTrue(message.waitForExistence(timeout: 30))
        XCTAssertTrue(message.label.hasPrefix("Added"), "added back: \(message.label)")
        XCTAssertTrue(app.staticTexts["unlisted.none"].waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        let deadline = Date().addingTimeInterval(5)
        while !unlistedRow(row, shows: "None") && Date() < deadline { Thread.sleep(forTimeInterval: 0.25) }
        XCTAssertTrue(unlistedRow(row, shows: "None"), "the Settings count follows the add back: \(row.label)")
    }

    /// "Practise by listening" on a song Shazam linked to Apple Music starts Listen to music itself.
    /// Falsify: make the button only set the tab (`navigation?.tab = .practice`): the status stays on the
    /// chooser text and the assertion fails.
    @MainActor
    func testPractiseByListeningStartsListening() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        openSongs(app)
        recordASong(app).tap()
        app.swipeUp()
        let button = app.buttons["music.listenToAppleMusic"]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        button.tap()
        let status = app.staticTexts["practice.status"]
        XCTAssertTrue(status.waitForExistence(timeout: 10), "the Practice tab is shown")
        let listening = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == 'Listening for the beat'"), object: status)
        XCTAssertEqual(XCTWaiter.wait(for: [listening], timeout: 10), .completed, "listening started without another tap: \(status.label)")
    }

    /// Opens the record sheet from the Songs list, allows the microphone and waits until it records.
    @MainActor
    private func startRecording(_ app: XCUIApplication) {
        app.buttons["music.record"].firstMatch.tap()
        answerMicAlert(allow: true)
        XCTAssertTrue(app.staticTexts["music.hint"].waitForExistence(timeout: 15), "recording started")
    }

    /// Flips a SwiftUI toggle and waits until it reads `value`. A plain tap on the switch left it off in
    /// Sahil's 2026-12-04 03:12 run (the tree still showed value 0), so the tap lands on the right part of
    /// the switch, where the knob sits when on, and the wait makes a missed tap fail here (DG-130).
    @MainActor
    private func flip(_ toggle: XCUIElement, to value: String) {
        // The element can span the whole row, so try the right hand end, where the knob is, then a point
        // nearer the middle, and fail only when neither flips it.
        var reads = false
        for dx in [0.9, 0.7] where !reads {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: dx, dy: 0.5)).tap()
            let flipped = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: toggle)
            reads = XCTWaiter.wait(for: [flipped], timeout: 3) == .completed
        }
        XCTAssertTrue(reads, "the toggle reads \(value)")
    }

    /// Picks Ballroom tango in the record sheet's style menu. SwiftUI does not pass a menu item's
    /// accessibility id on to the system menu on iOS 26, so the item is picked by label: both dances offer
    /// a "Tango". Their order is not fixed (the menu opens upward from the style button and iOS then lists
    /// it bottom up, DG-130), so the pick is the "Tango" without the checkmark: a recording starts as
    /// Argentine tango, which carries the mark (DG-89, DG-105).
    @MainActor
    private func pickBallroomTango(_ app: XCUIApplication) {
        let menu = app.buttons["music.recordStyle"]
        XCTAssertTrue(menu.waitForExistence(timeout: 5), "the record sheet has a style menu")
        XCTAssertEqual(menu.value as? String, "Tango", "a recording starts as Argentine tango")
        menu.tap()
        let tangos = app.buttons.matching(NSPredicate(format: "label == 'Tango'"))
        XCTAssertTrue(tangos.firstMatch.waitForExistence(timeout: 5), "Tango is offered")
        XCTAssertEqual(tangos.count, 2, "both dances offer a Tango")
        let unmarked = (0..<tangos.count).map { tangos.element(boundBy: $0) }
            .filter { !$0.images["checkmark"].exists }
        XCTAssertEqual(unmarked.count, 1, "only Argentine tango, the current style, is checked")
        unmarked.first?.tap()
        XCTAssertEqual(menu.value as? String, "Ballroom tango", "the menu shows the choice")
    }

    /// To falsify: make the menu's items ignore a tap (`SongStyleItems(current: style) { _ in }` in
    /// SongStyleMenu), and the menu still reads "Tango".
    @MainActor
    func testRecordSheetOffersBallroomTango() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        openSongs(app)
        startRecording(app)
        pickBallroomTango(app)
        app.buttons["music.cancel"].tap()
    }

    /// DG-91 and DG-105: a song saved as Ballroom tango is hidden from Argentine tango's saved songs until
    /// "Show songs of every style" is on. To falsify: make `PracticeView.songs` ignore `showAll`, and the
    /// toggle no longer brings the song in.
    @MainActor
    func testAllSongsToggleShowsASongOfAnotherStyle() throws {
        let app = XCUIApplication()
        app.resetAuthorizationStatus(for: .microphone)
        openSongs(app)
        startRecording(app)
        pickBallroomTango(app)
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label MATCHES '.*0:(1[2-9]|[2-5][0-9]).*'"),
                                             object: app.staticTexts["music.timer"])
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 30), .completed, "the timer runs")
        app.buttons["music.stop"].tap()
        XCTAssertTrue(app.buttons["music.row"].firstMatch.waitForExistence(timeout: 60), "the saved song is listed")

        // Practice starts on Argentine tango, so the Ballroom song is not in its list.
        app.tabBars.buttons["Practice"].tap()
        let useSong = app.buttons["practice.useSong"]
        XCTAssertTrue(useSong.waitForExistence(timeout: 5), "a saved song with a beat is offered")
        useSong.tap()
        let footer = app.staticTexts["practice.noStyleSongs"]
        XCTAssertTrue(footer.waitForExistence(timeout: 5), "no Argentine tango song is saved")
        XCTAssertFalse(app.buttons["practice.songRow"].exists, "the Ballroom song is hidden")

        let all = app.switches["practice.allSongs"]
        XCTAssertTrue(all.waitForExistence(timeout: 5), "the sheet has the every style toggle")
        flip(all, to: "1")
        let row = app.buttons["practice.songRow"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the toggle brings the Ballroom song in")
        XCTAssertTrue(row.label.contains("Ballroom tango"), "the row names its style: \(row.label)")
        flip(all, to: "0")
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: row)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 5), .completed, "turning it off hides the song again")
    }

    /// DG-50: the import button opens the system document picker (out of process, but its Cancel button is
    /// in the app's accessibility tree) and cancelling returns to the song list with nothing added. The app
    /// has no seam to hand the picker a file, so picking a file is not covered here (DG-50 stays open for
    /// that part). To falsify: remove `.fileImporter` from MusicLibraryView, or the import button's action,
    /// and no picker appears.
    @MainActor
    func testImportButtonShowsTheFilesPickerAndCancelReturns() throws {
        let app = XCUIApplication()
        openSongs(app)
        let rowsBefore = app.buttons.matching(identifier: "music.row").count
        let importButton = app.buttons["music.import"].firstMatch
        XCTAssertTrue(importButton.waitForExistence(timeout: 5), "the Music area offers an import button")
        importButton.tap()
        let cancel = app.buttons["Cancel"].firstMatch
        XCTAssertTrue(cancel.waitForExistence(timeout: 15), "the Files picker is shown")
        cancel.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: cancel)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 10), .completed, "cancelling closes the picker")
        XCTAssertTrue(app.buttons["music.import"].firstMatch.waitForExistence(timeout: 5), "back on the Music list")
        XCTAssertEqual(app.buttons.matching(identifier: "music.row").count, rowsBefore, "cancelling adds no song")
    }
}
