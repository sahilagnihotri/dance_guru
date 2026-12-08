# luna-r15 notes (round 15, DG-181 media luna)

## 2026-12-08: setup

Export DerivedData/luna-r15-1 (HEAD 767594c). HEAD's three generators reproduce all 37 bundled step files byte for
byte. Probes in the export only: Tests/DanceGuruKitTests/Probe/ProbeLunaVariants.swift (partner legs as
ClearanceMarginTests.minimum, own feet rows as OwnFeetClearanceTests.worstDrawn, worst legs per movement) reading
DerivedData/luna-variants/<name>/tango.media.luna.json, and ProbeLunaTrace.swift (per beat feet, knees, yaws, and
whether the solver took a BesideRoute). Variant builder: scratchpad luna_var.py (media_luna with knobs).

## Measured: levers on the leader and her body (straight steps, partner legs worst, beat, pair)

Per movement minimum in brackets for F2.
- HEAD (feet pointed at him): 0.1445 at 2.25; own feet held F0, F1, F2, F4, F5, F6.
- Straight steps: 0.0057 at 2.30, his right shin to her left shin (F2 0.006); own feet F6 only.
- His free right collected behind (0.07, 0.10) at her side landings: 0.0064; at every step: 0.0029 (plus leader L5 0.025).
- Her hips 45 toward him at F1 (U1 key): 0.0006; with his foot behind: 0.0133 at 2.55 (his standing left shin).
- His turn (feet and torso) at F2 150 instead of 180: 0.0048 (plus leader L3 0.010); 120: 0.0037; 210: 0.0054.
  At F1 90 instead of 120: 0.0078; 150: 0.0129 at 2.55.
- Her chest 90 from the pelvis (giro family cap): 0.0055.
None reaches 0.06. Not his standing foot, his pelvis or his free foot.

## Cause: the solver's BesideRoute swings her uncollected free foot round with the pivot

Turning only her F2 heading off the step line moved the legs between 0.004 and 0.092 with no pattern (+0.2 deg 0.0061,
+1 0.0078, +5 0.0918, -1 0.0917, -10 0.0036, +-20 0.09). Trace (beats 2.0 to 4.0):
- Straight steps: CouplePoseSolver.besideRoute is taken (routed). It builds the route in the standing foot's frame
  (start, collect knot, end, each in that frame) and maps it back with the standing foot as it turns. Her F2 starts
  0.458 m out to her left (local (-0.458, 0)); the -54.6 pivot is done by t 0.3 (StyleAction pivotEnds) while the foot is
  still 0.4 m out, so the foot is carried round her ankle at that radius, toward him: at beat 2.55 it is at plan
  (-0.071, -0.001), on his standing left foot (-0.06, 0). That is the 0.013 (his standing shin) and 0.006 (his right).
- -1 deg: besideRoute refuses (not routed), the foot takes the FootPath through the collect point in the floor plan
  with the move aside, comes within 0.068 m of her ankle at beat 3.10 and steps out: legs 0.0917.

## Fix in content: an authored route through the collect point (R1, T2)

media_luna(straight=True): follower movement 2 gets via points at the collect point (standing ankle plus COLLECT_GAP on
the free side) as her feet stand before the pivot, (-0.353, -0.096), and after it, (-0.292, -0.138), collect off.
Probe: legs 0.0917 at 2.25, his right shin to her left thigh; per movement 0.156 0.098 0.092 0.216 0.115 0.139 0.208.
Via the first point only 0.0917, the second only 0.0878; with his foot behind as well 0.0982 (not needed).
Own feet: F0, F1, F2, F4, F5 clear, F6 stays (0.034, the close, as on HEAD); no leader rows.
The pivot keeps the solver's timing: done by 0.3 of the movement, before the foot is in (the foot is 0.30 to 0.46 m
from her ankle while the standing foot turns, collected at 3.05 to 3.25). Via points leave out latePivot,
collectedPivot and besideRoute. As in the figure before straight steps, which pivots 60 with the foot out.

## Kit on the export (probes included): 330 tests, 1 failure, 0 skipped

FeetMotionTests.freeFootPassesTheCollectPointAtSpeed: tango.media.luna m0 follower, ratio 0.254 against 0.25 (a
collected pivot must rest). It comes with straight steps alone (movement 0 is the same with or without my F2 route).
m0 is the first back step from the hold, +124.7 pivot (T2/T3); her left starts 0.12 m from her right, inside
collectedWithin 0.125, so collectedPivot does not start late. Trace: besideRoute, the foot goes 0.120 to 0.074 from
the ankle while she pivots (done by t 0.30, world speed peak 0.023 per 0.02 of the movement), then steps 0.24 back at
0.006 to 0.009; slowest over the middle 0.0058. vals.turn m0 has the same +125.5 pivot but a 0.143 back step, so its
step out is slower against the same pivot sweep.
Tried for m0: via points at the collect point before and after the pivot: own feet follower 0 0.034 into the standing
foot at beat 0.63; after only: 0.034 at 0.60 (the standing toe sweeps 125 deg by t 0.3 across the free side).
Asked main (2026-12-08): the 0.25 is not touched; options (a) solver: besideRoute rests the foot at its collect knot
while the standing foot pivots, (b) hold.

## Prototype (export only, solver not landed): a collected pivot rests at its collect knot

CouplePoseSolver.BesideRoute gets `rest (until, knot)`: where the route is a collected pivot
(collectedThroughPivot), the free foot starts within collectedWithin of the standing ankle and the pivot starts at 0
(no collectedPivot late start), the route clock runs start to the collect knot with a smoothstep ending at the pivot's
end (`until`, the first sample where the standing yaw is within 0.01 deg of its last), then knot to end with a
smoothstep. So the foot is collected, rides the pivot, comes to rest as the pivot ends, and steps out (R1, "collect,
pivot, then step out", main's 2026-12-05 ruling the test encodes).
- First form (every collected pivot route): media luna m0 passes, vals.turn m3 and m7 follower fail (widest 0.137 over
  0.125): collectedPivot's own pass ran with pivotStarts 0 and took the rested route.
- With pivotStarts 0 only: the same vals.turn rows fail. With the start within collectedWithin as well: 0 failures.
- It changes 24 movements, all giro family: every leader pivot in giro.left, giro.right, media.luna and vals.turn
  (his free foot collected through his pivot), and her first back step in media.luna m0 and vals.turn m0.
- Kit (export with my content, the prototype and the probes): 330 tests, 0 failures, 0 skipped, 105 known issues
  (HEAD 110); own feet 564 movements, 48 held (HEAD 53: media luna follower 0, 1, 2, 4, 5). giro.left legs 0.0638 at 6.35
  (pinned 0.0629), giro.right 0.0675, vals.turn 0.0644, media luna 0.092 at 2.25. BACK-HAND tango.media.luna worst
  0.0086 m in front at beat 6.929, arm 0.970 of reach (HEAD's media luna -0.0640): under the 0.035 gate, noted because
  her chest at the end now turns with the straight steps.

## Gate on a clean export (DerivedData/luna-r15-2, HEAD b3f1188, no probes)

Patch DerivedData/luna-r15.patch (apply with patch -p1): media_luna(straight=True) with the F2 route, its JSON,
CouplePoseSolver.restedPivot (BesideRoute.rest), GiroStraightStepTests (media luna in the figures, new
mediaLunaForwardStepPassesTheCollectPoint), OwnFeetClearanceTests (media luna follower 0, 1, 2, 4, 5 out).
Generators reproduce the export's 37 step files byte for byte.
Kit: 328 tests, 0 failures, 0 skipped, 105 known issues (HEAD 110); own feet 564 movements, 48 held (HEAD 53).
Legs: media luna 0.092 at 2.25 (no exemption), giro.left 0.0638 (pin 0.0629), giro.right 0.0675, vals.turn 0.0644.
Falsified on the same export:
- HEAD's solver: FeetMotionTests.freeFootPassesTheCollectPointAtSpeed fails, media luna m0 follower 0.254. Restored: pass.
- HEAD's media luna JSON: herFeetFollowTheStepLine fails 7 issues on the media luna, the route test fails (no
  route), own feet: exactly the 5 removed rows fail as real issues (0.028, 0.032, 0.031, 0.034, 0.028). Restored: pass.
- Straight steps without the F2 route: LegClearanceTests fails (0.006 at 2.30, his right shin to her left shin),
  everyFigureClearsTheMarginOrIsExempt fails (0.0057), the route test fails. Restored: pass.
Not landed: CouplePoseSolver.swift and OwnFeetClearanceTests.swift hold ballroom-r15's uncommitted edits in the tree;
waiting on main for the solver change and the order.

## Landed (rebased on 873c3e9, gate export DerivedData/luna-r15-3, HEAD b962330)

Kit: 328 tests, 0 failures, 0 skipped, 65 known issues; own feet 564 movements, 45 held (HEAD 50: media luna follower
0, 1, 2, 4, 5 out, none added, no leader row). App unit suite (DanceGuruTests, luna-r15-2 export with the same
content and solver change): exit 0. giro.left pin moved to its measured 0.0638 (main's ruling).
Falsified on the rebased export: rest off (route.rest = nil): FeetMotion fails, media luna m0 follower 0.254; F2 route
off: partnersLegsNeverMeet fails, media luna 0.006 at 2.30. Each restored: pass.
Movements the rest changes (24, all giro family): leader m0 to m3 of tango.giro.left and tango.giro.right, leader m0 to
m5 of tango.media.luna, leader m0 to m7 of vals.turn, follower m0 of tango.media.luna and vals.turn. Legs on each
changed figure: giro.left 0.0638, giro.right 0.0675, media luna 0.092, vals.turn 0.0644 (all over the 0.06 rule, the
exempt ones at or over their pins). solver-r14's worse legs came from holding her foot collected through the pivot on
the old marks; this rest only times a foot that is already collected at the start.

## 2026-12-08: DG-69 giro shod rows (T16), prototype

HEAD 581ecfb+ (e1c0c97), shod overlay content-r13-probe/shod.patch (exports luna-r15-5 shod, luna-r15-4 bare).
Shod baseline: giro.left 0.0457 at 7.30 (his right shin, her left shin, her close: the straight chord from her
back cross at (0.29, -0.12) to the hold mark (0.06, 0.35) passes his right leg); giro.right 0.0502 at 6.15 (his
left shin to her right thigh, her last cross behind).

Opening alone (radius HOLD_RADIUS + d, giro() eases out and back), worst legs shod / bare:

| d | giro.left | giro.right |
|---|---|---|
| 0 | 0.0457 / 0.0638 | 0.0502 / 0.0675 |
| 0.02 | 0.0485 / 0.0678 | 0.0598 / 0.0784 |
| 0.03 | 0.0500 / 0.0689 | 0.0541 / 0.0711 |
| 0.04 | 0.0516 / 0.0704 | 0.0658 / 0.0846 |
| 0.05 | 0.0535 / 0.0723 | 0.0698 / 0.0886 |

giro.left needs its close routed: via a point on her circle halfway round from where the left leaves to where it
lands, then her collect point (T2). The circle point's radius and angle hardly matter (0.37 to 0.43 m, 15 to 40
deg all give the same numbers); the collect point alone does not do it (0.0599 shod at d 0.04). With the close
route, shod / bare:

| d | giro.left | giro.right |
|---|---|---|
| 0 | 0.0571 / 0.0638 | 0.0502 / 0.0675 |
| 0.02 | 0.0669 / 0.0766 | 0.0598 / 0.0784 |
| 0.025 | 0.0652 / 0.0717 | 0.0502 / 0.0672 |
| 0.03 | 0.0708 / 0.0786 | 0.0541 / 0.0711 |
| 0.035 | 0.0728 / 0.0818 | 0.0589 / 0.0760 |
| 0.0375 | 0.0737 / 0.0831 | 0.0609 / 0.0779 |
| 0.04 | 0.0747 / 0.0856 | 0.0658 / 0.0846 |
| 0.0425 | 0.0756 / 0.0867 | 0.0667 / 0.0855 |
| 0.05 | 0.0790 / 0.0913 | 0.0698 / 0.0886 |

giro.right is not monotonic below 0.04 (its worst moves between 6.20 and 2.25). 0.0375 clears it shod by 0.9 mm,
0.04 is the first round value that clears with room and stays clear above it. Candidate: GIRO_OPEN 0.04 (inside
T16's 0.02 to 0.05), giro.left close routed (close_round()), giro.right opening only.

Prototype luna-r15-6 (patch DerivedData/luna-r15-giro.patch, against 581ecfb files; author_steps.py byte for byte
on HEAD first): GiroAxisTests now checks one opening per figure, the same at every landing within 0.005 m, along
the line out to her centre (0.04 for the tango giros, 0 for vals.turn), and the hold distance on the hold marks.
New GiroStraightStepTests.giroLeftCloseWalksRoundHerCircle. Bare kit: 329 tests, 0 failures, 0 skipped. Shod kit:
giro.left 0.0747, giro.right 0.0658, no giro row fails; shod failures are the others' rows (ORT, cortado, own feet
five.step F1, cortado F0, sacada F1 F5, media.luna F5, levels).
Falsified: the new GiroAxisTests on HEAD's giro JSON fails 6 issues (movements 0 to 2 of both giros, want 0.04);
the old GiroAxisTests on the new JSON fails 8.
Both giros now clear 0.072 bare (0.0856, 0.0846), so their exempt pins in ClearanceMarginTests can go; without the
pin, giro.left's margin then also guards the close route (0.0704 bare without it).
New shod row (not a giro): tango.media.luna follower 5, own feet 0.004 at 6.65, shod only, also on HEAD.

## 2026-12-08: DG-69 giro shod rows landed (main's rulings: GiroAxisTests mine, giro pins out)

Rebased onto heels-r15's ee4d788 (HEAD 32eab85); author_steps.py byte for byte first. Export luna-r15-10 (bare),
luna-r15-11 (shod):
- bare kit: 329 tests, 0 failures, 0 skipped. Shod kit: 13 failing issues, none in a giro (giro.left 0.075, giro.right
  0.066). App unit suite: exit 0.
- legs bare: giro.left 0.0856 at 6.40, giro.right 0.0846 at 2.25. Both out of ClearanceMarginTests.exempt.
- hands (BackHandTests, worst in front / arm of reach), before -> after: giro.left -0.0640 / 0.887 -> -0.0640 / 0.961;
  giro.right -0.0231 / 0.970 -> -0.0231 / 0.969. Her hand stays behind his chest; her arm reaches further in
  giro.left, under 1. handsRestOnThePartnersBack and the arm reach tests pass.
- falsified: dropping the close route fails giroLeftCloseWalksRoundHerCircle and everyFigureClearsTheMarginOrIsExempt
  (giro.left 0.0704, no pin left to hide it); GiroAxisTests as before (6 issues on the old JSON).

## 2026-12-08: media luna F5 shod (prototype, luna-r15-8 / luna-r15-9)

Shod, her forward right coming back (movement 5) passes 0.004 m into her standing left at 6.65. The same authored
route as movement 2, mirrored (collect points beside her standing left before and after the pivot,
[[-0.313, 0.2], [-0.257, 0.213]]), clears it: shod own feet rows left are cortado F0, sacada F1, F5 only. Legs
unchanged (0.0918 bare, 0.0726 shod). Bare kit 0 failures. mediaLunaForwardStepPassesTheCollectPoint takes both
movements; on HEAD's JSON movement 5 fails (no route). Patch DerivedData/luna-r15-f5.patch (against ee4d788 era
author_steps.py, needs a rebase onto the giro commit).

## 2026-12-08: media luna F5 shod landed

Rebuilt on 9782da9 (the first F5 patch was diffed across heels-r15's ee4d788 and would have reverted it; redone by
hand in export luna-r15-12, only tango.media.luna.json regenerates differently). Bare kit 329 tests, 0 failures,
0 skipped. Shod (luna-r15-13): own feet rows failing are cortado F0, sacada F1, sacada F5 only; media luna F5 clear.
App unit suite exit 0. Falsified: movement 5's case fails on the old JSON (no authored route).

## 2026-12-08: cortado F0 shod, free foot heading through the pivot (bounded solver probe, not landed)

Exports luna-r15-14 (bare) and luna-r15-15 (shod) on 50bc043, CouplePoseSolver only. Rule A: the free foot's
heading relative to the standing foot goes from its start mark's to its end mark's (smoothstep of the foot clock),
so it turns with the standing foot's pivot instead of lerping its own marks (T2, feet together through the pivot).
Applied to moveYaw and to besidePlan's freeAt; routes keep their own yaw.
- All styles. Shod own feet: cortado F0 and sacada F5 clear, only sacada F1 left (0.006). Bare kit 8 failing issues:
  vals.turn legs 0.008 at 3.75 (his right shin, her left shin; pin 0.0644), ORT legs 0.030 at 5.45, back.corte
  0.036 at 3.55, ballroom right-thighs check 0.030, the margin list, rockTurnFirstStepMovesAsideSmoothly (aside 0).
- Argentine styles only (ballroom keeps the lerp; the rule's source is Argentine tango technique): bare kit 2
  failing issues, both vals.turn legs 0.0084 at 3.75. Media luna legs unchanged (0.091).
- Why vals.turn breaks: his movement 2 (beats 3 to 6) has his free right start 0.1 m from his standing left at the
  same relative heading it ends at (0 deg), so rule A turns it the whole 45 deg with his early pivot (done by 0.3)
  while it is still on its start mark, swinging his shin into hers. The rule as written does not ask for "collected":
  it follows the pivot from the start. A gated form (follow only the part of the pivot that happens while the free
  ankle is within collectedWithin 0.125, an existing bound, returning to the marks' heading by the end) is the
  next thing to try; his start at 0.1 m is inside 0.125, so it may well break vals.turn the same way.
Held. No fitted threshold tried.

## 2026-12-08: round 15 summary (luna-r15, standing down)

Landed:
- 581ecfb DG-181: media luna straight steps. Her forward left goes through the collect point (authored route), and
  CouplePoseSolver.restedPivot lets a collected pivot rest. Own feet 50 -> 45 held; giro.left pin moved to its
  measured 0.0638.
- 9782da9 DG-69: the giros open the embrace 0.04 m while she circles (T16, FWF p.174), and giro.left's close walks
  round her circle. Legs barefoot 0.0856 / 0.0846, in heels 0.075 / 0.066. Both exempt pins removed, and
  GiroAxisTests allows one opening per figure.
- 50bc043 DG-69: media luna movement 5 takes the mirrored collect-point route. Clears the heels-only own feet
  row (0.004 m).

Held, recorded under DG-69:
- ocho.cortado F0 in heels. A free-foot heading that turns with the pivot clears it (and sacada F5), but breaks
  vals.turn legs (0.0084 m, his free right turned while still on its start mark). Not landed; the gated version
  was not tried.

Left in heels after my work, own feet: cortado F0, sacada F1, sacada F5. Scratch exports DerivedData/luna-r15-*
and the patches there are disposable. I hold no uncommitted edits.
