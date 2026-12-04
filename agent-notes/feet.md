# Feet (DG-108, row R2-1)

## 2026-12-04 a) rank 9: ballroom tango staccato

Measure: FeetMotionTests.ballroomTangoFootMovesSharplyThenHolds. For every travelling movement of every
bundled step, the fraction of the movement in which the moving ankle goes faster than a fifth of its own
peak floor speed (101 samples).

Sources: "Take the step sharply and hold it", "step, delay the movement of the non-supporting foot, and
then quickly take that second step", "alternating rests and actions"
(https://www.rounddancing.net/dance/articles/tangogostop.html); feet "pick up and place onto the floor"
(https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA). The threshold of half the movement
and the window below are NOT from a source: they are the audit proposal plus what the continuity and leg
clearance tests allow.

Before: ballroom n 82, mean 0.743, max 0.900 (71 movements over 0.5). Argentine n 358, mean 0.671.
After: ballroom mean 0.421, max 0.500. Argentine unchanged at 0.671 (StyleAction.neutral).

Change: StyleAction.of(.ballroomTango) = footStarts 0.2, footArrives 0.75, footCollects 0.5. The moving
foot (position, lift, yaw) runs on its own clock inside that window; the body and weight keep the
movement clock.

Windows tried (clean export of HEAD plus my files):
- 0.35 to 0.75, collect 0.4: continuity fails 79 times (knee jumps up to 0.058 m per 0.01 beat in one
  beat quicks), ORT clearance 0.058.
- 0.2 to 0.7, collect 0.4: 48 continuity failures.
- 0.2 to 0.7, collect 0.5: 6 continuity failures (rock turn follower knee 0.0526).
- 0.15 to 0.7, collect 0.5: continuity passes, promenade clearance 0.054 (fails).
- 0.2 to 0.75, collect 0.5: everything passes. Promenade 0.062, ORT 0.072, side step 0.062.
The knee moves about 2.4 times faster than the ankle while the foot passes under the hip, so the draw in
gets half of the window.

Falsified: with ballroom set back to .neutral the test fails with 71 issues (mean 0.743, e.g. back.corte
m0 leader 0.840). Restored, it passes.

Whole kit suite on a clean export of HEAD plus these files: 204 passed, 0 failed, 0 skipped. The shared
tree carries siblings' uncommitted work, so I validate in the clean export.

## 2026-12-04 b) rank 7: lift per style

Measure: FeetMotionTests.feetLiftPerStyle, the peak height of the moving ankle above its resting height
per travelling movement.

Sources: Argentine "Brush through on every step" (https://web.mit.edu/al24406/www/dance/7june.html);
ballroom tango feet "pick up and place onto the floor"
(https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA). The heights themselves (1 cm and
2.5 cm) and the test bounds (Argentine at most 1.5 cm, ballroom above Argentine plus 0.5 cm and at most
3 cm) are NOT from a source.

Before: every style 0.040 m (Argentine n 358 max 0.040, ballroom n 82 min 0.040 max 0.040).
After: Argentine max 0.010, ballroom 0.025.

Side effect, measured: leg clearance rises a lot because the lifted feet were what came closest, e.g.
tango.side 0.060 to 0.167, tango.rock 0.060 to 0.157, ballroom promenade 0.062 to 0.110, ORT 0.072 to
0.086. Unchanged floors: rock.turn 0.063, side.step 0.062, ocho.cortado 0.061, ochos.forward 0.061,
sanguchito 0.063.

Falsified: with the lift back to BodyDimensions.footLift for every style the test fails with 3 issues
(Argentine 0.040, ballroom 0.040). Restored, it passes.

Whole kit suite (clean export of HEAD plus these files): 205 passed, 0 failed, 0 skipped.

## 2026-12-04 c) DG-108 rank 3, the free foot goes around the standing foot

Change: `CouplePoseSolver.around` sends the moving ankle around the standing ankle. Where the foot path
would come closer than `ankleGap`, the foot follows a circle of that radius from where the path enters it to
where it leaves, the short way, or on the moving foot's own side when both ways are about as long. The arc is
timed by the path's own progress between the two crossings, so the ballroom staccato clock survives it. A path
that starts or ends inside the circle (a close) is left alone.

Test: `FeetMotionTests.freeFootGoesAroundTheStandingFoot`, every movement whose free foot starts and ends
clear of the standing ankle, 101 samples each.

Radius: the audit used 7 cm (unsourced). At 7 cm the detour itself broke an invariant: tango.sanguchito leg
clearance fell from 0.063 to 0.051 m at beat 9.25 (m6, the follower's right foot passing her left on the
leader's side, leader left shin to follower right shin). Always detouring on the moving foot's own side
instead fixed nothing there and broke `continuousAcrossStepBoundaries` (0.126 m jumps). Timing the arc by
the movement's clock pushed ballroom.tango.walks m2 leader's moving fraction to 0.510, over the 0.5 staccato
bound, which timing by path progress fixed. Chosen: 6 cm between ankle centres, ankles brushing as they pass.
Not a sourced figure.

Numbers (clean export of HEAD f91ef00 plus my files):
* At 7 cm, before: 440 measured, 82 through, worst tango.parada m0 follower 0.005.
* At 6 cm, before (detour switched off): 440 measured, 65 through, worst tango.parada m0 follower 0.005,
  then giro.left and vals.turn 0.006, salida.cruzada 0.009, basic8 0.012.
* After: 440 measured, 0 through.
* Leg clearance after: sanguchito 0.061 (was 0.063), parada 0.111 (was 0.109); every other floor unchanged.
* Staccato after: ballroom mean 0.420 max 0.500; Argentine mean 0.667. Lift unchanged.
* Falsified: `around` returning `path(u)` gives "65 movements pass through the standing foot, worst
  tango.parada m0 follower 0.005"; restored, it passes.
* Whole kit suite: 216 passed, 0 failed, 0 skipped.

## 2026-12-04 d) DG-108 rank 8, pivot while the foot carries the weight

Change: `StyleAction.pivotEnds`. In tango, milonga and vals the standing foot turns on its own clock,
`smoothstep(t / 0.3)`, so the pivot is done before the weight starts to leave at t 0.3 and the free foot is
still near the collect point. Sources: ochos "Pivot Forward on the first foot", then "Step Forward with the
2nd foot" (malevos-tango lesson 3), weight kept on the pivoting foot (MIT 7june notes). 0.3 is the audit's
window, not sourced. The hips follow the feet (`hipYaw` is the mean of the foot yaws), so they turn early too.

Ballroom tango keeps turning with the weight shift. No source in hand covers ballroom pivot timing, and the
same clock there (tried 0.3, then 0.2 to match the staccato foot's wait) breaks leg clearance: at 0.2,
walks 0.032 m, promenade 0.032, open reverse turn 0.040, side step 0.055, rock turn 0.059. Left as it was.

Test: `FeetMotionTests.pivotsWhileTheFootCarriesTheWeight`, every Argentine movement whose standing foot
turns more than 30 degrees; the share of the pivot done at the first sample where a tenth of the weight has
left (t 0.42) must be at least 0.9. Bounds unsourced.

* Before: 77 measured, 77 late, every one at 0.104 of its pivot.
* After: 77 measured, 0 late.
* Leg clearance after: giro.left 0.170 to 0.161, giro.right 0.178 to 0.191, media.luna 0.155 to 0.144,
  ochos.back 0.147 to 0.156, vals.turn 0.169 to 0.159; ocho.cortado stays 0.061, every ballroom floor unchanged.
* Falsified: Argentine `pivotEnds: nil` gives "77 pivots happen while the weight leaves, worst tango.parada
  m2 follower 0.104"; restored, it passes.
* Whole kit suite (clean export of HEAD 38416b3 plus my files): 217 passed, 0 failed, 0 skipped.

## 2026-12-04 Fix: the rank 8 pivot cost the sanguchito its clearance margin

Commit 9ee1268 (rank 8) was measured on HEAD 38416b3, before content's 4b4bbf6 added ClearanceMarginTests. On HEAD
9ee1268 that test fails: "tango.sanguchito: legs 0.060 m apart at beat 10.50, leader left thigh to follower
right thigh, m.distance 0.0602466479885121, Self.margined 0.072". Bisect on the clean copy: pivot clock off
(pivotEnds nil) gives 0.075, pivotEnds 0.4 gives 0.063, 0.3 gives 0.060. The early pivot swung the hips, and
with them the thigh, toward the partner.

Fix: the hips take the standing foot's yaw on the weight shift clock; the foot and its knee still pivot early.
After: sanguchito 0.073 (beat 10.60), ORT 0.096, side.step 0.093, FEET-PIVOT still 77 measured, 0 late. That
the hips follow the weight is a solver choice for clearance, not from a source. Falsified by the HEAD run above
(the fix absent: 0.060, fails) and the run with it (0.073, passes).

## 2026-12-04 Rank 2, ballroom tango level: not done

Source: "There is no rise & fall action in Tango. The body level should remain constant throughout"
(ballroomdancers.com ATA), "hips forward and knees flexed" (rounddancing.net finch tangointro). The 2 cm bound
is unsourced.

Before (HEAD 9ee1268): pelvis range per figure and role, promenade leader 0.108 (low 0.842), walks leader 0.108,
side.step follower 0.098, rock.turn follower 0.098, walks follower 0.097, promenade follower 0.094, ORT follower
0.068, side.step leader 0.062, back.corte follower 0.059, rock.turn leader 0.059, ORT leader 0.019, back.corte
leader 0.017. Argentine worst parada follower 0.149.

Tried: a constant ballroom level, pelvis capped at pelvisHeight minus `level`.
- level 0.09: every range at most 0.019 (passes), but leg clearance collapses: back.corte 0.001, ORT 0.000,
  promenade 0.001, rock.turn 0.003, side.step 0.001, walks 0.001, pause 0.060. Bent knees bring the shins
  together.
- level 0.03: ranges still 0.078 (promenade, walks leaders) and clearance already fails: side.step 0.003, rock.turn
  0.004, walks 0.006, promenade 0.020, ORT 0.021.
No constant level meets both the 2 cm range and the 0.06 m clearance rule. The low points come from the long
ballroom strides, which the straight leg cannot reach without the pelvis dropping; holding the pelvis lower
needs the trailing heel to release (audit item 5, the pose-detail sibling's area) or knees aimed away from
the partner. The solver is unchanged. ballroomTangoHoldsItsLevel is committed under withKnownIssue: it prints
the ranges and fails as soon as the level holds, so the known issue can be removed.

## 2026-12-04 Rank 1, the foot passes the collect point: not done

Content widened ORT, side step and sanguchito (4b4bbf6, agent-notes/content.md), so I tried it.

Test freeFootPassesTheCollectPointAtSpeed: in the middle 60 percent of the foot's own travel window
(footStarts to footArrives) the slowest floor speed must be at least 0.25 of the peak (the audit's bound,
unsourced; sources: "Brush through on every step", MIT 7june; ballroom "quickly take that second step",
rounddancing tangogostop).

Before (HEAD 2889916): 440 measured, 437 slow, worst tango.parada m1 follower 0.000; the best are about 0.036.

Tried: FootPath as one centripetal Catmull Rom curve with knots start, collect point (unless collect is
false), via points, mark; one smoothstep by arc length over the whole movement; `drawIn`, `collectAt` and
`StyleAction.footCollects` removed; collectsAtFortyPercent became "closest approach under 0.15 m" and the
two strokes test became "passes within 2 mm of the collect point at a speed above 1e-4 m per 0.002".
Result: 0 slow of 440 (passes), staccato ballroom max 0.490, Argentine mean 0.895. But:
- LegClearanceTests fails: tango.ochos.forward 0.0595 m at beat 4.25, leader right shin to follower right
  thigh (was 0.061). PoseDetailFootTests fails on the same frame.
- ClearanceMarginTests fails: ORT 0.064 (beat 5.60, leader left thigh to follower right thigh), sanguchito
  0.063 (beat 6.65); side.step 0.072 passes. Before: 0.096, 0.073, 0.093.
- collectGap 0.07 instead of 0.08 makes it worse: sanguchito 0.058, ochos.forward 0.0596.
The 0.06 m rule fails in one figure, so the solver is unchanged. tango.ochos.forward needs room (content
listed it at risk at 0.061), and ORT and sanguchito about 0.01 m more. The test is committed under
withKnownIssue and fails as soon as the foot passes at speed.

Suite (clean HEAD 2889916 plus my files): 225 passed, 0 failed, 0 skipped, 11 known issues (10 level, 1
collect).
