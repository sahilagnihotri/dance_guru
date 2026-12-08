# content-r14 notes (round 14, 2026-12-08)

## 2026-12-08: DG-179 open embrace distance, first generator change

Probe (scratch, DerivedData/content-r14-probe/ProbeR14Gap.swift): closest distance between the two rigs' chest
ellipses (HumanRig.chest, flat at the hips, as content-r13 measured), every 0.05 beat. HEAD 0f5129d:
parada 0.000 to 0.064, sacada 0.000 to 0.056, sanguchito 0.000 to 0.021, ocho.cortado 0.000 to 0.007,
ochos.forward 0.000 to 0.026, ochos.back and vals.ochos.back 0.000 to 0.110, lesson.embrace.open 0.201 flat.

Every figure starts and ends in the shared close hold (SequenceGenerator places a figure where the last one
ended, "every figure starts in the same shape"), so an open figure must open on its first steps and close on a
late step. Generator change (scripts/content/open_embrace.py): in the movements a figure names as open, each
weighted foot that lands goes on the line from the partner's weighted foot at OPEN_APART = 0.480 m; a foot on
the floor keeps its mark; other landings keep the dancer's displacement; the closer takes the partner's
displacement; a contact foot takes the displacement of the partner foot it touches.
OPEN_APART = 0.35 (hold) + 0.127 (5 inches, middle of "about 4 to 6 inches", tangotopics.com) + 0.003 (the close
hold's chest ellipse overlap: fronts 0.161 + 0.192 m ahead of the hips at 0.35 apart).

First run (DerivedData/content-r14-probe/gen1, flat gap):
- settled poses in the open part: 0.11 to 0.135 m in every figure;
- mid step: ochos.back and vals.ochos.back peak 0.173 (she leaves before he arrives), parada dips 0.061 at beat 3
  (her ocho step crosses in front of him on a chord), sacada 0.097, ochos.forward 0.110;
- contact moments, about 0: sacada beats 4.5 to 6.5 (his sacada step, weight in her space), sanguchito 4.25 to
  7.0 (his weight on the feet round hers) and 9.25 on (her pasada, then the close);
- ocho.cortado can be open only at beat 2: the cut puts both back on the feet they started on, which never move.

## 2026-12-08: second pass, content suites green, band waits on the lean

Changes: contacts take the displacement of the partner foot where it stood as the movement began (the sacada step
had landed 0.102 m from her vacated left, SacadaFamilyTests wants under 0.1); a retarget runs along the authored
line between the weighted feet; authored vias move with the standing foot; the sanguchito opens from movement 1
(her extended left keeps its mark; opening on movement 0 put a new own feet row at follower 5, 0.016 m into, and
broke FeetMotion's collect at m0); sacada follower 1 routed beside (CouplePoseSolverTests.freeFootComesInBeside, travel
0.488, closest 0.188 without it; routing follower 5 instead gave margin 0.0644 and missed the test).
Weighted feet apart per movement: parada 0.480 0.479 0.479 0.479 0.370 0.350; sacada 0.480 0.480 0.367 (his sacada
step) 0.480 0.480 0.370 0.350; sanguchito 0.306 0.480 0.451 0.380 (his weight on the inside of her foot) 0.480 0.480
0.332 0.350 0.350; ochos.back, ochos.forward 0.480 0.480 0.350 0.350; ocho.cortado 0.481 0.350 0.350 0.350.
Export DerivedData/content-r14-1 (HEAD 0f5129d plus the patch): CouplePoseSolver, ClearanceMargin, LegClearance,
OwnFeetClearance, SacadaFamily, FeetMotion, SolverPelvisRate, BundledSteps, StepValidator: 88 of 88, 84 known, 0
skipped. Full kit (before the last two fixes): 317 tests, failing only HumanRigTests (lean and arms, body-r14) and the
new band test.

Lean: the chest gap measured on the drawn chest (rings from 0.30 m below the shoulders to the shoulders, turned by
HumanRetarget.leaned) at settled poses is 0.078 to 0.100 at 0.48 apart (flat 0.11 to 0.135), because leanRoom gives
2.5 to 3.5 deg there and 9 deg mid step in the back ochos (leaned 0.059). The open embrace lesson at 0.52 with the
full 10 deg: leaned 0.077, flat 0.201. With today's lean model the leaned gap falls from 0.117 at 0.47 apart to
0.077 at 0.52 and reaches 0.127 again only near 0.60. Asked body-r14 which lean lands before fixing OPEN_APART.

## 2026-12-08: item 2 (DG-69), shod probe on the open embrace patch. DEFER(DG-69)

Export DerivedData/content-r14-2: HEAD 0f5129d, DerivedData/content-r14-open.patch, DerivedData/body-r13-shod.patch
(sandal 7.5 cm, his heel 2.5 cm). Kit: 317 tests, 0 skipped, failing as listed below.
- ocho.cortado: cleared. Partner legs 0.058 (body-r13 shod baseline) to 0.1309 m; it leaves the margin list too
  (bare 0.1309 as well), so its DG-143 exemption (pinned 0.0612) comes off ClearanceMarginTests.
- sanguchito: not cleared. Margin 0.0710 to 0.0713 m at beat 6.50 (his right shin stepping back past her left
  shin, movement 4; bare 0.075). Her extended left keeps its mark (opening from movement 0 added an own feet row).
- Close figures, unchanged as expected: basic8 and salida.cruzada margins 0.0609, giro.left 0.0586 (legs 0.059),
  giro.right legs 0.050 (pin 0.0662), backStepsLandOnTheBallThenLowerTheHeel basic8 beat 10, giro.left beats 2 and
  6, salida.cruzada beat 10; ballroom follower level rows (five.step 0.075, side.step 0.065, rock.turn 0.065, ORT
  0.058, back.corte 0.025) as before; the two probe heel tests as expected.
So the patch clears 1 of the 6 shod Argentine rows (ocho.cortado); sanguchito stays 1 mm short. Heels stay off.

## 2026-12-08: lean option probe (scratch, DerivedData/content-r14-probe/gen60)

Same generator at OPEN_APART 0.60 (full 10 deg lean from today's leanRoom), drawn chest gap with the lean, maximum
over each figure (settled poses): parada 0.156, sacada 0.157, sanguchito 0.150, ocho.cortado 0.142, ochos.forward
0.151, ochos.back and vals.ochos.back 0.181 mid step. So with today's full lean the band's middle (0.127) sits near
0.56 to 0.57 apart, not 0.60. Not landed: the distance waits on body-r14's lean model.

## 2026-12-08: rulings applied (lean (a), Q1 to Q4, T12, T13), emulated upright at the open distance

Main ruled (a): OPEN_APART stays 0.480 and the figures stand upright there (body-r14 moves leanFrom past 0.48).
Emulated in DerivedData/content-r14-4 (leanFrom 0.60, leanFull 0.63; body-r14's real change still to come).
- Chest measure in OpenEmbraceDistanceTests: seven rings of HumanRig.chest, 0.30 m below the shoulders to the
  shoulders, each turned by HumanRetarget.leaned, compared ring with ring at the same height, negative when one ring
  reaches inside the other. This reads the ochos.back mid step peak at 0.141 (the 0.173 earlier was the flat hip level
  ellipse), so T12's 0.15 holds with no re-timing.
- Settled gaps upright (band 0.1016 to 0.1524): parada 0.124, 0.113, 0.113, 0.113; sacada 0.111, 0.123, held, 0.127,
  0.125; sanguchito 0.117, held, held, 0.131, 0.131; ochos.forward 0.103, 0.103; ochos.back and vals.ochos.back 0.119,
  0.119; lesson.embrace.open 0.127 (now 0.48 apart, scripts/content/author_lesson_open.py, note cites R9 and Tango-L).
- Held (main's Q2), withKnownIssue DEFER(DG-179): sacada movement 2 (his sacada step, chests overlap 0.018 m),
  sanguchito movement 2 (his weight on the outside of her left foot, 0.070 m; 0.091 only with movement 1 at 0.51,
  which puts movement 1 at 0.146, not kept), sanguchito movement 3 (inside, 0.053 m).
- Per frame, open part: parada least 0.039 at beat 3.05 (her ocho step on a chord in front of him); sacada least
  -0.024 at 5.50 (held window); sanguchito least 0.043 at 5.75; ochos.forward 0.099 to 0.106; ochos.back 0.119 to 0.141.
- Sanguchito movement 4 stands 0.52 apart: her chest is turned 40 deg from facing him, so at 0.48 the chests read
  0.091; 0.52 reads 0.131. Movement 1 at 0.51 was tried (lifts movement 2 to 0.091 only), not kept.
- ocho.cortado: upright at the open distance, opening by her ocho step adds an own feet row (follower 1, 0.019 m
  into, beat 3.18); opening by his back step (0.40 m) puts the legs 0.046 m apart (beat 4.20). Back to its HEAD marks,
  labelled close (T13), DG-143 exemption kept; sent to main for a re-ruling.
- CouplePoseSolverTests.moveAsideEasesInAndOut counts 58 against 59: ochos.forward follower 0 now routed instead
  of moved aside, sanguchito leader 8 no longer passes near; asked main about the bound (file not mine).
- author_steps.py is handed to giro-r14; my hunks wait in DerivedData/content-r14-author_steps.patch.

## 2026-12-08: sanguchito hands against the open distance (export content-r14-5)

Export: HEAD e112cf0, my DG-179 patch applied with `patch -p1`, plus body-r14's in-tree T14 (leanFrom 0.503,
SequenceEmbrace.swift, Dissociation.swift, HumanRigTests.swift). Kit slot held for every run.

body-r14 reported that his right hand sits 3.8 to 7.0 cm in front of her back plane in the sanguchito
(handsRestOnThePartnersBack, bound 3.5 cm). The cause is her chest staying 25 to 40 deg turned from him. Turning her
chest further toward him is closed: SAND_FT 220 is the arm reach limit (content-r13: 225 misses by 1.9 cm), and the
T4 clamp (9a96831) holds the chest within 60 deg of the pelvis.

Settled chest gaps for sanguchito movements 1, 4, 5 against the weighted feet distance in its open part:

| apart | m1 | m4 | m5 | hands |
|---|---|---|---|---|
| 0.48, m4 0.52 (previous) | 0.117 | 0.131 | 0.131 | fail at m1 (3.61, 4.06) and m5/6 (8.13 to 9.03) |
| 0.44, m4 0.48 | 0.077 | 0.091 | 0.091 | fail at 8.13, 8.58, 9.03 |
| 0.46 flat | 0.096 | 0.072 | 0.072 | fail at 4.06, plus openFiguresHold hand line |
| 0.44 flat | 0.077 | 0.052 | 0.052 | pass (hands, openFiguresHold for sanguchito, armsReach, clearance margin 0.075, overlap) |

Contacts at 0.44 flat: m2 0.045 (inside the union band, so no longer a known issue), m3 -0.015. Sacada m2 -0.020
with T14 lean.

Applied in tree: SAND_APART = 0.44 in author_steps_sacada.py, and OpenEmbraceDistanceTests gives the sanguchito
the T12 union band 0.025 to 0.1524. Held for main's ruling (sent 2026-12-08).

Failures left on this export that belong to body-r14: openFiguresHoldTheOpenEmbrace superset still lists
tango.ocho.cortado (close since T13), and openLessonLeansAndReachesAtHalfAMetre, pelvisAndChestFaceTheRightWay
("no leaning pose"), and leanCarriesTheShouldersForward fail because the lesson now stands upright at 0.48.

## 2026-12-08: ocho cortado back hand, her chest in movement 0

clamp-r14 (notes 2805419): with the cortado labelled close, her left hand cannot reach his right shoulder blade at beats
1.66 to 2.38. Her chest is at 180 while his turns to -15, which leaves her shoulder 0.12 to 0.16 m to his left.
Measured on export content-r14-6 (HEAD 076955a plus the DG-179 patch), kit slot held, changing only the follower torso
in movement 0:

| torso | handsRestOnThePartnersBack |
|---|---|
| 180 (HEAD) | fails at 1.81, 2.06, 2.32 |
| 195 | fails at 1.55, 1.81, 2.06, 2.32, 2.58 |
| 165 (square to his -15) | passes; armsReach, clearance margin, everyStepStandsUpright, StepTechnique pass too |

Source for 165: the figure's own note ("The follower's chest stays toward the leader while the hips pivot") and
Fredosaurus ?p=28. Her feet are at 135, so the chest is 30 deg off the pelvis, inside the T4 60.
Waiting on giro-r14's author_steps.py commit before editing.

## 2026-12-08: DG-179 landed, b74a1c6

Gate: clean export of HEAD 70003da (body-r14's leaning pose swap) plus the DG-179 patch (patch -p1, every file
compared with cmp), kit slot held: 325 tests, 0 failures, 0 skipped (xunit). Only notes and tasks commits landed
between the gate and the commit. author_steps.py and author_steps_sacada.py reproduce every committed JSON.
giro-r14's 28a5d46 hunk was taken into the working file first, so the commit does not revert it.
Sanguchito at 0.44 under main's ruling (T12 lower range 0.025 to 0.1016). Cortado close, her chest 165 in
movement 0 (main approved). author_steps.py handed to hand2-r14, then giro2-r14.
Next: T5, T10, T11 in author_steps_sacada.py, one commit per figure; then the T16 shod rerun.

## 2026-12-08: T5 measured before any edit (HEAD f187a1c)

Probes: DerivedData/content-r14-probe/t5.py (authored turns and step directions) and t5solve.py (the standing foot
angle that makes each step run straight from the collect point, standing ankle plus 0.08 m on the free foot's side,
to the kept mark, forward or back; T2 rule). Feasible means the solved standing foot is within 105 deg of the
authored chest (T4: chest to pelvis at most 60, pelvis to standing foot at most 45).

| row | cue | solved standing foot (authored) | turn | chest | gap to chest | feasible |
|---|---|---|---|---|---|---|
| parada F0 | forward around his left | fwd 46.0 (147.5) | -134.0 | 192.5 | 146.5 | no |
| parada F0 | (back reading) | 268.6 | +88.6 | 192.5 | 76 | yes, but the cue is forward |
| parada F1 | forward across | fwd 268.3 (230) | +148.3 | 153 | 115 | no, by 10 |
| parada F4 | pasada forward | fwd 65.7 (90) | -24.3 | 180 | 114 | no, by 9 |
| sacada F0 | change weight, pivot | fwd 277.1 (180) | +97.1 | 180 | 97 | yes |
| sacada F1 | forward across | fwd 236.4 (210) | +26.4 | 125 | 111 | no, by 6 |
| sacada F5 | forward | fwd 48.5 (90) | -41.5 | 135 | 86.5 | yes |
| sanguchito F0 | back with left | back 127.7 (225) | -52.3 | 190 | 62 | yes |
| sanguchito F1 | back with right | back 248.8 (270) | -21.2 | 220 | 29 | yes |
| sanguchito F6 | close round his foot | fwd 292.0 (300) | -8.0 | 220 | 72 | yes |

The pivots in place (parada F2 -140, sacada F2 -120, sanguchito F7 -80.9) carry no step. They are the turn to
face his left or to face him, so under T5 they are exits (90) or stops, not ocho pivots.
The ochos rows step at 5 to 30 deg (forward) and 104 to 114 deg (back) off the standing foot with 90 deg pivots.
Those rows are listed in T5 as shod rows only.

## 2026-12-08: T5 sanguchito landed, a1d90f5

F1 standing left 270 to 248.8 (turn -21.2), landing right 248.8; F5/F6 left 292 (pasada straight forward). F0 kept
(0.11 m step, no straight solution). StraightStepTests: on the previous content F1 reads 20.31 deg off, F6 8.31
(fail); on a1d90f5 both within 0.5 (pass). Full kit on export content-r14-7: 326 tests, 0 failures, 0 skipped.
OwnFeet holds 68; the sanguchito own feet rows F0, F1, F6, F7 stay held, so no row cleared.
DG-171 fixture (CouplePoseSolverTests.moveAsideEndingOnItsMarkIsNotACrash) pinned to its old 270 angles, approved by
solver-r14. Falsified: with the move aside switched off in the export (asideMove = .zero) it fails "the probe's
follower 1 is moved aside"; restored, it passes.

Main's T5 ruling: the infeasible rows keep their headings, filed by main as a DG-138 follow-up. Needed turns and
angle from the chest (from the table above): parada F0 -134.0 turn, 146.5 from chest 192.5; parada F1 +148.3,
115 from chest 153; parada F4 -24.3, 114 from chest 180; sacada F1 +26.4, 111 from chest 125.

## 2026-12-08: T5 sacada landed (4b4f187); T10 measured

Sacada F5: her right 90 to 48.5 before her step in front of him, left lands 48.5, exit pivot to face him 131.5.
Clears OwnFeet row tango.sacada follower 5 (held 68 to 67, floor slides measured). Falsified on the old sacada:
StraightStepTests 38.8 deg off, OwnFeet 0.033 m into the standing foot. Full kit 326/0/0.

T10 (sanguchito F1 start): at the end of F0 her left (0.0, 0.30, angle 270) sits 0.078 m along her right's line
(right at (-0.06, 0.35), angle 225) and 0.007 m to its side: the feet overlap in line. Their angles are already
45 deg apart (the sourced heel V spread), so the fix is a position change. Either option (feet apart, or heels
touching in a V) moves SAND_L1, which anchors his O and I marks, her back step (R2), SAND_FT's arm reach and the
sandwich chest gaps. Treat it as a re-tune of the whole sandwich, measured on the kit.

## 2026-12-08: T16 shod rerun on HEAD c123ec1 (export content-r14-8)

Overlay DerivedData/content-r13-probe/shod.patch applied with patch -p1. The HumanRig hunk (leader heel, follower
sandal) and the OwnFeet rest pitch hunk applied. The FootAngleTests hunk is already upstream, so it rejected and
the leftovers were removed. Kit slot held. 326 tests, 245 failing, 225 of them FootShapeHeelTests, which assert the
bare rig and fail by design under the overlay.

DG-69 rows, shod:
- partner legs under 0.06: giro.left 0.059 (beat 6.85), giro.right 0.050 (6.15), ocho.cortado 0.058 (4.05, close
  at HEAD marks).
- margin under 0.072 with no ruling: basic8 0.0609, giro.left 0.0586, salida.cruzada 0.0609, sanguchito 0.0708
  (0.071 at beat 6.50, his right shin to her left shin).
- exempt pins broken: giro.right 0.0502 (pinned 0.0662), ocho.cortado 0.0576 (pinned 0.0612).
- own feet rows failing only when shod: ballroom.tango.five.step follower 1 0.002, ocho.cortado follower 0 0.004,
  sacada follower 1 0.006, sacada follower 5 0.010 (clear bare since 4b4f187).
- also shod only: backStepsLandOnTheBall (basic8, giro.left x2, salida.cruzada follower right back steps), and
  ballroomTangoHoldsItsLevel follower pelvis travel 0.025 to 0.075 over its pins.

Under T16 the giros still fail shod, so the FWF-cited elastic opening of giro() (gap 0.025 to 0.05) is the next
step. giro() belongs to giro2-r14. The sanguchito at 0.44 is still 0.001 under the margin shod.

## Handover for content2-r14 (T10, T11 on tango.sanguchito)

Generator: sanguchito() in scripts/content/author_steps_sacada.py. Regenerate with
`python3 author_steps_sacada.py <dir> tango.sanguchito` into a scratch dir, then copy only that JSON.

Sandwich anchors (moving any of these re-tunes the whole figure):
- SAND_L1 (0.0, 0.30): her left after the back ocho. His O (outside, along unit(45) by SANDWICH_OUT 0.128) and
  I (inside, along unit(255) by 0.12) are built from it, and so is her back step R2 (SAND_BACK 0.30 along fw(270)).
- His right steps back to B (SANDWICH_BACK 0.35, SANDWICH_BACK_SIDE 0.05); HL_TURN, SANDWICH_VIA and
  SANDWICH_OUT_VIA route his feet; her close C and pasada P are built from I and his left's heading hl.
- SAND_FT 220: her chest. It is the arm reach limit (225 misses by 1.9 cm, HumanRigTests.armsReach...).
- SAND_APART 0.44: the open distance (main's ruling: band 0.025 to 0.1016 for this figure only, chosen by his
  right hand's reach, HumanRigTests.handsRestOnThePartnersBack; 0.46 fails at beat 4.06).
- SAND_FEET (225, 270, 248.8, 248.8) and SAND_LA6 292: T5 straight steps (StraightStepTests rows 1 and 6).
  CouplePoseSolverTests.moveAsideEndingOnItsMarkIsNotACrash pins its own angles to 270, so it no longer follows these.

What T10 and T11 must keep: partner legs at least 0.06 (bare today 0.0600025 at beat 6.15, his right shin to her
left shin, exactly at the floor); content margin 0.072 (bare 0.075 at 6.50; shod 0.0708, DG-69); arm reach 1 cm;
hand behind her back 3.5 cm; chest band above; StraightStepTests within 0.5 deg; open_embrace.apply with
open_moves [1..6], closer leader, the four named contacts; OwnFeet held count only shrinks, a row counts as
clear only if clear at floor level too (the test measures floor slides).

Known issues in the figure today:
- OpenEmbraceDistanceTests contact "tango.sanguchito 3" (chests overlap 0.015, DEFER(DG-179)).
- OwnFeetClearanceTests.throughToday: sanguchito leader 2, 3, 4 and follower 0, 1, 6, 7 (DEFER(DG-138)).
- Shod margin 0.0708 under 0.072 (DG-69).
T10 geometry: at F1 start her left sits 0.078 m along her right's line, 0.007 to its side (overlapping in line);
the angles are already 45 apart. T11 rows: F6 and L3 collect false, L2 and L4 vias (research T11, low confidence).
Probes: DerivedData/content-r14-probe/t5.py and t5solve.py.
