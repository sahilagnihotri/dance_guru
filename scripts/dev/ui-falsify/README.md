# UI falsification (DG-74, DG-105)

A passing UI test proves nothing until it has been seen failing. Each script here breaks, in the app source,
exactly the behaviour one UI test covers, runs that one test through `scripts/dev/ui-test.sh`, puts the
source back whatever happens, and prints whether the test FAILED as expected.

Run them from a normal terminal at the repo root, one at a time (each takes the UI test lock):

| Script | Test it falsifies | Mutation |
|---|---|---|
| `scripts/dev/ui-falsify/learn-milonga.sh` | `LearnScreenUITests/testPickingMilongaOnLearnListsTheTraspie` | the style menu ignores a pick |
| `scripts/dev/ui-falsify/practice-level.sh` | `PracticeUITests/testChangingTheLevelOnPractice` | every level is offered, Advanced too |
| `scripts/dev/ui-falsify/outfit-pickers.sh` | `OutfitSettingUITests/testDressAndShoesPickersRepaintTheFollower` | the follower always wears the standard outfit |
| `scripts/dev/ui-falsify/end-to-end-menus.sh` | `EndToEndUITests/testLeaderPractisesTwoPhrasesOfTangoAndFindsTheVideoInTheLibrary` | the style menu value drops the dance ("Ballroom: Tango" reads "Tango") |
| `scripts/dev/ui-falsify/record-style-menu.sh` | `MusicUITests/testRecordSheetOffersBallroomTango` | the record sheet style menu ignores a pick |
| `scripts/dev/ui-falsify/tempo-hint.sh` | `PracticeUITests/testBuiltInRhythmShowsTheCompetitionTempoOnlyForBallroomTango` | the built in rhythm never shows a tempo hint |
| `scripts/dev/ui-falsify/all-songs.sh` | `MusicUITests/testAllSongsToggleShowsASongOfAnotherStyle` | the every style toggle changes nothing |

Each ends with one of:

- `RESULT: ... FAILED with the behaviour broken, as expected` (exit 0): the test covers the behaviour.
- `RESULT: ... PASSED with the behaviour broken` (exit 1): the test does not cover it. Fix the test.
- `RESULT: inconclusive` (exit 2): build or launch error, read the log named above it.

Options on every script:

- `--dry` applies the mutation, prints the changed line, restores, and checks the file is back. No build, no test.
- `--build-check` applies the mutation and runs `build-for-testing` to prove it compiles, then restores. Run it
  bare in a terminal; the Claude Code sandbox cannot reach the simulator service (not checked there).

Safety:

- A mutation is one exact string replacement, undone by the reverse replacement, never `git checkout` of the
  file, so someone else's uncommitted edits in the same file survive. It refuses to run when the text is not
  found exactly once (the source moved: update `OLD` in the script).
- A mutation left by a killed run is undone on the next run. The restore also runs on Ctrl-C and on failure.
- Afterwards `git status` should show no change in `App/Sources`. If a script prints `WARNING ... not back`,
  undo by hand with the text it prints.
