
## app-r12 2026-12-05

DG-50: added MusicUITests/testImportButtonShowsTheFilesPickerAndCancelReturns (opens the picker via music.import, finds Cancel, cancels, checks list and row count unchanged). Not run (UI tests are main's). Uses no new seam. Picking a file is NOT covered: App/Sources has only `-ui-testing`, `-ui-unlisted-recording` flags and no import seam. Proposed seam for main (optional, app change): in MusicLibraryView, when LaunchOptions.current.isUITesting and arguments contain "-ui-import-fixture", the import button calls model.importFile(<synth m4a written under temporaryDirectory>) instead of setting importing = true. That would test the import pipeline but not the picker, so DG-50 would stay open for the picker part on the real picker.
Risk: if the picker's Cancel is not in the app tree on iOS 27, the test fails at "the Files picker is shown"; the failure tree then names the real button (may be a hosted remote view).

DG-130: `flip` now tries a tap at dx 0.9 (knob end) then 0.7, each waiting 3 s for the value, so a missed tap does not fail unless both miss. If both miss, suspect the app (Toggle in PracticeView line 218). Reviewed falsify scripts: all-songs.sh mutates PracticeView.songs (showAll ? songs : filter -> filter && true), record-style-menu.sh mutates SongRecordView style closure; both OLD strings are present exactly once (--dry checked below).

Commands for main (bare, in a terminal, one at a time):
  scripts/dev/ui-test.sh -only-testing:DanceGuruUITests/MusicUITests/testImportButtonShowsTheFilesPickerAndCancelReturns
  scripts/dev/ui-test.sh -only-testing:DanceGuruUITests/MusicUITests/testRecordSheetOffersBallroomTango
  scripts/dev/ui-test.sh -only-testing:DanceGuruUITests/MusicUITests/testAllSongsToggleShowsASongOfAnotherStyle
Falsify (expect "FAILED with the behaviour broken"):
  scripts/dev/ui-falsify/record-style-menu.sh
  scripts/dev/ui-falsify/all-songs.sh
Import picker falsify (manual): delete the `.fileImporter(...)` modifier in App/Sources/Music/MusicLibraryView.swift, run the import test, expect it to fail at "the Files picker is shown", restore.
