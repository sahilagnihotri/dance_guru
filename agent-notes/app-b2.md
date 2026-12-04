# app-b2

## 2026-12-04: workflow B app follow ups

- DG-57 (919724a): `UnlistedCount`, an `@Observable` counter in UnlistedRecordingsView.swift, holds the count; `UnlistedRecordingsRow` takes `files:` (default as before) and an optional `counter:`. Test `MusicUnlistedTests.settingsRowCountFollowsTheFolderWhenTheListReportsAChange` hosts the row over a temp folder: "1", delete, recount as the list's `changed` does, "None".
  - Measured: a hosted Form's rows never ran onAppear in a unit test window; the row sits in a VStack. The accessibility tree of a hosted view read empty, so the check reads `counter.label`, which only the hosted row fills in.
  - The test calls `counter.recount()` directly, the same call the row passes to the list as `changed`; it does not drive the list itself.
  - Falsified: count back into body (no counter updates) failed at "1"; `recount()` made a no-op failed at "None". Restored: green.
  - A run filtered by a Swift Testing function name without "()" ran nothing and looked green. Filter by suite.
- DG-128 (3762f26): RootView merges duplicates on `.task(id: songs.map(\.audioFileName))`. Test `rootMergesTheOldRecordWhenItArrives` hosts the root on the role choice screen. Falsified by removing the root task: count stayed 2. Settings keeps its own call.
- DG-75 tidy (6234626): `Outfit.migrate` now runs once from RootView `.task(id: allSettings.first?.persistentModelID)`, with `legacyDefaults` moved from SettingsView to RootView. Removed from SettingsView and CoupleView. UI test comment fixed. Test `OutfitTests.theRootMigratesTheOldChoiceOnLaunch`; falsified by removing the root call (both expectations failed). Root hosting tests pass a throwaway defaults suite, never `.standard`.
- DG-134 (57a4b8c): the live namer test built `SynthCapture()` with the default permission source, the device's real record permission. Read from code, not reproduced on the iPhone 17 simulator: undetermined means `requestPermission` awaits a prompt, denied means `.micDenied` and `isRecording` false, which matches both reported symptoms. Now `SynthCapture(permission: { .granted }, request: { true })`, `#require(m.isRecording)` with the state in the message, and `.timeLimit(.minutes(1))`.
  - Falsified: permission `.denied` failed in 0.009 s with "did not start recording (state .micDenied)". A request that never resumes (a continuation never called) was cut by the time limit at 60 s, run ended at about 90 s.
  - Not checked: the simulator "reconfig pending" log; the fixed test was not run on the simulator.
- check-paint-clothes.sh (2ce76e7): header now says six quads, 80x80, skin tone 200 150 120, grey back band. Script run: 19 PASS, "all passed", exit 0.
- Full DanceGuruTests on My Mac: 277 of 277 passed in 40 suites, 0 failed, no skipped lines in the summary; the four new or changed tests are in the result bundle.
