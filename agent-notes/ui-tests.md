# ui-tests worker notes (DG-105, DG-74)

2026-12-04
- DG-105: three tests added, UI targets build (build-for-testing, bare). MusicUITests.testRecordSheetOffersBallroomTango (record sheet menu, `music.recordStyle`, picked by label, last "Tango"), MusicUITests.testAllSongsToggleShowsASongOfAnotherStyle (records a Ballroom song, Practice on Argentine tango hides it until `practice.allSongs`), PracticeUITests.testBuiltInRhythmShowsTheCompetitionTempoOnlyForBallroomTango (`practice.tempoHint`). None has been run: only Sahil runs UI tests.
- Assumptions to watch in the first run: the record sheet menu value reads "Tango" before the pick and "Ballroom tango" after (SongStyleMenu accessibilityValue); the song row label contains "Ballroom tango" when every style is shown; `practice.allSongs` is exposed as a switch.
- DG-74: scripts/dev/ui-falsify/*.sh, one per test, shared lib.sh. Mutations are exact string swaps restored by the reverse swap, not git checkout, because siblings edit App/Sources/Music and Practice with uncommitted changes. Dry run of all seven: applied and restored, same diff before and after. `--build-check` could not run in the sandbox (simdiskimaged unreachable), so compile of the mutations is unverified; Sahil can run `--build-check` bare.
- A mutation whose new text contains the old text breaks the state check (all-songs first draft); NEW must not contain OLD.
