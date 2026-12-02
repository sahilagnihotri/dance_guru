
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
