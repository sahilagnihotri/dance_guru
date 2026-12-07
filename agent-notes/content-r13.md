# content-r13 notes (round 13, 2026-12-07)

## 2026-12-07: item 1 (R9, DG-175) measured, no content change yet

Probe on 0d350cb (scratch, DerivedData/content-r13-probe/ProbeR13Embrace.swift): closest distance between the two
rigs' chest ellipses (HumanRig.chest, DG-177), every 0.05 beat. The plain hold at beat 0: 0.002 m. tango.parada
beats 3.5 to 4.2: 0.026 to 0.064 m. tango.ochos.forward 3.6 to 4.1: 0.023 to 0.026 m. The sourced open embrace gap
is about 4 to 6 inches, 0.10 to 0.15 m (tangotopics.com/topics-dictionary/open-embrace/), 0.11 to 0.17 scaled. So
both windows are already nearer than the source: bringing the partners nearer would move away from R9. What cramps
the joined hold is her lateral offset round his right side (open side shoulders 0.618 m apart, body-r12), not the
chest gap. Hold beyond his skeleton left shoulder: parada least 0.023 at beat 4.00, ochos.forward 0.023 at 3.95
(estimated shoulders: 0.104 and 0.065).

R9 reading (open side, outside both chests, at her shoulder height), hold placed from the skeleton's shoulders:
open side of the line between the chest centres by at least parada 0.365, ochos.forward 0.303, sacada 0.180,
sanguchito 0.099, ochos.back 0.368, giro.left 0.452, cruzada 0.270 m. Least chest ellipse depth of either wrist in
either chest: sanguchito 0.99 (beat 5.00), every other figure 1.44 or more. "In front of both chest centres" dips to
-0.13 (sanguchito beat 9.3), so it is not asserted.

With the drawn (estimated shoulder) hold, the test written for R9 (SacadaFamilyTests.holdSitsBetweenThemOnTheOpenSide):
parada open side 0.414, depth 2.00, 0.042 to 0.060 m above her right shoulder; sacada 0.213, 1.48; sanguchito
0.084, depth 0.708 at beat 4.97: his left wrist inside HER chest ellipse in the sandwich (his torso 45, hers 215),
the hold pulled in toward her right shoulder. 0.787 with her chest at 225. Sent to main for a ruling (the fix is in
HumanRig.joinedHands, body-r13's file).

## 2026-12-07: item 2 (R2, DG-111) grid, nothing changed

Scratch grid (DerivedData/content-r13-probe/rtgrid.py and ProbeR13Rock.swift, data in rtv/metrics.tsv and
rtv/swift.tsv): RT5 side 0, -0.03, -0.06, -0.09 (across), back 0.12 to 0.30, her frame -45 to -75, finish centre
mix none, 0.15, 0.30 (content-r12's patch). HEAD control reproduces legs 0.0649 and level L 0.034 F 0.054.
- On his LF's line a back step needs 0.30 to clear heel over toe. Back 0.30 on or near the line (side 0 to -0.06)
  with her frame -55 to -75: his left thigh 0.000 to 0.046 m from her left thigh on step 6 (beat 9.2).
- Her step 6 (BallroomFigureTests, under 0.6 m, no source) is 0.67 to 0.87 m in every CBMP row; the finish centre
  shortens it only by giving up his visible close (0.06 to 0.10, test 0.15) and side (0.13 to 0.21, test 0.15).
Full kit on the best row RT5 = (-0.09, 0.30, -45), HEAD finish (export DerivedData/content-r13-c): 307 tests, 19
failures, 0 skipped. Landing test on step 5 passes. Fails: level rock turn L 0.059 F 0.068, side step L 0.059 F
0.067 (pins 0.038 / 0.059 / 0.037 / 0.060); her step 6 0.871; new own feet rows rock turn leader 5 (0.036 into),
leader 6 (0.025), follower 5 (0.023), follower 6 (0.033) and the same in the side step; side step rock 6 0.000;
side step legs 0.0731 against 0.082. Sent to main for a ruling. DEFER(DG-111)

## 2026-12-07: item 3 (R7) sanguchito chest 220

R7 asks 225 (square to him). Kit HumanRigTests.armsReachTheirTargetsFromTheSkeletonsShoulders, her left hand from
the skeleton's shoulder, worst miss in the sanguchito (gate 1 cm): 225 0.019 m (beats 3.75 to 4.05), 222.5 0.013,
221 0.008, 220 0.005. 220 taken: 5 degrees short of square, room for the app skeleton's 2 mm.
Gates (export DerivedData/content-r13-d of 0d350cb with the script and JSON): kit 307 tests, 0 failures, 0 skipped;
app unit suite (DanceGuruTests, slot) exit 0. Falsified: with 225 in the same export the app's
HumanFigureTests.skeletonLandsOnThePose fails in both mirror modes (exit 65); back to 220 it passes (exit 0).

## 2026-12-07: item 1 test falsified (not committed, waits on main's ruling)

SacadaFamilyTests.holdSitsBetweenThemOnTheOpenSide (copy in DerivedData/content-r13-probe/SacadaFamilyTests.r9.swift)
on 1185dc7 (sanguchito chest 220): parada and sacada pass; sanguchito fails, his left wrist 0.747 deep in her chest
ellipse at beat 4.97 (0.708 at 215, 0.787 at 225). Falsified in the export: the hold put inside his chest (his
shoulder middle, 0.1 m down) fails the chest check in all three figures; the hold put 0.2 m out past his right
shoulder at her shoulder height (closed side, outside both chests) fails only the open side check (-0.41 m).

## 2026-12-07: item 4 (DG-163) bundling run, stopped with the list

Export DerivedData/content-r13-e of 1185dc7, OS2 unchanged (-0.15, 0.08), handover rows in BallroomFigureTests:
307 tests, 8 failures, 0 skipped. Arms and SolverPelvisRateTests pass. Failing: level pins missing (leader 0.035,
follower 0.084), staccato swivel m1 leader 0.510 (rock.turn leader 1 has 0.52), margin 0.0649 at beat 1.50 (the
rock turn's LF walk pair), own feet leader 7 0.040 into (beat 10.96), follower 9 0.017 (13.63), follower 11 0.033
(15.49), follower 14 0.028 (19.47). OS2 reading asked of main: the app has no promenade link; the closed
promenade's "RF forward and across" lands 0.25 m from his LF and travels 0.737 m (0.584 in the five step); in the
swivel his LF is 0.30 m behind the held RF, so 0.25 from the LF would be a step back. DEFER(DG-163)

## 2026-12-07: item 1 landed, the shared R9 reading (main's final version, merged with body-r13's)

SacadaFamilyTests.holdSitsBetweenThemOnTheOpenSide replaces holdStaysOutBeyondHisShoulder. P is the middle of the
two palm middles. (a) open side of the chest centre line > 0; (b) wrists and palm middles chest depth >= 1 in both
chests; (c) palms 0 to 0.22 m above her right shoulder; (d) P 0 to 1 of the way from his left shoulder to her right.
(d) reads the skeleton's shoulders: with the estimate it is -0.16 (sacada) and 1.25 (sanguchito) on HEAD; with the
skeleton's 0.14 to 0.42 (sacada), 0.18 to 0.61 (parada), 0.11 to 0.9996 (sanguchito, thin). Sanguchito beat 4.97
(b) 0.747 held as withKnownIssue DEFER(DG-178), keyed to beats 4.8 to 5.2 only. The old measure, beyond his left
shoulder, printed only: parada 0.097, sacada 0.052, sanguchito 0.197.
Kit on an export of f7f07af with the test: 307 tests, 0 failures, 0 skipped. Falsified (each run in the export,
then restored): A, the hold in his chest: (b) fails in all three; B, the hold 0.2 m past his right shoulder (closed
side): (a) fails in all three (-0.41) and the DG-178 known issue goes unrecorded; D, the hold moved 0.7 of the way
along the shoulder line: (d) fails in all three (parada and sacada on (d) alone).

## 2026-12-07: DG-111 ruling (main): HEAD stays, the grid above is the record

Main: the true CBMP step 5 costs a 0.87 m quick for her (Blackford "no big steps"), 5.9 to 6.8 cm bob (Moore,
DeChenne "virtually no rise and fall") and 8 new own feet crossings; the 0.6 m bound does not rise. DEFER(DG-111)

## 2026-12-07: DG-163 ruling (main): the swivel stays unbundled

OS2 stays 0.08, marked unsourced with the R4 check in its comment. Of the 8 failures of the bundling run, the
staccato row and the 0.0649 margin row would be acceptable (same LF walk shin pair as the rock turn); the follower
level 0.084 (highest of any ballroom figure) and the four own feet rows (leader 7, follower 9, 11, 14) are not.
Those are the swivel's blockers. DEFER(DG-163)

## 2026-12-07: item 5 (R1, molinete pivots in the giros, media luna, vals.turn): measured, not landed. DEFER(DG-138)

Tried a post-process (copy at DerivedData/content-r13-probe/author_steps.straight.py, not committed). After each of
her travelling steps, the standing foot points along the step line: along it for a forward step, against it for a
back step, square to it for a side step. The moving foot lands parallel. Marks and her chest are unchanged. Every end
mark then reads (0, +-0.419) or (+-0.586, 0) in the standing foot's frame, so the steps are straight. But:
- Pivots needed. giro.left: -56.7, -176.6, +176.6, +3.4 (giro.right mirrors). vals.turn: 96, -36, -54, 144, 126,
  -36, -54, 144. media.luna: 106, -24, -36, 0, 36, 24, -106. Pivots of 144 to 177 degrees before a side or back step
  are not a molinete.
- Cause. Her feet stay on the hold circle and each step carries a foot 180 degrees round him, so the chord of the
  side step runs from in front of him to behind him. It is 93 degrees off the forward chord.
- Media luna alone (export g, HEAD f7f07af plus the change to media.luna only): kit 307 tests, 40 failures, 0
  skipped. All 40 come from HumanRetargetTests' hips and chest invariant: "hips face away from the chest" and "left
  hip on the right" at tango.media.luna follower beats 3.10 to 3.35, its slow forward step (hips 226 against chest
  360, 134 apart).
- The solver's "33 degrees short" reading would make every giro step straight BACK, which contradicts the forward
  and side cues. Not taken.
A fix needs geometry rather than pivots: her marks off the hold circle (GiroAxisTests pins her standing foot on it,
DG-42), or her chest turning with her hips (body). That needs main's ruling.

## 2026-12-07: item 6 (DG-69, shod follower content): measured, nothing landed. DEFER(DG-69)

Shod overlay: DerivedData/content-r13-probe/shod.patch, body-r13's probe (export body-r13-c) reduced to three hunks.
It dresses the default rigs in the sandal (7.5 cm) and his 2.5 cm heel, has FootAngleTests read rig.legs, and
pitches the own feet volume by restPitch. Applied to HEAD f7f07af, export h.
- Baseline shod kit: 307 tests, 10 failing tests, 0 skipped. The list matches body-r13's notes at 32c3d7f: partner
  legs giro.left 0.059, giro.right 0.050, ocho.cortado 0.058; exempt pins giro.right 0.0505 and ocho.cortado
  0.0576; under 0.072: basic8 and salida.cruzada 0.0609, giro.left 0.0586, sanguchito 0.0710; ballroom follower
  level rows over their pins (five.step 0.079 against 0.062, and so on); and the body and solver rows.
- Ballroom level rows, strides: WALK (0.30 m, unsourced, R3 "stride stays 0.30") cannot shorten. At 0.295, 0.29,
  0.28 and 0.26 the generator stops: "ballroom.tango.walks leader 1: no beside then across route" (a CBMP step
  needs at least 0.295 m for the heel to clear the standing toe). No content route exists for these rows: they
  need a pin ruling or a body change.
- Argentine rows, spacing probe (shift.py: every follower mark of tango, milonga and vals moved dy farther from
  him along the line between their centres; a sensitivity probe, not a fix):
  - dy 0.01: giro.right 0.0599 (still under the 0.06 floor), giro.left 0.064, ocho.cortado 0.065; basic8 and
    salida.cruzada 0.0707, under 0.072; sanguchito clears.
  - dy 0.02: every partner legs row and every exempt pin clears (giro.right 0.069, ocho.cortado 0.069); one is
    left under the margin, giro.left 0.0683.
  - dy 0.03, full shod kit: clears the three clearance tests (partnersLegsNeverMeet, exemptFiguresHoldTheirMeasuredGap,
    figureKeepsRoomForTheFootPathChange). It breaks 18 others: crosswalk exact tracks, GiroAxisTests constant
    distance, media luna and salida cruzada figure tests, parada and sanguchito sandwich geometry, arm reach and
    joined palms (HumanRigTests), bundledStepsHaveNoIssues. So 2 to 3 cm more room at her end is what the shod
    legs ask. No source gives it, and the close embrace and the giro axis are pinned at today's hold
    (HOLD_RADIUS 0.355). A per figure re-author at +2 to 3 cm would be a fitted, unsourced number.

## 2026-12-07: handover (content-r13)

Landed: 1185dc7 (sanguchito 220, item 3), 3360c9f (joined hold test on the R9 reading, item 1), ca5ce1a (OS2
unsourced, item 4). Notes: f7f07af, c7da926, 1e57c40. Nothing pushed by this worker.
Held, each with numbers above:
- DG-111: rock turn CBMP step 5, HEAD kept.
- DG-163: outside swivel stays unbundled.
- DG-138: giro, media luna and vals.turn pivots. Geometry blocks them; needs main's ruling on her marks off the hold
  circle or her chest following her hips. The touching and in-line rows wait for a source.
- DG-69: shod content. Ballroom strides cannot shorten below 0.30. Argentine rows need 2 to 3 cm more hold distance,
  which is unsourced; rulings (a), (b) or (c) were sent to main.
- DG-178: sanguchito beats 4.8 to 5.2 joined wrist in her chest (body-r13's joinedHands).
Watch: the sanguchito's (d) reading reaches 0.9996 with skeleton shoulders, so recheck it after body-r13's shoulder
switch (DG-175).
Probes, not committed, in DerivedData/content-r13-probe/: shod.patch, shift.py, author_steps.straight.py, fals.py,
fails.py.

## 2026-12-07: item 7 (DG-69, hold distance from the R9 chest gap): stopped before any edit, the premise does not hold

Probe ProbeR13Embrace on HEAD f7f07af. Chest gap is the closest approach of the two chest ellipses, flat, each
0.05 beats:
- At rest the hold is the close embrace. tango.pause, weightchange, lesson.embrace.close and walk: 0.002 m (chests
  touching, as close embrace is defined). Only tango.lesson.embrace.open stands apart: 0.201 m.
- The failing shod rows by embrace:
  - close: giro.left (gap 0.000 to 0.024), giro.right (0.000 to 0.019), basic8 (0.000 to 0.053),
    salida.cruzada (0.000 to 0.053);
  - open: ocho.cortado (0.000 to 0.007), sanguchito (0.000 to 0.021).
  - Other open figures: parada 0.000 to 0.064, ochos.forward 0.000 to 0.026, sacada 0.000 to 0.056, ochos.back
    0.000 to 0.110.
- The R9 band (4 to 6 inches, 0.10 to 0.15 m) is the open embrace gap. It cannot set HOLD_RADIUS, which is the
  close embrace hold that 36 of 44 Argentine figures stand in, gap 0.002 by definition. The four close rows,
  including the worst one (giro.right 0.050), get no sourced room from it.
- For the 8 open figures the source asks about 0.10 to 0.11 m more at their closest, not 2 to 3 cm. The app dances
  them "in open arms at the close distance" by design: Embrace.leanRoom leans only from 0.47 m apart
  (SequenceEmbrace.swift). Bringing them to the band means re-authoring the open family and the lean, a design
  change beyond a value. It would clear ocho.cortado and sanguchito; it does nothing for the giros, basic8 and
  salida.cruzada.
No pin edited, nothing committed but these notes.

## 2026-12-07: final ruling (main), worker released

(2): the shod Argentine rows are held under DG-69. DEFER(DG-69). The open figures danced at the close distance,
about 0.10 m short of the sourced open embrace gap, are filed as DG-179: a re-author together with the lean model.
DEFER(DG-179)
