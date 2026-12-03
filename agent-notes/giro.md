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
