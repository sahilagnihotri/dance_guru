# fig worker notes

## 2026-12-02 fig: DG-42 partner knees touch in walking steps

Cause, measured with a joint dump at tango.walk beat 5.95: the standing pelvis was 0.92 m against a
0.88 m leg, so even a standing knee bent about 0.13 m forward. In a 0.35 m stride the back leg pulled
the whole pelvis down to about 0.89 m and both standing knees bent about 0.18 m forward. The leader's
right knee sat at (0.132, 0.505, -1.229) and the follower's left knee at (0.130, 0.502, -1.228): the
same point.

Fix:
- CouplePoseSolver: standing pelvis 0.95 m. Each hip is as tall as its own leg allows and the two
  stay within `hipDrop` (0.04 m) of each other, so the reaching leg drops its own hip (a pelvic list)
  instead of the whole body sinking onto a bent standing knee.
- Knees bend halfway between the foot's direction and the hips' facing, so a pivoting foot no longer
  swings its knee sideways (giro.left 0.029 to 0.034, vals.turn 0.027 to 0.030).
- HumanRetarget.refit scales each hip's height to the model's leg and keeps the tilt with the hip
  joints exactly the model's hip width apart. HumanRetarget.solve tilts the pelvis bone with the
  hip line. HumanFigure already places the pelvis at the midpoint of the hips, so no app change.

Threshold: 0.06 m bone to bone. Basis is anthropometry (adult knee about 0.09 to 0.10 m across), not
a measurement of the bundled meshes. The test comment says so.

Minimum leg clearance per step (closest leader leg bone to follower leg bone, after refit, every 0.05
beat), metres:

| step | before | after |
|---|---|---|
| milonga.lesson.walk | 0.002 | 0.072 |
| milonga.pause | 0.083 | 0.220 |
| milonga.side | 0.003 | 0.060 |
| milonga.traspie | 0.003 | 0.060 |
| milonga.traspie.side | 0.002 | 0.072 |
| milonga.walk | 0.002 | 0.072 |
| milonga.walk.syncopa | 0.002 | 0.072 |
| tango.basic8 | 0.000 | 0.005 (known issue) |
| tango.crosswalk | 0.001 | 0.005 (known issue) |
| tango.cruzada | 0.000 | 0.071 |
| tango.giro.left | 0.001 | 0.034 (known issue) |
| tango.lesson.embrace.close | 0.083 | 0.220 |
| tango.lesson.embrace.open | 0.153 | 0.290 |
| tango.lesson.embrace.v | 0.068 | 0.188 |
| tango.lesson.walk | 0.002 | 0.060 |
| tango.ocho.cortado | 0.001 | 0.061 |
| tango.ochos.back | 0.027 | 0.071 |
| tango.ochos.forward | 0.002 | 0.061 |
| tango.pause | 0.083 | 0.220 |
| tango.rebote | 0.000 | 0.001 (known issue) |
| tango.rock | 0.003 | 0.060 |
| tango.side | 0.003 | 0.060 |
| tango.walk | 0.001 | 0.072 |
| tango.walk.back | 0.000 | 0.072 |
| tango.walk.syncopa | 0.002 | 0.072 |
| tango.weightchange | 0.083 | 0.220 |
| vals.box | 0.002 | 0.072 |
| vals.lesson.walk | 0.003 | 0.060 |
| vals.pause | 0.083 | 0.220 |
| vals.side | 0.003 | 0.060 |
| vals.turn | 0.000 | 0.030 (known issue) |
| vals.walk | 0.001 | 0.072 |

Before: 25 of 32 under 0.06. After: 27 of 32 pass; side steps sit right on 0.060.

Five steps stay under the minimum because of their floor plans, which are step data in the LES
worker's folder. They are `withKnownIssue` in LegClearanceTests, which fails if any of them starts
passing so the list must shrink. DEFER: needs a TODO.md ID from the orchestrator (fig does not own
TODO.md).
- tango.crosswalk beat 10: the follower's left foot starts on (0.06, 1.40), the same mark as the
  leader's right foot. Data bug.
- tango.basic8 beat 11.95: follower's left foot at (-0.50, 0.62), 0.16 m from the leader's left at
  (-0.36, 0.70); both shins cross.
- tango.rebote beat 2.85: both partners rock in the x -0.06 track with both hips low (0.88, 0.86).
  A hip drop of 0.08 would clear it but tilts the pelvis about 24 degrees, which is too much.
- tango.giro.left beat 5.15, vals.turn beat 2.65: the follower walks round within a knee's width of
  the leader's pivot.
Parameter sweep (pelvis 0.94/0.95/0.955, hipDrop 0.03 to 0.08) showed none of these five reach 0.06
at a tilt under 0.06 m.

Falsification:
- Pelvis 0.92 and hipDrop 0 restored: partnersLegsNeverMeet failed for 20 steps (all walks, sides,
  ochos at 0.000 to 0.027). Restored: passes.
- Added tango.walk to the known issue list: failed with "Known issue was not recorded". Removed: passes.

Tests changed:
- HumanRigTests.refitUsesTheModelsBones: the pelvis now sits at the midpoint of the hips (was: at the
  left hip's height) and the tilt stays within hipDrop scaled to the model's leg.
- HumanRetargetTests.pelvisAndChestFaceTheRightWay: compares the pelvis's right axis with the true
  (tilted) hip line.

Runs: DanceGuruKit 131 tests in 14 suites passed, 5 known issues, 0 skipped. App HumanFigureTests and
FigureRenderTests: 9 tests passed before the new render test, then FigureRenderTests passed with the
new renderWalkStride (2 cases).

Render looked at: walk-stride-side.png and walk-stride-quarter.png (tango.walk beat 5.95). Both
figures stand taller; the leader's legs are in a clear stride with the back leg straight and the
front knee soft, the follower's legs sit between and to the side, knees no longer at one point.
From the side the thigh meshes still look close, which matches 0.072 m bone to bone. A thin blue
vertical line shows between the partners' legs in both views; its source is not investigated (likely a
floor marker, unverified).

## 2026-12-02 fig: DG-44 wider open embrace

Measured (debug sweep, the close lesson's start moved apart along the pelvis line, after the DG-42
stance): with upright torsos and these arms (leader upper arm 0.251 + forearm 0.243 m) the leader's
right hand stays on her back (at least 3 cm behind her side) only up to about 0.43 m pelvis to pelvis.

| pelvis to pelvis | hand behind her side | leader right arm miss |
|---|---|---|
| 0.421 (the lesson now) | 0.047 | 0 |
| 0.441 | 0.027 | 0 |
| 0.451 | 0.019 | 0 |
| 0.481 | 0.000 (at her side seam, shoulder height) | 0 |
| 0.501 | 0.000 | 0.008 |
| 0.531 | 0.000 | 0.038 |
| 0.551 | 0.000 | 0.058 |

So 0.50 to 0.55 m is not reachable with the hand on her shoulder blade. It needs the torsos to lean
toward each other (the open embrace's forward poise), which BodyPose, HumanRetarget.solve,
`shoulders` and HumanFigure do not model yet. Not done here: the lesson JSON (LES folder), its note
and StepTechniqueTests.openLessonNoteNamesTheReachLimit are unchanged because the distance did not
change. DEFER: needs a TODO.md ID from the orchestrator for "torso lean for the open embrace, then
widen the open lesson to about 0.50 m".

Added HumanRigTests.openFiguresHoldTheOpenEmbrace: every frame of the figures danced in open embrace
(tango.ochos.forward, tango.ochos.back, tango.ocho.cortado, 96 frames) at their own distance, each
hand within 3 cm of its target and the leader's right hand on her left side and not past her side
seam. Pelvises are at most 0.463 m apart in these figures. In the back ochos (beats 3.4 to 4.4) the
hand slides round to her side seam; the test allows that and says so. Floor plans not moved.
Falsified: blade angle +60 (her right side) gave 18 failures (leader right misses up to 0.093 m,
hand not on her left side); restored, passes.

Runs: DanceGuruKit 132 tests (130 plus the 2 leg clearance tests), all passed, 5 known issues (the
DG-42 list), 0 skipped. App HumanFigureTests and FigureRenderTests passed (exit 0).

Render looked at: lesson-open-side.png. The partners stand with a clear gap at the hips and the
chests a little closer; the leader's right arm reaches round her left side to her back, her left
hand on his upper arm, joined hands raised between them. Reads as an open embrace, if a modest one.

## 2026-12-02 fig: DG-46 arms rise into the embrace in the embrace lessons

Fix: `PracticeSequence.armsRaised(atBeat:)` (Motion/SequenceEmbrace.swift) is 0 at the first beat and
1 at the end of the first movement (smoothstep), only when the sequence starts with a lesson whose id
contains `.lesson.embrace.` (close, open, v; each first movement is 2 beats). Everything else is 1.
`HumanRetarget.embrace(sequence:...)` blends from the new `HumanRetarget.hanging` targets (each hand
hanging at 0.97 of arm length below the shoulder, slightly out from the hip, elbow back, fingers down)
to the hold by that amount. CoupleView already goes through that call, so the app needed no change.

Test added: ArmRaiseTests (DanceGuruKit, Motion). For each embrace lesson: at beat 0 every hand is
more than 0.2 m from its hold target and more than 0.2 m below it; halfway through the first movement
each hand is between 0.02 and 0.5 m from the hold; at the end of the first movement, half a beat later
and at the last beat each hand is on its target (under 1e-9). A second test pins that tango.walk,
tango.ochos.forward and tango.lesson.walk are in the hold at beat 0 (invariant: only an embrace lesson
takes the hold on screen).
Falsified: made `armsRaised` always 1 (`guard false`); 36 issues across all three lessons (hands 0.0 m
from the hold at beat 0 and halfway). Restored, passes.

FigureRenderTests: renderEmbraceLessons now renders at the end of the first movement (beat 0 is arms
down now, so the hold check moved there). New renderArmsRising saves lesson-close-start.png and
lesson-close-rising.png.

Runs: DanceGuruKit 134 tests in 15 suites passed, 5 known issues (DG-42 list), 0 skipped. App
HumanFigureTests and FigureRenderTests passed (exit 0; render files rewritten at 21:47).

Renders looked at: lesson-close-start.png, side view: both partners face each other close, arms hanging
straight at their sides, hands by the thighs. lesson-close-rising.png: the arms half way up, forearms
forward, his right hand at her waist and her hands near his chest and arm. The orange bar between the
heads at chest height in both is not investigated (likely the floor plan or a marker seen edge on,
unverified).
