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
