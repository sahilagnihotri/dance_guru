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

## 2026-12-02 fig-b: DG-44 torso lean (open embrace at 0.52 m)

Decision: the open lesson's foot marks move from 0.42 to 0.52 m. The upper body leans forward 10 degrees
about a pivot just above the hips (leader 0.101 m, follower 0.111 m, from the model's spine_01), and the
pelvis sits back by 0.1*sin(lean), so the body stays over the feet. Close and V do not change (lean 0).

Where it lives (Motion/):
- `Embrace.torsoLean` (openLean 10 for open, 0 otherwise), `Embrace.leanRoom(apart:)`: a smoothstep from
  0.47 to 0.50 m of floor distance between the bodies, and `Embrace.hipsBack(lean:)`.
- `PracticeSequence.torsoLean(atBeat:)` blends across an embrace change like the embrace itself. It does
  NOT wait for the arms (an earlier draft scaled it by armsRaised, and the hands then missed during the
  lesson's arm rise). The lean is in place from beat 0, so the hold is in reach in every frame.
- CouplePoseSolver: the pelvis floor point is `overFeet - facing*hipsBack`, and `BodyPose.torsoLean` is set
  to lean * leanRoom.
- HumanRig/HumanRetarget: `leanPivot` in the rig, `leanRotation(b)` (axis cross(up, forward)),
  the shoulders and chest leaned, and spine_01/02 slerped in the solved skeleton.
- App: FigureGeometry.upperBody leans the chest and head; HumanFigure reads leanPivot from the model and
  poses spine_01/02 from the solved spine.

Measured (open lesson): foot marks 0.52 m, pelvis to pelvis at least 0.555 m, shoulder gap 0.431 m,
worst hand miss 0.0000 m (all 32 frames, both roles), his hand about 0.035 m behind her back, lean 10
degrees, hips back 0.0174 m. LegClearance for the open lesson is 0.409 m.

Ochos: not leaned. The ochos and ocho cortado use the open embrace but stand about 0.35 m apart (the
widest pelvis distance of any open figure is 0.463 m, below leanFrom 0.47), so leanRoom keeps them at 0.
At 0.35 m a 10 degree lean would put the shoulders 0.21 m apart against 0.31 m upright: closer than
the close embrace. They will start to lean by themselves if their floor plans are ever widened past 0.47.

Tests (package):
- HumanRigTests: openLessonLeansAndReachesAtHalfAMetre, everyOtherStepStandsUpright (every other step,
  64 frames each, lean exactly 0), leanRoomGrowsSmoothlyWithDistance, leanBlendsAcrossAnEmbraceChange,
  leanCarriesTheShouldersForward. The open hand tests and handsRestOnThePartnersBack now measure in the
  partner's un-leaned frame (`HumanRigTests.unleaned`), which is the invariant: "behind her back" means
  behind her back as she stands, leaned.
- CouplePoseSolverTests: `overFeet(b)` (pelvis plus facing*hipsBack) is the point the body keeps over the
  weighted foot; used by bodyNeverOvershoots, pelvisOverWeightedFootAtMovementEnd, lessonsPelvisAndFeet.
- HumanRetargetTests.pelvisAndChestFaceTheRightWay expects the chest to face the leaned direction and
  checks the pitch against b.torsoLean within 2 degrees, over a set that includes leaned poses.
- StepTechniqueTests.openLessonNoteNamesTheReachLimit also requires "lean", "teacher" and "confirm".
- App HumanFigureTests.bundledRigMatchesThePackage also compares leanPivot.

Falsified (each mutation run, seen to fail, restored):
- F1 openLean 0: openLessonLeansAndReachesAtHalfAMetre fails, leader right misses by 0.028 m in all 32 frames.
- F2 leanRoom returns 1: everyOtherStepStandsUpright fails (ocho.cortado leans 10), leanRoomGrowsSmoothly fails.
- F3 blend removed: leanBlendsAcrossAnEmbraceChange fails (2.5 degrees off, 10 degree jump).
- F4 shoulders not leaned: leanCarriesTheShouldersForward fails (0.063 m off, not lower).
- F5 hipsBack removed from the solver: lessonsPelvisAndFeet fails by 0.0174 m.
- F6 chest without lean: pelvisAndChestFaceTheRightWay fails by 10 degrees.
- F7 note says "bends" instead of "leans": openLessonNoteNamesTheReachLimit fails on note.contains("lean").
- F8 HumanFigure reads leanPivot from spine_02: bundledRigMatchesThePackage fails (leader file 0.2066 vs
  package 0.101, follower 0.2201 vs 0.111).

Runs: DanceGuruKit 139 tests in 15 suites passed, 5 known issues (the DG-42 LegClearance floor plan list:
basic8, crosswalk, giro.left, rebote, vals.turn), 0 skipped. App HumanFigureTests, FigureRenderTests and
FigureGeometryTests: 22 tests in 3 suites passed; HumanFigureTests 7 passed again after restoring F8.

Renders looked at (22:48): lesson-open-side.png: both figures visibly tipped forward from the hips,
chests toward each other, hips back, clear space between the torsos, joined hands between the faces, his
right hand round her back. lesson-open-closed-side.png and lesson-open-front.png: same, with the thin
blue axis line under the leader's pelvis (see the next section).

Stray files: untracked Motion/BeatGrid.swift and Motion/SongAnalysis.swift (byte identical copies of the
committed files in Packages/DanceGuruAudio, dated 18:34, not mine) broke the package build ("cannot find
type 'RhythmPattern'"). Moved, not deleted, to the session scratchpad
(.../scratchpad/stray-motion/). The orchestrator should confirm they were never meant to be there.

Open for the orchestrator: TODO.md is not mine to edit (DG-44 entry to move to Fixed.md). The 0.52 m and
10 degrees are a drawing choice that a teacher should confirm (the note says so).

## 2026-12-02 fig-b: the blue and orange lines in the renders

What they are (from the code, confirmed against the renders):
- Blue: the axis mark, `HumanFigure.axis`, a 0.008 m cylinder in `Mannequin.axisColour` (0.35, 0.75,
  0.95) from the pelvis straight down to the floor (`FigureGeometry.axis`). It shows between or along
  the leader's legs in lesson-open-front.png and lesson-open-closed-side.png, and earlier in
  walk-stride-*.png.
- Orange: the torso arrow, `HumanFigure.arrow`, a 0.02 m cylinder from the chest point (pelvis + 0.45 m,
  now leaned) 0.3 m along the torso yaw (`FigureGeometry.torsoArrow`). In a close hold the two chests are
  closer than 0.3 m, so each arrow runs into the partner and they read as one bar between the chests at
  chest height (lesson-close-start.png and lesson-close-rising.png).
Both are teaching marks, shown under `showMarks`, which the Learn screen's "Torso arrow and axis"
toggle (LearnView) turns on by default. CoupleScene defaults showMarks to true, so the render tests draw
them. They belong, and they are not a floor marker or a stray mesh.

Defect found and fixed: HumanFigure painted BOTH figures' torso arrows in `Mannequin.mineColour`. The
mannequin paints the partner's arrow grey (`partnerColour`, through bodyMaterial in setHighlighted), so
on the human figures the two arrows in a close hold could not be told apart. HumanFigure.tint() now sets
the arrow to mineColour on the viewer's own figure and partnerColour on the partner, and it runs on init
and on every role switch.

Test: HumanFigureTests.switchingRoleRetints checks the arrow's material colour before and after
setHighlighted(false). SimpleMaterial stores the colour in linear space (orange reads back as
0.848/0.171/0.040, grey 0.62 as 0.342), so the test compares with `SimpleMaterial(color:).color.tint` of
the same colour; a plain == against the Mannequin colour fails even when the colour is right (seen on the
first run).
Falsified: arrow back to mineColour always; switchingRoleRetints fails on
`arrowColour() == stored(Mannequin.partnerColour)` (arrow still 0.848/0.171/0.040). Restored, passes.

Runs: App HumanFigureTests, FigureRenderTests and FigureGeometryTests: 22 tests in 3 suites passed, 0
skipped. lesson-close-start.png rerendered (22:57): the visible bar is now the leader's own orange arrow
running into her chest; her grey arrow sits inside his torso.

Not changed (a design question, not a defect): the 0.3 m arrow runs through the partner in the close
hold. Shortening it, or ending it at the partner's chest, is the orchestrator's call.
