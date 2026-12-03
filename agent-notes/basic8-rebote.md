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

# round 5

## Basic 8: count 3 on the open side, pure close on 5, in line on 6 (DG-58, 2026-12-03)

Defect fixed: round 4 put his count 3 right foot at x -0.06, on her left side. Sources put it outside her RIGHT
leg, on the open side (negative x). Round 4's "Choice made" about measuring from her left foot is withdrawn.

Final floor plan (x, y in metres):
- count 2: his left (-0.42, -0.35), her right (-0.36, 0.00). He steps 0.06 m further than she does.
- count 3: his right (-0.50, 0.00), 0.14 m outside her right foot; her left back to (-0.24, 0.35).
- count 4: his left (-0.48, 0.35); her right back to (-0.42, 0.70), 0.06 m toward him.
- count 5: his right closes to (-0.36, 0.35), same depth as his left, no forward travel; her left crosses to
  (-0.54, 0.67), 0.12 m to her right of her right foot and 0.03 m in front of it.
- count 6: his left (-0.42, 0.65), on her right foot's x; her right straight back to (-0.42, 1.00). Both 0.30 m.
- count 7: his right (-0.18, 0.65), her left (-0.18, 1.00). Count 8: his left (-0.30, 0.65), her right (-0.30, 1.00).

Measured with a temporary sweep in the test file (removed before the commit): the minimum leg clearance in each
count's two beat window, same sampling as LegClearanceTests (every 0.05 beat, after refit), and the forearm
check of HumanRigTests.backArmsWrapRoundThePartner on the same 32 frames. The forearm was clear in every row
below unless it says otherwise.

Count 3, his right against her right foot at -0.36 (window of count 3, then count 4):
- 0.12 m outside (-0.48): 0.052, 0.053. Under the limit: his right thigh against her right thigh.
- 0.13 m (-0.49): 0.0589, 0.0603.
- 0.14 m (-0.50): 0.0669, 0.0680. CHOSEN, the smallest step of 0.01 m that clears.
- 0.16 m: 0.078. 0.18 m: 0.087.
- his count 2 left at -0.44 with -0.50: 0.070 (his side step length barely matters).
- her count 3 left at -0.18 or -0.20 instead of -0.24: legs 0.092 and 0.085, but her left forearm goes inside
  his chest (2 frames and 1 frame, 0.870). So her left stays on her own track at -0.24.

Count 5, the close and the cross (his right closing to -0.36, her right at -0.42):
- cross at (-0.50, 0.62), the round 4 shape (0.08 beside, 0.08 in front): 0.045, his right thigh against her
  left thigh as it comes across.
- his feet further left (-0.50 and -0.38, or -0.52 and -0.40): 0.041, 0.039. Worse.
- cross wider, same depth: (-0.54, 0.62) 0.051; (-0.56, 0.62) 0.054; (-0.60, 0.62) 0.060.
- cross less far forward: (-0.54, 0.66) 0.0601; (-0.54, 0.67) 0.0623 CHOSEN; (-0.54, 0.68) 0.0645;
  (-0.56, 0.66) 0.0622.
- cross further forward: (-0.50, 0.58) 0.035; (-0.52, 0.55) 0.032.

Count 6, his left in line on her right foot's x (-0.42), her reach equal to his stride (the end shape needs it;
a different reach is a validator issue). Window of count 6, then count 7:
- full 0.35 m stride: cross (-0.50, 0.62) 0.000; (-0.56, 0.62) 0.002; (-0.60, 0.62) 0.008; (-0.56, 0.66)
  0.017, 0.023; (-0.46, 0.62) 0.000; his line and her right at -0.38 with cross -0.56: 0.003. A full stride
  fails everywhere: his left shin meets her left shin, because his foot lands past her crossed foot.
- 0.32 m: cross (-0.56, 0.66) 0.047; (-0.54, 0.68) 0.054; (-0.56, 0.68) 0.059.
- 0.31 m: cross (-0.54, 0.66) 0.0515; (-0.54, 0.68) 0.0643.
- 0.30 m: cross (-0.54, 0.66) 0.0622; (-0.54, 0.67) 0.0687, 0.0780 CHOSEN; (-0.54, 0.68) 0.0753;
  with the round 4 cross (-0.50, 0.62) 0.031.
- 0.28 m: (-0.54, 0.66) 0.082. 0.25 m: (-0.54, 0.66) 0.102; (-0.50, 0.62) 0.060.
- his count 4 at y 0.30 so that a 0.35 m stride lands at the same place (her reach 0.30): 0.041. No gain.
So count 6 is 0.30 m, up from round 4's 0.25 m but not the ordinary 0.35 m. The limit is his foot passing her
crossed foot, not his thigh. Stated as the app's constraint in the teaching note.

Final file, real tests: LEG-CLEARANCE tango.basic8 0.062 m at beat 8.90, leader right thigh to follower left
thigh. Forearm: leader right closest 0.985 of the chest ellipse (basic8 beat 4.65), inside in 0 of 1024.

Test: `basic8WalksOutsideHerRightOnThreeClosesOnFiveAndWalksInLineOnSix` replaces
`basic8WalksOutsideOnThreeBackInLineOnFourAndStopsShortOfTheCross`, which asserted the mirrored side.
Falsified:
- round 4 JSON restored: fails 6 checks (count 3 not beyond her feet, not about one track from her right foot,
  count 4 further out than count 3, he is not either side of her right foot's track on 5, count 6 stride under
  0.30 m, count 6 0.06 m off her right foot's line).
- final JSON with his count 5 right moved forward to y 0.52: fails 2 checks (not at the depth of his left, not
  collected). Round 4 was already a pure close, so this needed its own mutant.
- final JSON restored: passes.
Whole package after the change: 147 tests in 18 suites, all passed, 0 skipped, with the siblings' uncommitted
crosswalk work in the tree.

Not done, outside my paths: the comment on `LegClearanceTests.floorPlanLimited` still says basic 8 "stops 0.02 m
short" of her crossed foot; now it stops 0.02 m short in depth with a 0.30 m step. TODO.md DG-58 is for the main
session to close.
