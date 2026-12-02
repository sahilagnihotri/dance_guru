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
