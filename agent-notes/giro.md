# giro agent notes

## 2026-12-03 round 4: turns circle the leader's axis (DG-42 follow up)

Research input (orchestrator brief): in a giro the follower circles the leader's axis, his standing foot, not the
couple's centre; the taught ideal is equal steps; no source supports a wider far side, and Sahil says the far side
width depends on the embrace, the leader, his footwork and the tempo. For the vals turn sources point to more
steps rather than bigger ones.

Change to `giro()` in scripts/content/author_steps.py: every movement end is the start hold rotated rigidly about
his standing left foot (x -0.06, y 0) by the turn angle, so her feet keep their hold distances from his axis (her
right 0.350 m, her left 0.370 m, her centre 0.355 m) and she stays square in front of his chest. The old fixed
`widen` is replaced by a named `far_side_room` argument (extra distance from his axis halfway round, eased so the
start and end stay in the hold), documented as depending on embrace, leader, footwork and tempo. With an even
number of travelling steps the last lands her right and her left closes without weight; with an odd number the
last lands her left and her right closes with weight. Both end on her right, as the hold starts.

Measured, LegClearanceTests.partnersLegsNeverMeet (min clearance over the step):
- Before (HEAD, circle round the couple's centre with widening): tango.giro.left 0.077 m, vals.turn 0.064 m.
- Before round 3 (centre circle, no widening, from agent-notes/steps.md): 0.034 m and 0.030 m.
- Axis circle, far_side_room 0, giro 7 steps: 0.080 m at beat 0.75 (leader right thigh to follower left thigh).
- Axis circle, far_side_room 0, vals 5 steps (unchanged count): 0.070 m at beat 2.30.
- Axis circle, far_side_room 0, vals 8 steps plus a close (9 beats, 3 bars): 0.074 m at beat 4.35.
No widening was needed, so far_side_room is 0 for both turns. Regenerating with the script changes only
tango.giro.left.json and vals.turn.json; every other generated file is byte for byte the same.

Vals turn step count: 6 travelling steps plus a close is 7 beats, not whole bars of 3, so it cannot be valid.
8 travelling steps plus a closing beat is 9 beats (3 bars), 45 degrees a step against 72 before. Chosen 8.
A full turn is kept; the note says close embrace couples often turn only half or three quarters.

GiroAxisTests (new) measured on the new plans: her standing foot at every movement end sits within 0.0005 m of
its hold distance from his axis and within 0.08 degrees of the bearing his chest has turned; vals.turn has 8
turning steps, largest 45 degrees.

Test: `StepTechniqueTests.turnsCircleTheLeaderAndWidenOnTheFarSide` removed and replaced by
`GiroAxisTests.turnsCircleTheLeadersAxis` (both turns) and `GiroAxisTests.valsTurnTakesSmallStepsOnEveryBeat`.
Falsified: with the HEAD tango.giro.left.json and vals.turn.json restored, both fail (giro: her foot up to 0.041 m
inside and 0.098 m outside the hold distance from his axis, up to 18 degrees off his chest; vals: up to 0.106 m
outside, 17 degrees off, a 72 degree step). New plans restored: both pass.

Whole package: 144 tests, 0 skipped, 1 failure not mine: partnersLegsNeverMeet on tango.crosswalk (0.019 m at
9.60), a sibling's step in progress in the same tree.

Teacher questions: is a full vals turn in eight steps right, or should the figure turn half or three quarters?
How much far side room do teachers want shown, if any?

## 2026-12-03 round 5: steps per turn, radius and vals timing (DG-60, DG-61)

Research read: giro-radius and vals-turn in documentation/research/2026-12-03-tango-geometry-research.json.
`giro()` in scripts/content/author_steps.py now takes named arguments: `steps_per_turn` (4 or 8 only, asserted),
`beats` (one length or a list, one per travelling step plus the close), `radius` (his standing foot to her centre;
None is the hold, 0.355 m; a smaller or larger one is eased, the first step walks in to the circle and the last walks
out, so start and end stay in the hold), `first` ("forward" or "back", which step the cycle starts on) and
`far_side_room` as before. The odd step count branch is gone. The script has a `main()` guard so it can be imported.

### Measured: leg clearance by steps per turn and radius

All from LegClearanceTests.partnersLegsNeverMeet, run on a scratch copy of the package with the variants added as
extra step files (so the siblings' tree never saw them). Tango, every movement 2 beats, far side room 0:

| steps per turn | radius (m) | clearance (m) | where |
| --- | --- | --- | --- |
| 4 | 0.30 | 0.012 | beat 4.55, leader right thigh to follower left shin |
| 4 | 0.33 | 0.040 | beat 4.60, leader right thigh to follower left shin |
| 4 | hold 0.355 | 0.054 | beat 7.55, leader left shin to follower right thigh |
| 4 | 0.36 | 0.053 | beat 7.60, leader left shin to follower right thigh |
| 4 | 0.37 | 0.050 | beat 7.60 |
| 4 | 0.38 | 0.048 | beat 7.60 |
| 4 | 0.39 | 0.046 | beat 7.60 |
| 4 | 0.40 | 0.043 | beat 7.60 |
| 4 | 0.42 | 0.038 | beat 7.65 |
| 8 | 0.30 | 0.023 | beat 8.65, leader right thigh to follower left thigh |
| 8 | 0.33 | 0.050 | beat 8.70 |
| 8 | 0.34 | 0.060 | beat 4.70 (vals timing: 0.059) |
| 8 | 0.345 | 0.064 | beat 8.70 |
| 8 | hold 0.355 | 0.074 | beat 8.70, leader right thigh to follower left thigh |

4 steps at the hold radius with far side room 0.02, 0.04, 0.06 m: 0.051, 0.049, 0.047 m. Room makes it worse.

So four steps never clear 0.06 m: the best is 0.054 m, at the hold radius, and it falls off both ways. Why (trace
of 4 steps at the hold, beats 7.50 to 7.65): a 90 degree step puts consecutive foot marks 0.59 m apart (her left at
270 degrees to her right at 0), so her pelvis sinks from 0.93 to 0.84 m and the knee of the arriving right leg bends
in to floor point (-0.08, 0.09), 0.09 m in front of his standing left foot at (-0.06, 0); bone to bone 0.054 m from
his left shin. A larger radius lengthens the stride and she sinks further (worse); a smaller radius brings her other
leg into his right leg on the far side (worse). It is the stride length of a 90 degree step at this hold, not the
radius, that limits it.

### Task 1, tango.giro.left (DG-60)

Chosen: 8 steps per turn (two forward, side, back, side cycles of 45 degrees) at the hold radius, clearance 0.074 m.
Not 4, because no radius clears. Not 8 at 0.345 m (0.064 m, the smallest radius that clears): it gains 0.01 m, is
still 0.045 m above the sourced 0.30 m, and costs the equal first and last steps; so the hold radius is kept and the
JSON note says the clearance rule and the hold set it, not a source. Both are "Choice made:" notes naming the app's
constraint.

Counts: 8 travelling steps of 2 beats plus a 2 beat close is 18 beats, 9 counts. That validates (whole counts) but
it no longer fits one 8 count phrase, and SequenceGeneratorTests.intermediateUsesIntermediateSteps went red: the
generator never placed the giro. Fixed by lengths 2, 2, 2, 2, 2, 2, 2, 1, 1: her eighth step lands on count 8 and
her left foot closes without weight in the second half of that count. 16 beats, 8 counts, as before. Clearance is
the same, 0.074 m at beat 8.70.

Cues now match the cycle: forward (left), side (right), back (left), side (right), twice, then the close without
weight. Before, 7 steps ended on "Back" and a weighted close.

Regenerated with the script: only tango.giro.left.json differs; every other generated file is byte for byte the same.

Tests (GiroAxisTests): `turnsCircleTheLeadersAxisAtAConstantDistance` (renamed, both turns; outside tolerance
tightened from 0.06 m to 0.005 m since far side room is 0), new `oneTurnIsTwoMolineteCycles` and
`tangoGiroStepsOnEachCountOfOnePhrase`. Falsified: with the HEAD tango.giro.left.json back,
`oneTurnIsTwoMolineteCycles` fails with 10 issues (8 movements not 9, step 8 cued "Close ... and change weight" where
the cycle says Side, every step 51.43 degrees, no close without weight); new file restored, it passes.
`tangoGiroStepsOnEachCountOfOnePhrase` passes on the HEAD file too, since the old giro also stepped on 8 counts: it
does not separate old from new. What it does catch is the 18 beat variant: with that file in place it fails
("durationCounts → 9.0, countsPerPhrase → 8.0"), and passes again on the 16 beat file. It pins the phrase fit, not
the step count.

Whole package after task 1: 149 tests in 18 suites, 0 skipped, 0 failures. tango.giro.left 0.074 m, vals.turn
0.074 m (unchanged file).
