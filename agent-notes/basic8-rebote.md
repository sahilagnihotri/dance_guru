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
