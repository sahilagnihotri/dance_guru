# mus-d notes

## 2026-12-03 mus-d: item 1, Add back keeps a tapped beat
Cause: UnlistedRecordingsView.addBack calls SongRecordingModel.analyseAndName, which ran MusicLibrary.apply(grid, corrected: false): it rewrote <name>.beats.json and removed <name>.tapped.
Fix: analyseAndName itself now checks first: with files.isCorrected(name) and a grid that reads back, it applies that grid again with corrected: true (bpm and duration from it, marker kept) and goes straight to naming. Every caller gets it; a new recording or import never has a marker, so nothing else changes.
Test: MusicUnlistedTests.addingBackKeepsATappedBeatAndAnalysesAnUntappedOne (a 97 BPM tapped grid on 120 BPM synth: bpm stays 97, decoded grid equal, marker kept, named by FakeMatcher; a second file with the same grid and no marker is analysed to about 120 and has no marker).
Falsified: replaced the isCorrected check with `false`: the new test failed (3 failure lines); restored: MusicUnlistedTests, MusicRecordingModelTests, MusicImportTests pass (-quiet, 0 failing).

## 2026-12-03 mus-d: item 2, trim copy matches the outcome
Cause: the footer and confirmation used beatNote(files.isCorrected(name)), but the trim keeps the tapped grid only when the grid reads back and shifted(...) keeps 8 or more beats in the range.
Fix: SongTrim.tappedGrid(for:files:) (marker plus readable grid) and SongTrim.beatOutcome(tapped:range:) (nil or shifted nil gives foundAgain). SongTrim.trim uses that function to decide whether to pass the tapped grid, and TrimSongView reads the tapped grid once on appear and shows beatNote(beatOutcome(tapped, chosen range) == .tappedBeatKept) in both the footer and the dialog, so the copy changes as the sliders move. The old beatOutcome(for:files:) now takes the range.
Tests (MusicTrimTests): theBeatDecisionFollowsTheChosenRange (half second grid: 10 to 13 has 7 beats, found again; 10 to 13.5 has 8, kept; nil grid found again), aTapMarkerWithAnUnreadableGridIsNotSaidToBeKept, aTappedGridWithTooFewBeatsInTheRangeIsFoundAgainAsTheCopySaid (decision and real trim both say found again, marker cleared).
Falsified: (a) decision ignoring the range: theBeatDecision... and aTappedGridWithTooFew... failed; (b) marker alone treated as a usable grid: aTapMarkerWithAnUnreadableGrid... failed. Restored: MusicTrimTests and MusicBeatTapTests pass (-quiet, 0 failing).

## 2026-12-03 mus-d: item 3, the Settings count refreshes
Cause: UnlistedRecordingsRow computed the count in body from a directory listing; its only observed dependency was @Query songs, so a delete in the child (a file change, no record change) left "1" on the row.
Fix: the count is @State, recounted on onAppear (including the return from the list), on a change of the songs' file names, and through a `changed` closure the list calls after every delete or add back.
Test: no model to unit test (the count is UnlistedRecordings.find(...).count, already covered by MusicUnlistedTests). Covered by the UI test added with items 4 and 5 (seeded unlisted recording, row shows 1, delete, back, row shows None). Falsify that UI test by computing the count in body again (the old code) and dropping the `changed` call.

## 2026-12-03 mus-d: item 4, a -ui-testing launch empties tmp/UITestMusic
DanceGuruApp.swift (LaunchOptions) is outside my paths, so the clear lives in SongFiles.forLaunch(uiTesting:): a `static let` closure runs once per process on the first UI test use of the folder (PracticeView, MusicFactory and the list all go through forLaunch). SongFiles.clearUITestFolder(_:) deletes only what is inside the folder: it refuses a folder not named UITestMusic and a folder that is a symbolic link, keeps the folder, removes inner links as links. A launch argument `-ui-unlisted-recording` (SongFiles.uiTestUnlistedFlag) then writes one 12 s synth tango, unlisted-ui-test.m4a, with no record, for the UI test of items 3 and 5. First seed was untrimmed RhythmSynth output (lead in plus tail, measured outside 11 to 13 s); now cut to exactly 12 s.
Tests (new MusicUITestFolderTests, all in a per test temporary directory): clearsEverythingInsideTheFolderAndNothingBesideIt (nested files and a link removed; a file beside the folder and the link's target outside survive; folder kept), refusesAFolderWithAnotherName, refusesAFolderThatIsALink, aMissingFolderIsNotAnError, theSeededRecordingIsListedAsNotInTheLibrary (12 s within 0.2).
Falsified (only temporary directories reachable): removed the name guard, disabled the link guard, and skipped .json items in the clear: clearsEverything..., refusesAFolderWithAnotherName, refusesAFolderThatIsALink failed; restored, 5 pass. MusicRecordingModelTests still pass.
UI test tightened, NOT run (rules): MusicUITests.testSettingsOffersRecordingsNotInTheLibrary now requires unlisted.none and no unlisted.row on a fresh launch. Falsify: make forLaunch skip the clear and run it after a test that records a song (or set the -ui-unlisted-recording argument): unlisted.none never appears. build-for-testing compiles the UI target.

## 2026-12-03 mus-d: item 5, the row id no longer hides the buttons' ids
Cause: .accessibilityIdentifier("unlisted.row") on the row's VStack is applied to its children (a plain stack is not an element), so the buttons lost unlisted.add and unlisted.delete.
Fix: .accessibilityElement(children: .contain) before the id: the row is a container named unlisted.row and the buttons keep their own ids.
UI tests added, NOT run (rules; build-for-testing compiles them): MusicUITests.testAnUnlistedRecordingCanBeDeletedAndTheCountFollows (launch with -ui-unlisted-recording; Settings row shows 1; unlisted.add and unlisted.delete found by id; delete and confirm; unlisted.none; back; row shows None) and testAnUnlistedRecordingCanBeAddedBack (unlisted.add by id; message starts "Added"; unlisted.none; back; row shows None). These also cover item 3.
Falsify: (a) remove .accessibilityElement(children: .contain): the id lookups fail; (b) for item 3, compute the count in body again and remove the `changed` calls: the row keeps "1" (if SwiftUI happens to redraw the row on the way back this may still pass; then item 3 rests on onAppear and the closure and the UI run will say which).
UNSURE until the UI run: whether XCUITest exposes the LabeledContent value as the row's label suffix, value or a child static text; the helper unlistedRow(_:shows:) accepts any of the three.

## 2026-12-03 mus-d: final run
All 14 Music* suites plus PracticeTimelineTests and ScreenHostTests, no -quiet, My Mac id, DerivedData/mus-d: "Test run with 110 tests in 16 suites passed after 21.082 seconds", ** TEST SUCCEEDED **; the summary line reports no skips. build-for-testing (app, unit and UI targets) succeeds.
