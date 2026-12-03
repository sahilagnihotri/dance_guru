# basic8-rebote (round 4)

Owned: tango.basic8.json, tango.rebote.json, the basic 8 and rebote tests, this file.
Clearance figures are the LEG-CLEARANCE line of `LegClearanceTests.partnersLegsNeverMeet` (closest leader leg
bone to follower leg bone over the step, every 0.05 beat). Per frame figures are from the LEG_TRACE file.

## tango.rebote: rebound in place

Research: the feet stay in place, only the weight bounces, and the rebote ends where it started.
Before (round 3): forward 0.25 m, then the leader's left stepped 0.10 m behind the start, so the step travelled
back and ended 0.10 m behind where it began. Clearance 0.060 m at beat 3.50 (the close).

Change: the rebound movement moves no foot, only the weight goes back onto the standing foot (leader left,
follower right), and the close returns the free foot to its start mark, so the end shape is the start shape
exactly. The standing foot never moves through the step. The follower's back step matches the leader's forward
step, so she gives him room.

Measured (step minimum, all with the rebound in place):
- forward 0.15 m: 0.060 m at 3.50
- forward 0.20 m: 0.060 m at 3.50. Trace: the rebound phase stays above 0.086 m (worst 0.086 at 0.75, during the
  forward step), beats 1.30 to 3.25 all above 0.10 m; only the close dips to 0.060 at 3.50, the same figure as
  tango.rock and tango.side closing.
- forward 0.30 m: 0.060 m at 3.50
So clearance does not limit the reach once the rebound stays in place (round 3's knee contact came from a 0.45 m
lunge stance, which no longer happens: the stance is never longer than the forward step).
Chosen: forward 0.20 m (a short step, "Choice made" in the teaching note: the reach depends on embrace, tempo and
how much the leader shows it). The floor plan can only hold the weight on one foot, so the partial transfer is
drawn as a full weight change held for the short step.

Test: `StepTechniqueTests.reboteIsForwardReboundClose` rewritten: beats 2, 1, 1; weights unchanged; reach between
0.1 and 0.3 m with the follower matching it; the rebound moves no foot of either dancer; the standing feet never
move; the close is collected and `step.end == step.start`.
Falsified: the round 3 rebote JSON restored, the test fails with 5 issues (the rebound moves the leader's left to
y -0.10 and the follower's right to 0.25, standing feet move, end differs from start). Fix restored: passes.
Whole package at this point: 144 tests, 0 skipped; the only failures are in the "Giro axis" suite
(`turnsCircleTheLeadersAxis`, `valsTurnTakesSmallStepsOnEveryBeat`), which belong to the sibling workers on
giro.left and vals.turn and are not touched by this change.

## Basic 8: outside on count 3, back in line on count 4 (2026-12-03)

Brief: count 3 the leader steps forward with the right outside partner, to his right, about one track (0.12 m);
count 4 his forward left brings him back in line; count 5 her cross; count 6 back to an ordinary walking step if
clearance allows.

Interpretation (Choice made, in the teaching note): "outside" is measured from the follower's left foot, the foot
on his right side as they face each other. Count 3 right lands at x -0.06, her left is at -0.18: 0.12 m to his
right, and to the right of both her feet. Count 4 left lands on her right foot's track (both -0.30, her count 4
right moved from -0.42 to -0.30 so the two are in line). Count 5 he closes his right to -0.18, so his centre at
the cross is -0.24, 0.12 m to the right of round 3's -0.36; everything after count 4 is round 3 shifted 0.12 m
to his right (her cross -0.38, counts 7 and 8 end with his feet at -0.12 and 0.00).

Measured, step minimum (LEG-CLEARANCE) and the back arm forearm check (HumanRigTests.backArmsWrapRoundThePartner):
- count 3 outside, count 4 left kept at -0.42 (round 3): 0.032 m at 7.85, a wide diagonal stance, his left thigh
  meets her right shin. So count 4 must come in to -0.30.
- count 6 ordinary 0.35 m stride, her cross at -0.50 (0.26 m from his left): legs 0.072 m, but her left forearm
  passes through his chest at beat 10.84 (3 frames inside, 0.908 of the chest ellipse). Round 3 passed this
  check, so it is the 0.12 m sideways offset between his centre and her cross that breaks it.
- same, her count 6 right at -0.36: forearm still inside (0.911 at 10.32); legs 0.054 m.
- same, her count 6 right at -0.30: legs 0.037 m.
- cross at -0.38 (round 3 relative geometry), stride 0.35: forearm clear, legs 0.005 m at 11.95.
- cross at -0.44, stride 0.35: forearm clear, legs 0.021 m.
- cross at -0.48, stride 0.35: forearm inside (2 frames), legs 0.031 m.
- cross at -0.40 with his count 6 at -0.24 and her right -0.42: legs 0.040 m at 11.90.
- cross at -0.38, stride 0.30: forearm clear, legs 0.053 m at 11.90.
- cross at -0.38, stride 0.25 (round 3 short step): forearm clear, legs 0.072 m at 14.95. CHOSEN.
So count 6 cannot return to an ordinary step: every stride of 0.30 m or more is under 0.06 m unless her cross
widens, and widening it puts her forearm through his chest. Count 6 stays 0.25 m, stated as a Choice made.

Counts 7 and 8: the old file stepped his weighted left on count 7 (-0.24 to -0.36 in an earlier draft); fixed so
count 7 steps his right side to 0.00 and count 8 closes his left to -0.12. bundledStepsHaveNoIssues and
allFiguresStartInTheSameShape pass.

Test: `Basic8ReboteTests.basic8WalksOutsideOnThreeBackInLineOnFourAndStopsShortOfTheCross` (renamed from
basic8CrossesOnFiveAndTheLeaderStopsShortOfTheCross): count 3 right moves forward over 0.3 m and lands 0.12 m
(within 5 mm) to the right of her left, right of both her feet; count 4 left moves forward over 0.3 m onto her
right foot's x (within 5 mm); the cross and count 6 checks kept.
Falsified:
- round 3 JSON: fails 2 checks (outside 0.00 instead of 0.12, his right not right of her feet).
- final JSON with her count 4 right moved back to -0.42: fails the in line check (0.12 m off) and the cross check.
- final JSON restored: passes.
Whole package: 146 tests, 0 skipped, 2 issues, none in basic 8 or rebote: one confirmed as CrosswalkTests
leaderWalksOneTrackToHisRightInCrossSystem (tango.crosswalk, the sibling's uncommitted work, which was changing
between runs); Leg clearance, Human rig, Bundled step content and Basic 8 and rebote all passed in that run.
