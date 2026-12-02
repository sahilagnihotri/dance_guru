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
