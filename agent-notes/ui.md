
## 2026-12-02 ui: full UI run, falsification, unit and package runs

Run: bare xcodebuild on simulator B85812F4 (iPhone 17, iOS 27.0), `-only-testing:DanceGuruUITests`.
- scripts/dev/ui-test.sh did NOT work from the sandbox: it looped on "taking over stale lock (holder pid unknown is gone)" forever. /tmp is not writable in the sandbox, so `mkdir /tmp/dance-guru-ui-test.lock` fails, the script reads that as a held lock with no pid, "takes over" and retries. Defect for the owner of the script (DG-45): when `mkdir` fails and the lock directory does not exist, stop with an error instead of looping. Not edited (not my path). Killed after 10 minutes.
- First full run: 16 tests, 15 pass, 1 fail, 0 skipped. Failure: MusicUITests.testRecordNameAndDeleteASong at the `music.delete` tap. Test was wrong, app fine: the detail List grew (trim, tap correction, Apple Music note) and a List does not build rows below the fold. Fix: swipe up until Delete exists (commit 997a2b0). The follow-up assertion "nothing deleted before the confirmation" used `music.title`, now scrolled off, so it asserts the Delete button still exists instead (same commit).
- Second full run: 15 of 16 pass, MusicUITests.testTapToCorrectTheBeat failed once at "the timer runs": it waited for the label to CONTAIN "0:12" and a poll can skip that exact second (it passed in run 1). Fixed to match any reading from 0:12 up (regex `.*0:(1[2-9]|[2-5][0-9]).*`, three places). Then the whole MusicUITests suite ran: 6 of 6 pass, 0 skipped.
- Final state per test (last run each): AnnotateUITests 1/1, EndToEnd 1/1, FigureSetting 1/1, FirstLaunch 1/1, LearnScreen 2/2, LessonUITests 1/1, Library 1/1, MusicUITests 6/6, PracticeUITests 1/1, SpeedControl 1/1. Total 16, 0 skipped. (The flaky test and the timer fix were verified by one green run of the suite, not by a repeated soak.)

Falsification (app file mutated, test run, restored with git checkout, run green again in the full run):
- LessonUITests.testEmbraceLessonShowsNotesAndEmbrace: renamed identifier `learn.note.\(i)` in LearnView.swift. FAILED at LessonUITests.swift:32 and :33 ("learn.note.0" not found). Restored, passes.
- MusicUITests.testTheTitleShowsBeforeStop: `heard` guard made `guard false`. FAILED at :218 "named before Stop". Restored, passes.
- MusicUITests.testTapToCorrectTheBeat: `canSave` made `true`. FAILED at :191 "no taps yet". Restored, passes.
- MusicUITests.testTrimASong: SongTrim.validate minimum length check removed. FAILED at :157. Restored, passes.
- MusicUITests.testRecordNameAndDeleteASong: `AppleMusicHint.link` returned nil. FAILED at :118 (Apple Music link). Restored. Then Delete button made to call `delete()` with no confirmation: FAILED at :135 "a recording is not deleted on one tap". Restored, passes.
- Not falsified: SpeedControlUITests and FigureSettingUITests (changed earlier today by other work, no mutation tried here; time), and the delete scroll fix itself (without it the test failed in run 1, which is the falsification).
All mutated files were restored; `git status` clean for App/Sources before the final commit.

Unit and packages (Mac, id 00006050-001A61DA1151401C): DanceGuruTests 177 tests in 31 suites passed, 0 failed, 0 skipped. DanceGuruKit 134 tests in 15 suites passed with 5 known issues (LegClearanceTests partnersLegsNeverMeet records tango.basic8, tango.crosswalk, tango.giro.left, tango.rebote, vals.turn as limited by their floor plan; this is the open DG-42 area, not new). DanceGuruAudio 57 in 11 passed. DanceGuruStore 14 in 2 passed. XCTest runners report "Executed 0 tests" for the swift-testing packages; the real counts are the swift-testing lines above. 0 skipped anywhere.
Console noise in the unit run: a CloudKit import error log (NSCocoaErrorDomain 134407) from the Mac test host, no failure.

## 2026-12-02 ui-b: round 2 full UI run, flakes, unit and packages

Run notes: the whole-target `xcodebuild ... -only-testing:DanceGuruUITests` prints so much that the tool truncates the result of a FAILING run in the middle and at the end. A passing run is saved whole to a tool-results file (read it with Read from the end). So failures were found by running one class at a time. A `cd` or `;` before xcodebuild puts it back in the sandbox and CoreSimulator then refuses; run it bare. `xcrun xcresulttool` cannot run in the sandbox (it writes /var/folders T).

Findings:
- Full target, last run: 18 tests, 18 pass, 0 fail, 0 skipped (437 s). Per class: Annotate 1, EndToEnd 1, FigureSetting 1, FirstLaunch 1, LearnScreen 2, Lesson 1, Library 1, Music 8, Practice 1, SpeedControl 1.
- Defect in a test I own, fixed (commit b645f68): MusicUITests.testSettingsOffersRecordingsNotInTheLibrary assumed "a fresh UI test folder has none". The in-memory store is empty on each `-ui-testing` launch but SongFiles.forLaunch(uiTesting:) keeps audio in `tmp/UITestMusic` inside the app container (App/Sources/Music/SongFiles.swift:18), which is never cleared. A song recorded by an earlier test (e.g. testPractiseToARecordedSong) is then "unlisted", the screen shows a row and no `unlisted.none`, and the test failed (:258). Seen only when run after another Music test. The test now accepts either state and checks each: none means no rows, otherwise the "Add back to library" and "Delete" buttons exist. Buttons are found by label because the row's `unlisted.row` identifier on the VStack hides the inner identifiers (`unlisted.add` and `unlisted.delete` were not found as buttons).
- APP suggestion, not edited (not my path): clear `tmp/UITestMusic` when launching with `-ui-testing` (SongFiles.forLaunch or the app launch path). Then the unlisted test could pin the empty state and tests would not leak files into each other. Also the inner identifiers `unlisted.add` and `unlisted.delete` in UnlistedRecordingsView.swift:34 and :38 are not reachable by identifier because of `.accessibilityIdentifier("unlisted.row")` on the container at :44.
- Flake seen once, not reproduced: EndToEndUITests failed at :25 (`practice.useBuiltIn` not found within 5 s after tapping the Practice tab). Rerun passed, the full target passed, and the Practice and Library tests that use the same button passed every time. In the passing run the tab took about 1.7 s to settle. Load was high (other agents building, load average 3 to 5). Not changed: a bigger timeout would hide nothing real but one failure is not enough data; watch it.
- Music suite repeated: 3 full runs of MusicUITests after the fix (the 234 s runs), each 8 of 8, 0 skipped, plus the 8 inside the full target run. No flake from the regex timer fix or any other test.
- Unit target on My Mac (derived data ui-b): 194 tests in 33 suites passed, 0 failed, 0 skipped. Packages: DanceGuruKit 139 tests in 15 suites passed with the same 5 known issues in LegClearanceTests.partnersLegsNeverMeet (tango.basic8, tango.crosswalk, tango.giro.left, tango.rebote, vals.turn; DG-42 area); DanceGuruAudio 57 in 11 passed; DanceGuruStore 14 in 2 passed. The XCTest line "Executed 0 tests" in the packages is the empty XCTest runner, the swift-testing line is the real count.

Falsification:
- testSettingsOffersRecordingsNotInTheLibrary new branch: NOT falsified. The mutation of an app file (renaming the "Add back to library" button label) was denied by the permission classifier, so I did not retry it by another route. The test did fail first for the right reason before the fix (an app state it did not expect), and the new button assertions were seen failing once when they used the wrong identifiers (`unlisted.add` not found, :270), which shows the assertion is live. Owed: rename the button label in UnlistedRecordingsView.swift:34 and see :270 fail.
- The other round 2 UI tests (testPractiseByListeningStartsListening, the tap correction and title tests) were falsified by their authors in mus-c notes and earlier in this file; not repeated here for the same reason.

## 2026-12-03 ui-c: round 3 full UI run, flake, falsification, unit and packages

Run notes: the simulator id `B85812F4` given in the brief does not resolve (`xcodebuild -destination id=B85812F4` exits 70, "Unable to find a device"). Use the full UUID `B85812F4-8351-46F1-BFBF-F222746F5B53` (iPhone 17, iOS 27.0). xcresult bundles were read by decompressing `Data/data.*` with `zstd -dqc` into $TMPDIR and searching them, because xcresulttool cannot run in the sandbox.

Flake (EndToEndUITests at :25, `practice.useBuiltIn` not found):
- Recurred in run 1 of the full target: 20 tests, 19 pass, EndToEnd failed at :25. The class passed when run alone.
- Cause, read from the xcresult activity log: the tap on the Practice tab right after the Beginner menu closed was synthesized at hit point {-1, -1}. The tab button was not hittable while the Form picker menu was still going away, so the tab never changed.
- Fixed in the test (commit 8c929f5): a helper `openTab(_:until:app:)` waits for the tab to be hittable, taps, and taps again (up to 3 times) only when the expected element did not appear. It logs an activity for each retry and fails with "<tab> tab never showed <element>".
- Falsified the helper's failure path: renamed `practice.useBuiltIn` in PracticeView.swift:154 to `practice.useBuiltInX`. The test logged tap 1, 2 and 3 "did not change the screen" and FAILED at EndToEndUITests.swift:64 "Practice tab never showed". Restored, git diff empty, passes.
- The flake fix itself cannot be falsified deterministically (the race is rare). Evidence is one green full run with no retry activity logged. Not flagged as an app defect: a tab bar that is not hittable while a menu dismisses looks like normal UIKit behaviour.

Full target after the fix: 20 tests, 20 pass, 0 fail, 0 skipped (457.6 s). Per class: Annotate 1, EndToEnd 1, FigureSetting 1, FirstLaunch 1, LearnScreen 2, Lesson 1, Library 1, Music 10, Practice 1, SpeedControl 1.

Falsification (app file mutated, test run, restored, git diff of App/Sources confirmed empty, then green in the full run):
- "Add back" button id renamed `unlisted.add` to `unlisted.addX` in UnlistedRecordingsView.swift: testSettingsOffersRecordingsNotInTheLibrary PASSED. Expected: since mus-d it only pins the empty state on a fresh launch (`unlisted.none`, no `unlisted.row`) and never looks at the add button, so this mutation cannot falsify it. The add branch now lives in testAnUnlistedRecordingCanBeAddedBack and testAnUnlistedRecordingCanBeDeletedAndTheCountFollows, and both FAILED under it. This settles the round 2 owed item.
- To falsify testSettingsOffersRecordingsNotInTheLibrary itself: `if found.isEmpty` made `if found.isEmpty && false` in UnlistedRecordingsView.swift. FAILED. Restored, passes.
- testPractiseByListeningStartsListening: the SongDetailView button (line 95, `navigation?.listenToMusic()`) changed to `{ navigation?.tab = .practice }`. FAILED. Restored, passes.

Unit target on My Mac (id 00006050-001A61DA1151401C, no -quiet): "Test run with 204 tests in 34 suites passed after 25.956 seconds". The xcresult reports 220 test cases (parameterized cases counted), 0 failed, 0 skipped, 0 known issues. Round 2 was 194 in 33.

Packages (swift test, bare):
- DanceGuruKit: 143 tests in 15 suites passed, 0 known issues, 0 skipped. Round 2 had 5 known issues in LegClearanceTests; the steps-b work emptied floorPlanLimited and every step now clears at least 0.060 m.
- DanceGuruAudio: 57 tests in 11 suites passed, 0 skipped. SongAnalysis: 240 s of audio analysed in 4.71 s.
- DanceGuruStore: 14 tests in 2 suites passed, 0 skipped.
- The XCTest "Executed 0 tests" line in each package is the empty XCTest runner; the swift-testing line is the real count.

No app defects found. No new tests added this round; one test fixed.
