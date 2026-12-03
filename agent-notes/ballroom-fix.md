# ballroom-fix: verifier findings on DG-66

## 2026-12-03

### 1. App unit target could not launch (bundle id in use)
Did not reproduce. The first run of `-only-testing:DanceGuruTests` (DerivedData/ballroom-fix, 16:23) launched the host and ran 225 tests in 37 suites. The process holding the bundle id earlier must have exited. Final run after both fixes: 225 tests in 37 suites passed, no skips reported by `scripts/dev/last-test-summary.sh`.

### 2. Picker grouping falsification was inconclusive
Now conclusive. Scratch edit: `.reversed()` on the result of `DanceChoice.sections()`. DancePickerTests: `menuGroupsEveryStyleUnderItsDance` failed (lines 11, 12) and `ballroomTangoHasItsOwnSectionAndDistinctNames` failed (lines 25, 27, 28, 29), 6 issues in 7 tests. Restored, 7 of 7 pass.

### 3. Compact picker label read "Tango" for both tangos (commit 16d1022)
Real. `DanceChoice.title(_:compact:)` now uses `DanceChoice.name(style)` on a narrow screen: "Ballroom tango", "Milonga", "Tango" (Argentine). `labelNamesTheDanceUnlessNarrow` now expects "Ballroom tango" and checks that the compact labels are all distinct. Falsified: the new test compiled against the old `title()` failed at lines 48 and 54. With the fix, it passes. The accessibility value still uses the full title, so UI tests that read it are unaffected.

### 4. Rock turn step 4 did not travel as cued (commit cbf8cf1)
Real, confirmed from the JSON. Leader LF on "Small step back with your left" travelled 0.06 m forward. Follower RF on "Small step forward with your right" travelled 0.27 m sideways and 0.11 m back. Same in the side step figure, which reuses `rock_turn()`.
Fix in `scripts/content/author_steps_ballroom.py`:
- l4 is now 0.12 m behind the left foot's own position, not placed from the right foot.
- The follower's half came from the model, not from l4. Each follower foot is placed from its paired leader foot in the couple frame, so the eighth of a turn on the rock moved the 0.32 m hold offset and dragged her next free step about 0.25 m sideways. New `move(..., pair_a=)` places the follower's step 2 right foot in the -80 degree frame. The syllabus still turns the leader's feet on step 3, and that is unchanged.
- Leader step 2 side distance went from 0.25 to 0.30 m, so the follower's step 2 right foot lands 0.14 m straight in front of her left instead of crossing it.
Result: leader step 4 travels 0.12 m back. Follower step 4 travels 0.12 to 0.13 m forward and 0.06 m to the side.
New test `BallroomFigureTests.travelCuesMoveTheFootThatWay` covers 30 travel cues across all ballroom figures. A cue naming a direction of travel must move that foot at least 0.08 m that way, and more along it than across. Falsified: with the old JSON restored it failed on exactly the four reported steps (rock turn movement 4 and side step movement 6, leader and follower). Leg clearance minimum after the change: 0.062 m for both figures, against the 0.06 m rule, which is unchanged.

Gaps left open, not fixed here:
- Follower step 2 is cued "Right foot forward and a little to the side" but now lands straight in front (side 0.00 m). It was 0.12 m to the side before. A fully syllabus-faithful turn would need the follower's feet modelled independently of the leader's frame.
- Follower step 3 is cued "Rock back onto your left" while the left foot moves about 0.34 m back and to the left. The syllabus has the lady's step 3 as "LF back and slightly left", so the movement is right but the word "rock" undersells it.
- The travel test skips cues of the form "X foot forward and ..." or "to the side and a little back". Those describe where the foot lands beside the standing foot, and their travel can legitimately run the other way.

Totals at the end: package 172 tests in 22 suites passed. App unit target 225 tests in 37 suites passed. No skips seen.

## 2026-12-04, DG-94

### 1. Open reverse turn step 1 in CBMP (commit 5a75737)
Before (from the committed JSON): leader LF landed at (0.013, 0.145), 0.047 m short of his RF line (x 0.06). Follower RF landed at (0.002, 0.549), 0.118 m to her right of her LF line (x 0.12).
Fix in `scripts/content/author_steps_ballroom.py`: step 1 no longer places his left from the couple centre and her right from his left in a 10 degree frame. His left goes straight forward from his right foot's line and her right straight back along her left foot's line (`STEP1_FORWARD 0.145`, `STEP1_BACK 0.23`, `STEP1_CROSS 0.0`). The forward and back distances keep the old landing depth. `STEP1_FRAME` and `STEP1_AHEAD` are gone; `ORT_FRAMES[1]` now only feeds the centre travel to step 2.
After: leader LF (0.06, 0.145), exactly on his RF line, travels 0.188 m. Follower RF (0.12, 0.55), exactly on her LF line, travels 0.259 m. Steps 2 to 6 unchanged in the JSON. Step 3 travel: his LF 0.415 m, her RF 0.326 m. Longest travel in the figure 0.551 m (step 5, follower RF, unchanged). Partner centre gap 0.217 to 0.367 m.
Leg clearance (LEG_TRACE run): step 1 window minimum 0.095 m at beat 0.30, step 2 0.086 m at beat 1.70. The figure's minimum is still 0.061 m at beat 5.70 (step 5), unchanged. Hand reach: embrace tests report the worst miss 0.016 m (tango.ochos.back), none over 3 cm.
No clash, so CBMP was reached fully rather than approximated.

New test `BallroomFigureTests.openReverseTurnStepOneIsInCBMPForBoth`: the moving foot at most 0.01 m short of the standing foot's line for both, and each foot travels at least 0.1 m the cued way.
Falsified twice:
- Old JSON (regenerated from the HEAD script): FAILED, leader 0.047 m short, follower 0.118 m to her right, the verifier's numbers.
- `STEP1_CROSS = -0.02` (2 cm short): FAILED, 0.020 m on both. So the 1 cm bound bites.
- Restored: PASS. Fresh generation into a scratch dir is byte identical (`diff -r`) to the committed ballroom JSON.

### 2. Step.endsTurnedBy doc comment (commit 9f833d2)
Now: 135 for the back corte's three eighths to the left, 270 for the open reverse turn's three quarters. Comment only.

Package suite after both: 185 tests in 22 suites passed, 0 failed, no skips or known issues reported. App unit target not run (data and test only change inside DanceGuruKit).
