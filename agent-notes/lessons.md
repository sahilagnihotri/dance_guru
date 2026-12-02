## lessons worker 2026-12-01

Steps are generated from a small script (kept outside the repo) and checked by `swift test --package-path Packages/DanceGuruKit`. No test pins the number or ids of bundled steps, so no test file needed editing. All steps are `reviewed: false`.

Validator facts that shaped the authoring: every step starts with leader weight on left and follower weight on right, must end in that exact shape relative to the leader's centre, and a foot carrying weight cannot move during a movement. That means a leader cannot step TO THE LEFT first (see tango.side).

### tango.weightchange (beginner, 2 counts)
- Two in-place weight changes, 2 beats each: leader left to right to left, follower right to left to right. Feet never move.
- Falsified: set the last leader weight to right. `bundledStepsHaveNoIssues` failed (plus 10 generator and solver tests that build sequences from the library), restored, 82 tests pass, 0 skipped.

### tango.side (beginner, 4 counts)
- DEVIATION from the brief, forced by the validator: the leader steps to the RIGHT first (right, close, left, close), not left first. Every bundled step starts with leader weight on the left, and a weighted foot cannot move, so a left side step needs a weight change first. The follower steps to her left first, so both travel the same way. A teacher may prefer the left-first version, which needs the step list to allow a different start weight.
- Choice: the closes draw the free foot in without taking weight, so the next side step can use the same foot. Some teachers close with a weight change instead; that cannot return to the start in four steps.
- Falsified: moved the leader's final right foot from x 0.06 to 0.18. `bundledStepsHaveNoIssues` failed, and `continuousAcrossStepBoundaries` failed with 36 jumps. Restored, 82 tests pass, 0 skipped.

### tango.rebote (beginner, 2 counts: 2 + 1 + 1 beats)
- Leader: forward right, rebound back onto left, close right without weight. Follower mirrors (back left, forward right, close left).
- Choice: the rebound steps back a little past the start (0.15 m), so the couple ends one small step back, same shape. Teachers vary on whether the rebound stays in place or travels. The rebound and the close are one beat each so it reads as a bounce; the forward step is a full count.
- Falsified: final leader weight set to right. `bundledStepsHaveNoIssues` failed (endShapeDiffers for the leader) and 6 generator tests failed with cannotFillPhrase. Restored, 82 tests pass, 0 skipped.

### tango.walk.back (beginner, 4 counts)
- Leader walks back right, left, right and closes left; follower walks forward left, right, left and closes right. Steps 0.35 m, same as tango.walk reversed.
- Falsified: final leader weight set to right. `bundledStepsHaveNoIssues` failed plus 10 generator and solver tests. Restored, 82 tests pass, 0 skipped.

### tango.crosswalk (intermediate, 6 counts: 2,1,2,2,2,1,2 beats)
- Sequence: walk (leader right, follower left), leader closes left with a weight change while the follower stays on her left (both on left foot = cross system), three cross walks (right/right, left/left, right/right), leader closes left with weight while the follower stays on her right (back to parallel), follower closes left without weight.
- Choices a teacher should check: this is intermediate (set by the brief); the entry and exit weight changes are one beat each; the leader's change is a close (feet together) rather than an in-place change; the follower holds weight on the same foot during each change, which is how this is usually described but not verified with a teacher.
- A test pins the intermediate ids: `intermediateUsesIntermediateSteps` failed (seen ids included tango.crosswalk) until I updated it in `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Sequence/SequenceGeneratorTests.swift`. Each later intermediate step needs the same one-line update.
- Falsified: final follower weight set to left. `bundledStepsHaveNoIssues` failed with endShapeDiffers(follower), plus 3 generator tests. Restored, 82 tests pass, 0 skipped.

### tango.ocho.cortado (intermediate, 4 counts, open embrace)
- TECHNIQUE IS AMBIGUOUS, a teacher must check this one. Version authored: count 1 leader steps back right with chest turned, follower pivots and steps forward with the left (same as the first ochos.forward count); count 2 is the cut: leader changes weight onto the left and straightens the chest, follower pivots back square and changes weight onto the right in place; count 3 walk (leader right forward, follower left back); count 4 close with weight. I did not find a way to verify the exact feet from sources in this environment, so this is the outline I believe is most commonly taught, stated as a choice in the step's teaching notes.
- Test pin: updated the intermediate id list in `SequenceGeneratorTests.swift` again.
- Falsified: final follower weight set to left. `bundledStepsHaveNoIssues` failed plus 3 generator tests. Restored, 82 tests pass, 0 skipped.

### milonga.side (beginner, 2 counts: four 1 beat steps)
- Same pattern as tango.side (leader right first, no weight closes), one step per beat so it fits 2 milonga counts (4 beats).
- Test pin: `fillsPhraseWithPausesWhenFewSteps` pins the milonga beginner ids; added milonga.side to it (`SequenceGeneratorTests.swift`).
- Falsified: moved the leader's final right foot from x 0.06 to 0.18. The solver tests `feetStayOnTheirMarksAtMovementEnd` and `pelvisOverWeightedFootAtMovementEnd` failed naming milonga.side (the run output was truncated before I could read the `bundledStepsHaveNoIssues` line, but the identical mutation fails it for tango.side). Restored, 82 tests pass, 0 skipped.

### vals.side (beginner, 4 counts: four 3 beat steps)
- Same pattern again, one step per bar like vals.walk (12 beats = 4 counts of 3).
- Falsified: moved the leader's final right foot from x 0.06 to 0.18. `bundledStepsHaveNoIssues` failed with notCollected and endShapeDiffers for both roles, plus the solver tests naming vals.side. Restored, 82 tests pass, 0 skipped.

### Summary and concerns for a teacher
- Test count stays 82 throughout, because steps are data. 0 skipped on every clean run. Two tests pin id lists (`intermediateUsesIntermediateSteps`, `fillsPhraseWithPausesWhenFewSteps`) and were updated; the vals and beginner tango lists are not pinned.
- Validator concern, not changed: the rule that every step ends in the exact start shape including weight (leader left, follower right) makes a leader-left-first side step impossible without an extra weight change. Real tango teaches both. Authoring is possible, but the lesson list cannot express a figure that begins on the other foot.
- Teacher checks needed: tango.ocho.cortado (technique outline), tango.crosswalk (timing and the leader's closing change), tango.rebote (travel of the rebound), and the closes without weight in all side steps.
- Technique choices were stated in each step's teaching notes where ambiguous.

## lessons worker 2026-12-02 (DG-35, DG-36 design)

- Plan written to `documentation/plans/2026-12-02-embrace-and-walk-lessons.md`. Design only, no code, no tests run.
- Facts read from the code: `Step.embrace` is never read; `HumanRetarget.embrace` always returns close embrace targets, so the ochos draw close embrace arms; every step's follower starts at y 0.35 and `allStepsStartInTheSameShape` pins it; teaching notes are never shown in the app; the mannequin has no arms.
- Decisions: a lesson is a step with an optional `kind: lesson`; lessons are excluded from the generator (needs a one line change in `Sequence/SequenceGenerator.swift`, outside my paths); lessons listed for every style in a "Technique" section; close and V share the close arm targets, open gets its own; chest projection is not modelled (cue text only).
- Estimate, not measured: with pelvises 0.35 m apart and a back half depth of 0.11 m, the close embrace chest gap is about 0.13 m. Commit 3 measures it before the open embrace numbers are chosen.
- Technique sources were web pages (listed in the plan), not a teacher. Where they differ, the plan names the choice drawn.

## lessons worker 2026-12-02 (motion: open embrace and blending)

- Measured close embrace start: pelvis to pelvis 0.350 m, shoulder to shoulder 0.356 m on both the closed and open side. The plan's 0.13 m chest gap estimate was for chest surfaces, not shoulder joints; the shoulder figure is what the code can measure.
- Close embrace: the leader's right hand sits on the follower's blade in 1537 of 1568 sampled frames.
- Open embrace targets: leader's right hand round her back at blade angle -60 degrees, 0.06 m below her shoulders; follower's left hand on the outside of his right upper arm, 0.35 of the way down, palm toward the arm.
- Open lesson distance: the follower's feet at y 0.42, not the planned 0.45. At an extra 0.10 m the leader's hand (arm 0.251 + 0.243 m) slides round to her side. At 0.07 extra his hand is 0.05 m behind her centre line.
- At that distance the travelling ocho frames miss the open targets by up to 0.085 m, so the reach test checks only standing frames there. The existing open figures stay at 0.35 m and miss by at most 0.015 m.
- Blend across an embrace change: half a beat either side of the boundary. Worst hand move per 0.01 beat across close to open is 0.0019 m; with the blend forced off it is 0.19 m.
- Falsified: skipping the open targets failed the upper arm and shoulder blade tests; flipping the blade angle to +60 failed the shoulder blade test (hand 0.0 m below her shoulders); forcing t to 0 failed the boundary test; returning a at t 1 failed the endpoints test. All restored, 120 tests in 13 suites pass, 0 skipped.
- Main already committed the generator exclusion in 1045748, so lesson JSON can land.

## lessons worker 2026-12-02 (embrace lessons)

- Three lessons in `Resources/steps/tango/`: `tango.lesson.embrace.close`, `.open`, `.v`. Each is 5 movements of 2 beats: hold on the leader's left, on his right, on his left, a small weight change to his right and back. `kind: lesson`, `reviewed: false`, a cue per role per movement, notes with a "Where teachers differ" line.
- Measured shoulder gaps (closed side / open side): close 0.356 / 0.356 m, open 0.425 / 0.425 m, V 0.289 / 0.489 m. The V is both torsos turned 15 degrees (leader +15, follower 165) with his feet turned too.
- `apart()` in HumanRigTests now widens figures only, since the open lesson already stands at its own distance and widening it again slid his hand to her side. The shoulder blade test now also checks every frame of the open lesson (32 frames).
- Falsified: V with no turn (gap difference 0.017) and turned the wrong way (difference -0.163) failed `embraceLessonsDistance`; a blank follower cue failed `embraceLessonsCuesPerRole`; aiming the pelvis check at the unweighted foot failed `lessonsPelvisAndFeet` (0.12 m off, 30 issues). All restored, 124 tests in 13 suites pass, 0 skipped.

## lessons worker 2026-12-02 (walk lesson)

- `tango.lesson.walk`: 7 movements of 2 beats, 7 counts. The plan said "7 x 2 beats + 1 hold = 8 counts", but movement 1 already is the hold, so it is 7 counts; the validator accepts any whole count. Plan corrected.
- Phases: hold collected, extend (free foot 0.35 m, weight unchanged), weight arrives (feet still), collect, then the same on the other foot. The couple travels 0.70 m toward +y and ends in its start shape. Chest leading is in the cues only.
- `walkLessonPhases` falsified by merging each extend and arrive into one movement (5 movements): weights, counts and the movement count all failed. A `#require` on the movement count stops it crashing on an index when the lesson is short. `embraceLessonsCuesPerRole` now requires the walk instead of skipping it.

## lessons worker 2026-12-02 (Learn list and Learn screen)

- `StepCatalog.steps` returns figures only; `StepCatalog.lessons(in:)` returns every lesson for every style, in the order close, open, V, walk, with any unlisted lesson last by name. The list has a "Technique" section (`steplist.lessons`) above "Steps" (`steplist.steps`); lesson rows read "Lesson, N counts" and keep the `step.<id>` identifier.
- LearnView shows the embrace under the cue (`learn.embrace`) and a Notes disclosure (`learn.notes`, notes `learn.note.<i>`), open for lessons and closed for figures. Teaching notes were never shown before this.
- Falsified on My Mac: dropping the `!isLesson` filter failed `lessonsAreListedSeparatelyForEveryStyle` for the three tango levels; the stub `lessons` returning nothing failed both lesson list tests; naming V "Open embrace" failed `lessonRowsSayLessonAndLearnNamesTheEmbrace`. Restored: StepListTests, LearnLayoutTests and LearnSessionTests, 26 tests in 3 suites pass.

## lessons worker 2026-12-02 (renders of the embrace lessons)

- `FigureRenderTests.renderEmbraceLessons` writes `lesson-<close|open|v>-<front|side>.png` into the test container's tmp `figure-renders`. It asserts only that the figures are in the picture; the rest is a visual check.
- Looked at them: close, side view: the chests touch, his right arm round her back, her left arm over his right, the joined hands raised at about shoulder height. Open, side view: a clear gap between the torsos, the same arm frame reaching across it, feet further apart. V, front (from behind the leader): the follower sits toward his right side with her body angled in, the joined hands out on his left.
- Seen in the renders: the arms are the same static frame throughout each lesson, and the leader's right hand sits a little high on her back in the close embrace. Both are within what the plan defers (static arms; teacher review).
- The Learn screen first hid the notes because `.accessibilityIdentifier("learn.notes")` on the DisclosureGroup replaced each note's own identifier. It is on the label now. Found by dumping the UI tree from the UI test to a scratch file.
- UI tests on the shared simulator flake while the sibling runs its suites (load average reached 198); runner "killed before establishing connection" and 5 second waits timing out were both seen. The lesson UI test waits up to 15 seconds.

## lessons worker 2026-12-02 (Learn UI test)

- `LessonUITests.testEmbraceLessonShowsNotesAndEmbrace` on the iPhone simulator: Technique header, open embrace row says "Lesson", `learn.embrace` reads "Open embrace", `learn.note.0` non-empty and on screen, `learn.cue` non-empty.
- It failed first for a real reason: the `learn.notes` identifier sat on the DisclosureGroup and replaced the notes' own identifiers. Moved it to the label; the dumped tree then showed `learn.note.0` to `learn.note.3`.
- Falsified: starting lessons with the notes collapsed failed it; restored, it passes. LessonUITests, LearnScreenUITests (2), SpeedControlUITests and FigureSettingUITests pass when the simulator is not shared; under the sibling's concurrent runs (load average up to 237) runners were killed before connecting and SpeedControl and FigureSetting each failed once, then passed on a quiet rerun.

## lessons worker 2026-12-02 (review findings)

- Finding 1, the drawn couple and each lesson's embrace: confirmed. No test checked that `CoupleScene.update` poses the step's own embrace. Added `HumanFigureTests.sceneDrawsEachLessonsEmbrace` (close, open, v): the follower's `hand_l` and the leader's `hand_r` sit within 0.02 m of that embrace's targets, and in the open lesson more than 0.05 m from the close targets (the leader's hand_r is only 0.094 m from them, so 0.1 was too strict). Falsified by making the scene always ask for `.close`: 4 failures over the three cases. Commit 6758254.
- Finding 4, lesson renders from views that hide a partner: confirmed. Follower pixels from the front (0 degrees): close 1322, open 995, v 3714; from 45, 90 and 315 degrees, 7000 to 13000. `renderEmbraceLessons` now renders closed side (45), side (90) and open side (315) and requires each partner to cover more than 4000 pixels, counted by rendering with and without that figure. Measured: leader 8878 to 17741, follower 7071 to 12404. Falsified by going back to front and side: all 3 cases failed. Looked at `lesson-v-open-side.png`: the joined hands are visible. Commit 5a32f1c.
- Finding 3, the open embrace note: confirmed. The open lesson stands 0.42 m apart, 7 cm more than close (gaps close 0.356, open 0.425, V 0.289 / 0.489), and that is the limit of the figures' reach with his hand on her shoulder blade, not a technique choice. The note now says so and tells the dancer to ask a teacher. Added `openLessonNoteNamesTheReachLimit`; it failed on the old note (the "Where teachers differ" prefix and no "7 cm"), passes on the new one. Commit 059ee39.
- CORRECTION to the renders entry above: "Open, side view: a clear gap between the torsos" was wrong. In the 45 degree view of the open lesson the chests nearly touch. Whether real open embrace spacing is much wider than 0.42 m needs a teacher.
- Finding 2, leader's leg through the follower in the walk lesson: partly confirmed, not fixed. At beat 4 his right foot is at (0.06, z -0.35), right under her left hip joint (0.051, 0.87, -0.35). Measured bone to bone leg clearance (refit to HumanRig): 0.000 to 0.006 m in 26 of 30 steps, tango.walk and basic8 included; only static steps keep 0.068 to 0.153 m. The near touches are knee to knee: standing knees bend forward about 0.18 m when the pelvis drops for a wide stance (0.926 to 0.892 m) and both partners' knees meet near z -0.18. Shortening his extension to 0.30, 0.25, 0.20, 0.15 or 0.10 m left the minimum at 0.002 to 0.003 m, so the data change suggested would not fix it. His leg line stays 0.274 to 0.291 m from her hip line, so it does not pass through her pelvis. The cause is the solver's knee geometry and pelvis drop, which belongs to the solver, and how far he extends before she transfers is a teacher question.
- Finding 5, UI test flakiness: the failures seen are the shared simulator. Load average 63 at 19:51; three runs in a row ended "DanceGuruUITests-Runner encountered an error (Test crashed with signal kill before establishing connection)", while xcresult bundles from other runs (the sibling's) appeared between mine. The fourth run connected and LessonUITests passed; `testFloorModeOpensAndExplainsWhenThereIsNoCamera` stopped at "Wait for se.agnihotri.danceguru to idle" with no assertion message, the session cut off from outside. Not a test defect; it needs one simulator per worker.
- Finding 5, more evidence: my LearnScreenUITests runs started 19:52:53 and 19:55:00 each overlapped another xcodebuild test session on the same DerivedData and simulator (bundles started 19:52:35, 19:54:37 and 19:55:25). The 19:55:00 run of `testFloorModeOpensAndExplainsWhenThereIsNoCamera` alone stopped at "Synthesize event" for the first tap, 4 s in, with no assertion message, and was reported failed 30 s later. The same suite's other test passed in the combined run. App unit suites (38 tests in 6 suites) and the package (126 tests in 13 suites) pass, 0 skipped.
