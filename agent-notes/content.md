# content worker notes

## 2026-12-04: room for the DG-108 rank 1 foot collect change (R2-4 item 1)

Goal: ORT, ballroom.tango.side.step and tango.sanguchito each keep at least 0.072 m leg clearance (0.06 m rule
plus 0.012 m) with the current straight foot path, so the rank 1 path change (round 1's best variant cost about
0.007 m) leaves them clear. New test: T/Steps/ClearanceMarginTests.swift, sampling every 0.05 beat after refit
like LegClearanceTests.

The solver moved under me: dd8f155 (staccato ballroom foot), 0628dec (lift per style) and d36f0e9 (body carry)
landed while I worked. Both tables below were measured on a clean copy of HEAD d36f0e9 (git archive), first with
the HEAD JSON, then with my regenerated JSON. Measured with LegClearanceTests' LEG-CLEARANCE lines.

### What changed

* side.step: on steps 1 and 3 his left crosses 0.04 m past his right foot's line instead of 0.08 m
  (SIDE_STEP_EASE), still CBMP ("on or across", de Boer). Her right is placed where the pairing would have put it,
  so her step stays CBMP on her left foot's line. The rock turn that follows widens his step 1 track by the same
  0.04 m (track parameter). Stride and track sizes are unsourced.
* rock.turn (standalone and inside side.step): step 1 track 0.12 to 0.16 m (ROCK1_TRACK). Dance Central lady
  step 1: "Need to keep wide enough tracks so Man has enough room to step"; de Boer and Dance Central: step 1 is
  straight. The exact width is unsourced.
* ORT step 5: one follower via point (ORT5_VIA_FROM_LEFT) so her right does not cut across his left. Collect
  false instead (both feet, or his alone) crossed the legs: 0.002 and 0.009 m.
* sanguchito: collect false (straight to the mark) for his left closing (movement 4), her right closing
  (movement 6) and her right stepping over (movement 7). His right stepping back (movement 5) keeps its collect
  because its 0.35 m travel falls under CouplePoseSolverTests.collectsAtFortyPercent (collect false there failed
  it: "tango.sanguchito .leader travel 0.354"). Instead his right stands 0.128 m from her left foot (was 0.12,
  SANDWICH_OUT, still under the 0.13 m SacadaFamilyTests requires) and his left toe points 10 degrees off the line
  to her foot (was 30, HL_TURN). Both numbers are unsourced; sources only say "against" her foot. 0.135 m broke
  sanguchitoSandwichesHerFootThenHersSandwichHis.

For the feet worker (rank 1): the collect false movements above bypass the collect point entirely, so the rank 1
change does not touch them. The margin that matters for rank 1 is on the movements that still collect: sanguchito
movement 5 (0.075 m at beat 6.40, his right shin to her left shin, drawing in beside his left).

### Minimum leg clearance, every bundled figure, HEAD d36f0e9 solver (metres)

| figure | before (HEAD JSON) | after |
|---|---|---|
| ballroom.tango.back.corte | 0.087 | 0.087 |
| ballroom.tango.open.reverse.turn | 0.086 (5.65) | 0.095 (5.40) |
| ballroom.tango.pause | 0.216 | 0.216 |
| ballroom.tango.promenade | 0.110 | 0.110 |
| ballroom.tango.rock.turn | 0.063 (4.00) | 0.065 (1.50) |
| ballroom.tango.side.step | 0.062 (0.75) | 0.093 (6.25) |
| ballroom.tango.walks | 0.088 | 0.088 |
| milonga.lesson.walk, walk, walk.syncopa | 0.131 | 0.131 |
| milonga.pause | 0.220 | 0.220 |
| milonga.side | 0.167 | 0.167 |
| milonga.traspie, traspie.back, traspie.box | 0.157 | 0.157 |
| milonga.traspie.side | 0.175 | 0.175 |
| tango.baldosa | 0.067 | 0.067 |
| tango.basic8 | 0.067 | 0.067 |
| tango.crosswalk | 0.083 | 0.083 |
| tango.cruzada | 0.120 | 0.120 |
| tango.giro.left | 0.170 | 0.170 |
| tango.giro.right | 0.178 | 0.178 |
| tango.lesson.embrace.close / open / v | 0.220 / 0.409 / 0.188 | same |
| tango.lesson.walk, walk, walk.back, walk.syncopa | 0.120 | 0.120 |
| tango.media.luna | 0.155 | 0.155 |
| tango.ocho.cortado | 0.061 | 0.061 |
| tango.ocho.milonguero | 0.101 | 0.101 |
| tango.ochos.back | 0.147 | 0.147 |
| tango.ochos.forward | 0.061 | 0.061 |
| tango.parada | 0.111 | 0.111 |
| tango.pause, weightchange | 0.220 | 0.220 |
| tango.rebote | 0.167 | 0.167 |
| tango.rock | 0.157 | 0.157 |
| tango.sacada | 0.106 | 0.106 |
| tango.salida.cruzada | 0.071 | 0.071 |
| tango.sanguchito | 0.063 (8.30) | 0.075 (6.40) |
| tango.side | 0.167 | 0.167 |
| tango.traspie | 0.157 | 0.157 |
| vals.box, vals.lesson.walk | 0.131 | 0.131 |
| vals.pause | 0.220 | 0.220 |
| vals.side | 0.167 | 0.167 |
| vals.turn | 0.169 | 0.169 |
| vals.walk | 0.120 | 0.120 |

Earlier solver (d9721b0, before the sibling commits): ORT 0.062, side.step 0.062, sanguchito 0.063 before; after
my first round 0.075, 0.074, 0.076. The staccato ballroom foot alone took ORT to 0.086, so ORT no longer needs
its via point to pass; I kept it (0.095).

Not in scope but below 0.072 m and so at risk from rank 1: tango.ocho.cortado 0.061, tango.ochos.forward 0.061,
ballroom.tango.rock.turn 0.065, tango.baldosa 0.067, tango.basic8 0.067, tango.salida.cruzada 0.071.

### Falsification

ClearanceMarginTests with the HEAD JSON on the clean copy failed:
"ballroom.tango.side.step: legs 0.062 m apart at beat 0.75 ... m.distance → 0.06194636566336309, Self.margined →
0.072" and "tango.sanguchito: legs 0.063 m apart at beat 8.30 ... m.distance → 0.06331573843367938". ORT passed
at 0.086 because of the staccato solver change. With my JSON restored all three pass.

Suites: shared tree kit 222 passed, 0 failed, 0 skipped; clean copy (HEAD d36f0e9 plus my files) 216 passed,
0 failed, 0 skipped.

## 2026-12-04 DG-96 lady outside open reverse turn: legs clear, still not shipped

Measured on a clean copy of the kit at 4b4bbf6 (solver with staccato foot, body carry and the free foot round
the standing ankle), the outside figure written into that copy only, sampled every 0.05 beat after refit.

Leg clearance, the blocker the earlier notes named (agent-notes/ort-outside.md):

| values | closest | where |
|---|---|---|
| earlier OUT_* constants | 0.004 m | beat 5.65, his left thigh to her right thigh |
| new OUT_* constants | 0.077 m | beat 4.55, his right thigh to her right thigh (step 5 now 0.082) |

What moved it: her RF further outside on step 3 (OUT3_SIDE -0.14 to -0.26: -0.22 gave 0.070, -0.18 gave 0.046),
step 4 on the lady in line version's geometry (BACK4, L4_FRAME, L4_AHEAD) with her left 0.12 m to his right, her
RF on step 5 drawn in to the collect point and then round one via point 0.25 m to the right of her left, and no
sideways shift of the finish. None of these distances is sourced; the charts give directions only. About 50
variants were swept; the earlier best values sit in the git history of author_steps_ballroom.py.

With the tests extended to the figure (timing, net turn 270, intermediate level, CBMP on steps 1 and 3, a new
outside partner check), the clean copy ran 218 test cases with 8 failure records in 5 tests, all from this figure:

1. travelCuesMoveTheFootThatWay: her RF on step 3, cue "Right foot forward across your body", travels 0.095 m
   ahead and 0.250 m to the side. Step 2 is shared with the lady in line version and leaves her RF level with
   his left, so reaching outside him is mostly a side step. The chart says "RF fwd in CBMP". Fixing it means a
   different step 2 for this version.
2. Reach: her RF travels 0.622 m on step 5, a quick, against the 0.6 m bound of the ORT test.
3. HumanRigTests: joinedHandsMeetPalmToPalm ("joined hands cramped at the leader's shoulder") and
   backArmsWrapRoundThePartner ("a forearm passes through the partner").
4. continuousAcrossStepBoundaries: the follower jumps more than 0.05 m in 0.01 beat at beats 4.29, 4.34, 10.29
   and 10.34 of generated sequences once the figure is in the library. Not traced to a joint.

So main() still leaves it out (DEFER(DG-96), TODO.md DG-96). The new constants and the list above are in the
script beside OUT3_SIDE. No bundled JSON changed. The test additions are kept out of the tree, because they pin
a figure that is not bundled.

The lady in line steps 1 and 3 part of DG-96 was not done: agent-notes/ort-outside.md found those are about where
the foot lands, not the route, so via points do not help there.

## DG-111 rock turn step 5 in CBMP (2026-12-04): deferred

Sources: Dance Central rock turn gives man step 5 "RF back in CBMP" and lady "LF fwd in CBMP, step forward
through Man"; de Boer rock_turn gives only "RF back" and "LF fwd", and step 7 "RF closes to LF, slightly behind"
and "LF closes to RF, slightly in front".

Measured now (ballroom.tango.rock.turn): his RF on step 5 is 0.120 m short of his LF line, her LF 0.094 m short
of hers. Her step 5 travels 0.445 m, her step 6 0.564 m, her close 0.403 m on a slow.

Geometry grids (scratch, DerivedData/content-rockgrid*.py, not committed):
1. Step 5 on the line (his RF B behind his LF, her LF F ahead of her RF, B and F 0.10 to 0.25 m), partners
   0.27 to 0.38 m apart, steps 6 and 7 placed by held() about a free centre within 0.4 m, his step 6 side
   of at least 0.15 m and his close of at least 0.15 m: her step 6 never under 0.638 m, her step 5 never under 0.519 m.
2. Same, also freeing her step 4 pairing frame from -90 to +30 and keeping her step 4 a forward step
   (travel cue rule): 18 cases keep her step 5 and step 6 under 0.6 m with a real close. Best: frame -40,
   B = F = 0.10, her step 5 0.591 m, step 6 0.576 m, close 0.347 m. That gains 0.056 m on the close and costs
   0.15 m on step 5, all at the 0.6 m edge, so it is not worth the clearance and continuity risk.
Cause: steps 3 and 4 leave each partner's feet about 0.37 m apart along the line, and the quarter turn swings
that offset round, so either step 5/6 grows or the close does. Reshaping steps 3 and 4 is the real fix, and the
chart tests pin them. No JSON or test changed. Comment beside step 4 in rock_turn, tagged DEFER(DG-111).
