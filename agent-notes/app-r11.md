# app-r11 2026-12-05

## DG-162: app suite rerun on round 10's head

Clean export of HEAD 20d0965 (`git archive`) under DerivedData/app-r11-export, plus a copy of the generated
DanceGuru.xcodeproj (it uses file system synchronized groups, so new files in App/ are picked up without
xcodegen). Round 10 changed nothing under App/ (`git diff 1978a8b HEAD -- App` is empty); it changed kit motion
code and bundled step JSON that the app tests read.

| Suite | Tests | Passed | Failed | Skipped |
|---|---|---|---|---|
| DanceGuruTests on My Mac (slot app-r11, derived data DerivedData/app-r11-dd) | 278 in 40 suites | 278 | 0 | 0 (no test skip lines; XCTest part "Executed 0 tests") |
| scripts/dev/tests/test-ui-test.sh (fakes, temporary HOME) | 30 checks | 30 | 0 | 0 |

Command: `xcodebuild test -project DerivedData/app-r11-export/DanceGuru.xcodeproj -scheme DanceGuru -destination
id=00006050-001A61DA1151401C,arch=arm64 -derivedDataPath DerivedData/app-r11-dd -only-testing:DanceGuruTests`.
Note: "My Mac" is the Designed for iPad variant; `platform=macOS,variant=Mac Catalyst` exits 70 (the scheme
does not support Catalyst or native macOS). Log: DerivedData/app-r11-app.log. No regression from round 10.

## DG-123 app part: Advanced level (five step bundled in 8625af7)

Commits: 7a500df (unit tests), 5ffd887 (UI test, NOT RUN).
- DancePickerTests: ballroomTangoHasItsOwnSectionAndDistinctNames expects ballroom levels [beginner, intermediate,
  advanced]; levelsOfferedAreThoseWithFigures pins Advanced for ballroom and none for tango, milonga, vals; new
  anAdvancedFigureOffersAdvancedForItsStyleOnly builds its own library (beginner figures plus one ballroom figure set
  to advanced), so it does not depend on bundled content.
- StepListTests: new ballroomListsAnAdvancedSection (Learn sections beginner, intermediate, advanced for ballroom;
  no advanced section for the Argentine styles; title "Advanced steps").
- PracticeUITests.testChangingTheLevelOnPractice: after the tango part, picks style.ballroom.tango, expects Advanced
  in the level menu, picks it, starts the built in rhythm and expects practice.count (a sequence was built).

Falsification:
- Against pre-bundle content (export of 20d0965 with the new tests): ballroomTangoHasItsOwnSection,
  levelsOfferedAreThoseWithFigures and ballroomListsAnAdvancedSection FAIL (4 issues); anAdvancedFigureOffers passes.
- anAdvancedFigureOffers against mutant 1 (levels() drops .advanced): FAILS at the ballroom equality. Against mutant 2
  (Advanced offered for every style when any style has an advanced figure): FAILS 3 times (tango, milonga, vals).
- On HEAD 8625af7 plus the tests (export DerivedData/app-r11-export2, slot app-r11): DanceGuruTests 280 of 280 in
  40 suites, 0 failed, 0 skipped. Log DerivedData/app-r11-app2.log.

Not run: PracticeUITests. scripts/dev/ui-test.sh exits 1 in the sandbox ("could not create a simulator",
CoreSimulatorService connection refused): the script is not in sandbox.excludedCommands. Needs a run from Sahil's
terminal or the main session: scripts/dev/ui-test.sh -only-testing:DanceGuruUITests/PracticeUITests (needs new ID
if it is not done this round).
