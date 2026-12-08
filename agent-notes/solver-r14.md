## solver-r14 2026-12-08

### Item 0: the floor level blind spot in OwnFeetClearanceTests (DG-138, T7)

`worstDrawn` measured a free foot only while it was lifted more than 0.002 m (`onFloor`) and the other foot down.
A foot sliding on the floor, and the low ends of every step, were never measured.

Probe (clean export of c9127d0, probe kept at DerivedData/solver-r14-floorprobe.swift): every movement of every
bundled step, both roles, every 0.01 beat, on the figure as drawn (as the test draws it), samples where BOTH lifts are
0.002 m or less, the movement's moving foot (its first pose's free foot) into the standing foot by the test's depth.
- 564 movements have floor samples; 18 go in deeper than 0, 17 of them mid movement (lift 0.000 to 0.002):
  ORT leader 0 0.014, leader 1 0.015; promenade leader 0 0.018, leader 1 0.023, follower 0 0.024, follower 1 0.014;
  giro.left follower 0 0.010; media.luna follower 0 0.007; parada follower 4 0.002, follower 5 0.029;
  sanguchito leader 3 0.023, leader 4 0.015, follower 0 0.029, follower 1 0.032; vals.turn follower 1 0.002,
  3 0.004, 5 0.003, 7 0.003. The next deepest is 0.004 m clear.
- All 18 are held in throughToday already, so on HEAD the blind spot hides no interpenetration outside the table.
- It would hide it once a held row's lifted samples come clear while its floor samples still go in (a T7 floor
  slide is exactly that case). Reported to main before any floor slide is counted.

Test fix (no threshold, no row fitted): where both feet are on the floor, the movement's moving foot is measured into
the other by the same depth rule (gap at or above 0).

Gate, clean export of c9127d0 with the fix (DerivedData/solver-r14-0): 315 tests, 0 failures, 0 skipped, 93 known
issues; "OWN-FEET-3D 564 movements, 73 held; closest clear 0.001 m outside at tango.baldosa leader 2 beat 5.37"
(462 movements measured before, now 564: the 102 more have only floor samples, all clear).
Falsified with a floor slide everywhere (the solver's lift multiplied by 0, export DerivedData/solver-r14-0f):
- HEAD's test: "OWN-FEET-3D 0 movements", it measures nothing; it failed only on its subset check (no row seen).
- the fixed test: 564 movements measured, all 73 held rows found 0.020 to 0.039 m in at sole 0.000 m, nothing else
  in (closest clear 0.001 m, side.step leader 4).

### Item 1: T6, in line marks count as on the moving foot's own side (DG-138)

`besideRoute` takes a new `natural` (the moving foot's side, -1 left, +1 right; the solver and `latePivot` pass it).
Where the old rule (both marks on one side by their own x) refuses, a mark in line with the standing foot beyond its
toe or heel (`besideRouteInLine`: under collectGap 0.08 m off its line, more than a foot, 0.25 m, ahead or behind,
the band `besideRouteKnots` already used) counts as on `natural`; if both marks then sit on `natural`, the existing
collect, turn and step out route is tried, with all its checks. The old rule runs first, so no route taken before
changes. `natural` nil (SolverBesideRouteTests' direct latePivot call) leaves the rule out.

Measured on HEAD d6039f5 with the rule (probe DerivedData/solver-r14-p, R14T6.swift): of the 73 held rows, 8 have a
mark in line; T6 sides 3 of them (ORT follower 1, side.step leader 2, side.step leader 3); the route checks still
refuse all 3 (as in round 13: footGap misses by under 1 mm and partner legs). Rows cleared on HEAD: 0. The giro, media
luna and vals.turn rows have no in line mark until giro-r14's T2 and T3 content lands; remeasure then.
Test: CouplePoseSolverTests.inLineMarksCollectOnTheMovingFootsOwnSide (left foot 0.32 m behind to 0.32 m ahead, in
line): route taken on her left, centreline gap 0.057 m, ankles 0.080 m. Falsified: rule disabled (`if false,`), the
test fails (`route(-1) → nil`); restored, passes. A first version through `solve` passed without the rule too (the
old way already passes that case at 0.0460 m), so it measured nothing and was replaced by the direct one.
Gate, export of d6039f5 with the change (DerivedData/solver-r14-1): 316 tests, 0 failures, 0 skipped, 93 known issues,
"OWN-FEET-3D 564 movements, 73 held". throughToday unchanged at 73.

### Item 2: T7, back crosses with no pivot go behind the standing heel on the floor (DG-138)

`crossRoute` (CouplePoseSolver): where `besideRoute`'s marks still lie on two sides after T6, the foot is legato
(Argentine styles; staccato ballroom is T9), one mark lies behind the standing heel (y under -0.05 m in the
standing foot's frame) and the standing foot turns under 1 degree, the free foot goes in to the collect point beside
the standing ankle on its start side (R1), then behind the standing heel at a depth where its toe keeps footGap from
that heel (ankle 0.296 m behind the standing ankle, then 0.03 and 0.06 m more for the curve's rounding), across, and
on to its mark, with lift 0 (`BesideRoute.onFloor`). Every `checked` rule (footGap, ankleGap, middle speed share)
still applies. Since item 0 the own feet test measures these floor slides too.

Rows cleared (HEAD 7014303 marks): tango.cruzada follower 3 (out of the back cross), tango.ocho.milonguero follower 2
and follower 7. throughToday 73 to 70.

Tried and narrowed (export only):
- Any legato cross, behind or ahead of the toe, no pivot test: 35 routed and clear of their own feet, but partner
  legs broke (basic8 0.046 m, cruzada 0.051, salida.cruzada 0.051, giro.right 0.036, all shin to shin), margins
  (basic8 0.0465, cruzada 0.0512, giro.left 0.0649, salida.cruzada 0.0506 under 0.072), a 12.2 degree pitch jump and
  pelvis rate jumps (tango 0.254, vals 0.054 m per beat). Rejected: the giros, media luna, vals.turn, parada and sacada
  crosses are pivots, which the T2 to T5 content fixes.
- Behind only, no pivot, any mark at y under 0: 7 routed and clear, but it took basic8 F6 and salida.cruzada F7 (out
  of a FRONT cross, end y -0.000), media.luna F6 and sacada F5 (mark at y -0.000), and a tango pelvis rate jump of
  0.138 m per beat (seed 4 follower beat 55.50). Behind the heel (y under -0.05) leaves only the 3 real back crosses,
  and the jump goes.

Not cleared, and why:
- Into the cruzada (cruzada F2, salida.cruzada F5, basic8 F4): the crossed mark is 0.07 to 0.03 m ahead and 0.08 to
  0.18 m across. On the floor, a foot going from the collect point to it crosses the standing foot's centreline
  between its heel and toe, where any 0.25 m long foot is inside the standing foot (no floor route clears it). Going
  round the toe instead (the ahead variant above) brings her left shin to 0.046 to 0.051 m from his left shin (hard
  0.06). A sourced way would be over the standing instep (Tango-L: the crossing foot's heel lifted), which needs a lift
  above the standing foot's top (about 0.035 m at the ball), against the 1.5 cm brush. Ruling needed; no TODO ID yet.
- Out of the front cross (basic8 F6, salida.cruzada F7): neither mark is behind the heel, so T7's back cross route
  does not apply; behind the heel would take the front (crossed) foot behind the standing leg.

Test: CouplePoseSolverTests.backCrossGoesBehindTheStandingHeelOnTheFloor (ocho.milonguero F2's marks): route taken,
onFloor, through `solve` centreline gap 0.063 m, ankles 0.072 m, lift 0.0 m.
Falsified (crossRoute switched off with `guard false,`): the unit test fails ("the back cross takes the heel route")
and the 3 rows go back in (cruzada F3 0.027 m, ocho.milonguero F2 0.035, F7 0.028); restored, both pass.
Gate, export of 7014303 with the change (DerivedData/solver-r14-2): 317 tests, 0 failures, 0 skipped, 90 known
issues, "OWN-FEET-3D 564 movements, 70 held". Partner legs, margins, pelvis rate and grounding gates all green.

### Item 4: the 4 shod own feet rows (DG-138, DG-69)

Shod probe (body-r13 recipe: DerivedData/body-r13-shod.patch on an export of 2a964cc, DerivedData/solver-r14-shod;
her sandal 7.5 cm, his heel 2.5 cm; own feet test on rig.legs, floor slides measured):
OwnFeetClearanceTests shod: 564 movements, 70 held, no other movement in, closest clear 0.001 m at
ballroom.tango.promenade follower 2 beat 2.55. The 4 rows body-r13 found 0.002 to 0.004 m in are now clear:
five.step follower 1 0.0050 m clear (beat 1.02, sole on the floor), ocho.cortado follower 0 0.0041 (beat 0.68, sole
0.008 up), ochos.forward follower 0 0.0040 (beat 0.70, 0.008 up), sacada follower 1 0.0066 (beat 2.58, 0.006 up).
Nothing to hold. The rest of the shod run is body's (DG-69, not solver): 318 tests, 332 issues, 91 known; failing
heelsBendTheKneesBySource and refitStandsTheAnklesInTheShoes (expected, they assume bare rigs), ballroomTangoHoldsItsLevel
(5 follower pins, five.step 0.075 against 0.062), partnersLegsNeverMeet (giro.left 0.059, giro.right 0.050,
ocho.cortado 0.058), the margin (basic8 0.0609, giro.left 0.0586, salida.cruzada 0.0609, sanguchito 0.0710), the
exempt gaps, figureKeepsRoomForTheFootPathChange, backStepsLandOnTheBallThenLowerTheHeel, and "shod she stands lower
than barefoot".

### T6 on giro-r14's content, and collect before pivot (export only, not landed)

Export DerivedData/solver-r14-g: HEAD f9f63cc (T6, T7, clamp-r14's T4 clamp) plus DerivedData/giro-r14.patch (all
four figures): 320 tests, 23 issues beyond the 73 known: 17 held rows clear (giro.left F0, F1, F3; giro.right F2, F3;
media.luna F0, F1, F2, F4, F5; vals.turn F0, F1, F2, F3, F5, F6, F7), legs giro.left 0.013 (DG-181), media.luna 0.006
(beat 2.30), vals.turn 0.052 (12.70), margin for the same three, collect speed (media.luna m0 0.254), hands giro.right.
T6 on this content: the giro marks sit exactly one collect gap (0.080 m) beside the standing foot's line, so none is in
T6's band (under 0.08): T6 sides 0 of the giro rows and clears none. The 17 are the old one side rule's. Still held
and not routed: giro.left F2, giro.right F1, F4, media.luna F6, vals.turn F4.

Collect before pivot (prototype DerivedData/solver-r14-collectpivot.diff): for an Argentine standing foot turning
more than 30 degrees in place, the free foot reaches the collect point by pivotStarts, rests there while the standing
foot pivots over [pivotStarts, pivotEnds] (windows 0.15 to 0.3, 0.2 to 0.35, 0.25 to 0.4, 0.2 to 0.3, the first whose
route passes every besideRoute check), then steps out. Same export: legs media.luna 0.008 m (beat 2.35), vals.turn
0.008 (12.75, was 0.052), giro.left 0.014; plus continuousAcrossStepBoundaries 156 issues, a vals pelvis rate jump
0.108 m per beat, 7 collected pivots leaving the ankle, giro.right's exempt pin 0.0612 against 0.0662, 20 own feet
issues. So resting collected beside her standing ankle puts her free shin where his right shin is: the clash is
where her collect point lies against his feet, not the sweep while extended. Not landed. What would clear it is
layout (her standing marks further from his feet in media.luna F2 and vals.turn F6) or a ruling.

Main's rulings (2026-12-08): the cruzada entry (cruzada F2, salida.cruzada F5, basic8 F4) is parked as DEFER(DG-182).
Collect before pivot rejected and recorded; media luna and vals.turn go under DG-181. moveAsideEasesInAndOut lower
bound 59 to 58 for content-r14's DG-179 content (approved by main; 59 on HEAD, so green either side).

### T8 and T10 ballroom marks, and item 3 (the in line pass beside route): measured, not landed

T8 marks (author_steps_ballroom.py, diff kept at DerivedData/solver-r14-t8-marks.diff; the generator reproduces HEAD's
ballroom JSON byte for byte before the change): ORT step 1 is a walk in CBMP on the line, so STEP1_FORWARD and
STEP1_BACK go to 0.232 (0.297 ankle to ankle with CLOSE_BACK 0.065; his was 0.21, hers 0.295). Promenade link step 1
from closed feet is "LF fwd in CBMP", a walk, so LINK1_FROM_CLOSED goes to (0, 0.232). T10's ballroom rows are the
same marks. Only open.reverse.turn and promenade JSON change.
- Both (export DerivedData/solver-r14-3): 319 tests, 6 failures, 70 held (no row clears on marks alone). Promenade:
  his drawn pelvis 0.082 m against its pin 0.042 (as round 12 found for a longer link 1), margin 0.0660; ORT: legs
  0.066 m at beat 1.20 (his left shin to her left shin), margin 0.0659 under 0.072; grounding pitch jumps 4.7 deg
  (seed 7 beat 32.53) and a ballroom pelvis rate jump 0.129 m per beat (seed 2), both gone with ORT alone, so the
  promenade's.
- ORT alone (DerivedData/solver-r14-4): only the ORT margin 0.0659. His step 1 alone (solver-r14-5m): the same 0.0659.
  Her step 1 alone (solver-r14-5f): margin and own feet green, but no row clears (ORT F1 still 0.034 m in).
- In line pass beside route ported onto T6 (DerivedData/solver-r14-inline-route.diff: an in line mark may also be
  reached from the other mark's side, past the toe or heel at a foot's length plus 0, 0.03 or 0.06 m), on HEAD plus
  both marks (DerivedData/solver-r14-6): 9 rows clear (ORT L0, F0, F1; promenade L0, L1, F0, F1; back.corte L2;
  side.step L3) but partner shins break: ORT 0.034 m (beat 1.35, his left shin to her left shin), back.corte 0.041
  (as round 13), against the hard 0.06 (T9); also side.step's level 0.071 against 0.037 and the content's own
  failures above.
So under the invariants nothing lands: T8's walk length breaks the promenade level pin and the ORT content margin
on marks alone, and the route that would clear the rows brings the shins under 0.06. Needs main's ruling (a level
pin or margin exemption for the lengthened walk, or a different reading of these steps).

### Design note for DG-184: what layout would let the lengthened walks clear his shins (main's request, 2026-12-08)

Held as DG-184 (no exemption: shins 0.034 and 0.041 break the hard 0.06). What the numbers say a layout must give,
measured above; the ways to get it are NOT measured, so each is a candidate to probe, not a fix:
- ORT, with the in line route: her left shin must sit 0.026 m further from his left shin at beat 1.35 (0.034 to
  0.06), and 0.038 m for the 0.072 content margin. On the marks alone (no route) it misses the margin by 0.006 m
  (0.0659). The clash is on step 2, his right and her left going to the side as the couple turns. Candidates:
  her step 2 offset (F2_OFFSET, now (-0.06, 0.04)) moved out from his left foot, or her step 1 placed across her
  standing line (STEP1_CROSS above 0) so her step 2 starts further from his track. Either must keep step 1 in CBMP
  ("on or across" the line, de Boer side_step.html).
- back.corte leader 2: 0.019 m more between his left shin and hers at beat 3.35 (0.041 to 0.06). His in line start
  (0, 0.300) is reached past his toe on the side toward her; the route from his far side would need T6's rule to pick
  that side, which it does not for this row (the start is in line, the end at x 0.093 decides).
- Promenade: the lengthened link 1 moves his drawn pelvis 0.082 m against the 0.042 pin, so the cost is in the level
  pin, not the shins (legs passed). Shortening link 2's back step by what link 1 gained would keep his pelvis
  travel nearer the old figure; unmeasured.
- The hold distance D stays at 0.32 m, the closest LegClearanceTests allows; widening it would buy shin room
  everywhere but goes against the sources (thighs touch, D near 0.26 to 0.28), so it is not proposed.
