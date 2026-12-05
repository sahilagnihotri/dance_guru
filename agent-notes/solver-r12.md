## solver-r12 2026-12-05

### Item 1: DG-138 untraced rows (sanguchito leader 7, basic8 leader 3)

Probe (temporary, export only): `besideRoute` instrumented to log why it refuses, run over every row of
`OwnFeetClearanceTests.throughToday` on HEAD b3f3232, marks read in the standing foot's frames.

- tango.basic8 leader 3: his left walks from (0.080, -0.350) to (0.020, 0.350) in his right foot's frame, both on
  his RIGHT side, so his marks cross his feet (movement 2 puts his right at x -0.50, left of his left at -0.42; movement
  3 puts his left at -0.48, still right of his right). Content, reported to main for content-r12 (the same cross is
  in tango.basic8 leader 2, tango.baldosa leader 2, milonga.baldosa leader 2). The route collects on his right and
  was refused by its own feet gap: 0.0454 m at u 0.72 (local (0.045, 0.217)), as the free heel closes into line beside
  the standing toe; with the collect 1 or 2 cm wider still 0.0443 and 0.0458. Not a pass and not a solver bug as
  such, a route shape that cannot hold x until the heel has cleared the toe.
- tango.sanguchito leader 7: left from (-0.182, 0.290) to (-0.209, -0.034), turned -50 then -45 degrees against the
  standing right (toes in toward it). Refused by its own feet gap 0.0457 m at u 0.38 (local (-0.121, 0.154), turn
  -48): the free foot keeps its turn in while it comes to the collect point, so its toe sweeps past the standing toe.

Change (CouplePoseSolver.besideRoute): a short search of ways instead of one, first that passes every check wins:
collect at collectGap, +1 cm, +2 cm (`besideRouteWider`); for a mark nearly in line ahead of the toe or behind the
heel (|x| < collectGap, |y| > 0.25), a point beside the standing toe or heel (x of the collect, y +-0.25) before the
collect point or after it (`besideRouteKnots`); and each way again with the free foot squared up to the standing
foot at the collect point when it is turned more than 5 degrees on either mark (`BesideRoute.turnAt`, smootherstep
in and out). The first way tried is the old route, so every route taken before is taken unchanged.

Rows cleared (now pass `freeFootPassesBesideTheStandingFoot`, 0.01 beat): tango.basic8 leader 3 0.001 to 0.074,
tango.sanguchito leader 7 0.000 to 0.075, and two more the in line point takes: ballroom.tango.side.step follower 1
0.012 to 0.061, follower 3 0.016 to 0.053 (both start 0.31 to 0.33 m straight ahead of the standing foot).
throughToday 97 to 93.

Tests (SolverBesideRouteTests): freeFootClearsTheToeBeforeComingIntoLine (basic8 leader 3's marks: gap 0.0739,
ankles 0.0801) and turnedInFootSquaresUpWhileCollected (sanguchito leader 7's marks: gap 0.0667, ankles 0.0773).
Falsified in the export: in line points off (`if false, knots.count > 1`) and squaring off (`parallel in [false]`):
in line FAILS gap 0.0010, turned in FAILS gap 0.0, and OwnFeetClearance fails on the unrecorded rows (sanguchito
leader 7 0.000). Restored: both pass. A first version of the in line fixture had the wrong foot free (his right on
its natural side) and passed with the change off; corrected to his left on his right side, as in the figure.

Gate, clean export of b2154da plus my three files: 275 tests, 0 failed, 0 skipped, 105 known issues (109 before;
4 rows). Pelvis rate unchanged: tango 0.2398, milonga 0.0376, vals 0.0120, ballroomTango 0.1177. FEET-COLLECT
measured 396, slow 0; FEET-PASS through 0; staccato max 0.510 (the allowed rock turn).

### Item 2: DG-138 crosses (69 rows), investigated, not committed

Experiment in the export (code kept at DerivedData/solver-r12-crossexp.swift, switched off there): for marks on
opposite sides of the standing foot, `besideRoute` tried routes through a pair of points behind the standing heel
(y -0.08 to -d) or ahead of its toe (y 0.20 + d), x +-0.06 or +-0.09 on each mark's side, with the free foot turned
0, +-45 or +-90 degrees against the standing foot where it crosses, shortest first, under every existing route check.

| variant | rows cleared | what else broke |
|---|---|---|
| d up to 0.32 m, ahead and behind, all styles | 64 | LegClearance 11 figures (0.003 to 0.059 m), ClearanceMargin, freeFootComesInBeside 24 (closest 0.15 to 0.32 m), pelvis rate (vals 0.031, ballroom 0.219, tango 0.412), ballroom level pins, grounding pitch 11 deg, HumanRetarget hips, pause pitch 12 deg |
| d up to 0.14 m and closest under besideComesIn | 31 | LegClearance 8 figures, ClearanceMargin, pelvis rate vals 0.033 and ballroom 0.234, ballroom grounding 11.7 deg, level pins, pause pitch 12 deg |
| Argentine only, ahead and behind, d up to 0.14 | 22 | LegClearance tango.cruzada 0.018, giro.right 0.053, media.luna 0.055, ocho.milonguero 0.010, sacada 0.018; ClearanceMargin; vals pelvis rate 0.033; tango pause pitch 12 deg |
| Argentine only, behind the heel, d up to 0.14 | 2 (media.luna follower 1, path 0.79 m; sanguchito follower 7, path 0.34 m) | nothing, but both only with the free foot turned 90 degrees behind the heel |

So a floor detour cannot clear the crosses inside today's other rules: ahead of the toe it walks into the partner's
legs, behind the heel it needs the foot twisted 90 degrees (unsourced) and still clears only 2. Not committed.

Research, how close a crossing foot passes (web search, 2026-12-05):
- The cross (cruzada) is held with "the right foot locked behind" the left (https://fredosaurus.com/?p=83, as quoted
  in search results; the page itself did not load through the fetch agent).
- A Tango-L description of leading the cross has the follower's "left knee lined up in front of the right knee, with
  the left heel lifted" (https://mailman.mit.edu/pipermail/tango-l/2007-August/004789.html, as quoted in search
  results, not read directly).
- Collect in ochos: the free foot comes next to the pivoting leg, how close is style, some bring the ankles together
  (https://fredosaurus.com/tango/front-ocho/, already cited in the solver).
So a real cross is not two feet passing a foot's half width apart on the floor: the feet lock, the front foot's
heel is up, and seen from above the feet overlap at different heights. The floor plan centreline gap with a 0.05 m
"low" band is the wrong measure for a cross. What would fit the sources: the crossing foot travels on its ball with
its heel raised while it is over the standing foot, and the own feet check measures in 3D (heel and toe heights of
both feet) for a cross. That needs the solver (or PoseDetail, whose feet already pitch) to raise the crossing heel,
and OwnFeetClearanceTests to measure height. Not started: it is a design change across the solver, PoseDetail and
the test, and the sources above were read only through search summaries. Left open: DEFER(DG-138) for the 69 crosses,
proposed new item (main to file): "3D own feet measure for crosses, crossing foot on its ball over the standing
foot", needing a source read in full for the heel lift and the overlap.

### Item 3: DG-138 ochos (5 rows), pivot lasts until the free foot comes in

The five rows (tango.ochos.back follower 1, 2; vals.ochos.back follower 1, 2; tango.ochos.forward follower 2) had
both marks on one side but the route was refused as slow: 0.208 to 0.226 of its peak through the middle (guard 0.27)
at collect widths 0, +1, +2 cm. An experiment with every Argentine pivot ending at 0.5 instead of 0.3 made all five
take the route (gaps 0.080, 0.080, 0.064, 0.080, 0.080), so the second TODO option works.

Change: `CouplePoseSolver.latePivot`. For an Argentine standing foot turning more than 30 degrees in place, when the
free foot's route is refused with the pivot ending at `pivotEnds` (0.3) and taken with it ending at 0.5, the pivot
ends at the earliest value that the route takes (bisection, 8 steps). Every other movement keeps 0.3, by
construction. 0.5 is the most FeetMotionTests.pivotsWhileTheFootCarriesTheWeight allows (90 percent by t 0.42; a
smoothstep ending at 0.5 is 94 percent there). On tango.ochos.back follower 1's marks it ends at 0.353. The research
ruling holds: the pivot is still done while the foot carries the weight, the 0.3 was the audit's window and not a
source, and fredosaurus asks that the feet stay together while she pivots.

Test SolverBesideRouteTests.ochoPivotLastsUntilTheFreeFootArrives (ochos.back follower 1's marks): gap 0.0800,
ankles 0.0800, pivot ends 0.353, 1.0 of the turn done at t 0.42. Falsified in the export (`guard false, let ends`
in latePivot): FAILS, gap 0.0000; OwnFeetClearance fails on the unrecorded ochos rows. Restored: passes.

Gate, clean export of 28b309d plus my three files: 278 tests, 0 failed, 0 skipped, 100 known issues (105 before;
5 rows). throughToday 93 to 88. Pelvis rate: tango 0.2398, milonga 0.0383 (was 0.0376; HEAD moved with path-r12's
FootPath change between my runs, not checked which), vals 0.0120, ballroomTango 0.1177.

### Own feet table after the four step giros (DG-60, 4e7b63c)

The giros went to five movements, so throughToday named rows that no longer exist (tango.giro.left follower 5 to
7, tango.giro.right follower 5 to 8) and `isSubset(of: seen)` failed on HEAD 6fd7674; tango.giro.left follower 4
now passes (unrecorded known issue). Removed those 8 rows: 88 to 80. Clean export of 6fd7674 with the table: 279
tests, 0 failed, 0 skipped, 92 known issues. Pelvis rate: tango 0.2398 (now seed 4 follower beat 53.47, the same
hook, the sequences moved with the content), milonga 0.0383, vals 0.0120, ballroomTango 0.1177.

### Item 5, DG-41: tango hook and ballroom margin

Sweep (generated advanced sequences, seeds 1 to 7, 0.01 beat; milonga 0.0383 and ballroomTango 0.1177 the same in
every row):

| aroundEase, aroundSpanLeast | tango worst | vals worst | suites |
|---|---|---|---|
| 0.25, 0.15 (before) | 0.2398 seed 4 follower 53.47 | 0.0120 | green |
| 0.35, 0.15 (taken) | 0.2092 seed 2 follower 21.48 | 0.0105 | green |
| 0.5, 0.15 | 0.2121 | 0.0096 | not run |
| 0.25, 0.25 | 0.2194 | 0.0096 | not run |
| 0.35, 0.25 | 0.2036 | 0.0096 | CouplePoseSolverTests move aside fixtures fail (narrowest 0.009 m) |
| 0.5, 0.3 | 0.3024 | 0.0096 | not run |

Both tango worsts are tango.media.luna follower movement 4 near t 0.47: the free left foot hooks back out of the
arc round the standing ankle (z reverses within 0.02 beat) and the pelvis dips 1.5 mm then rises. A longer ease
softens it; it does not remove it, the arc exit itself still turns sharply. tangoPinned 0.245 to 0.22. Falsified:
the old ease in the gate export reads 0.2398 and fails `tango.jump <= Self.tangoPinned`.

Ballroom 0.1177 against 0.12: ballroom.tango.five.step leader movement 3 t 0.32, the pelvis rises from the
lowered count into the next (rate 0.258 to 0.376) while only the free right foot moves. It is not the arc (no
change across the sweep); it is the rise and fall curve starting on a staccato foot. The bound is already measured
plus 2 mm per beat, so left as is; smoothing it is a PoseDetail height curve question, not the solver's.

Also removed three own feet rows the DG-62 uncross (3fc53b0) cleared: milonga.baldosa, tango.baldosa and
tango.basic8 leader 2 (80 to 77). Gate, clean export of 7ee6440 plus these files: 281 pass, 0 fail, 0 skip,
89 known issues.

### Hairpin bound after DG-161 (path-r12 request)

footPathBrushesThroughTheCollectPoint: hairpin bound 0.2 to 0.05 (measures 0.0349 with `FootPath.turnBackFloor`
1.0). Falsified in the export: turnBackFloor set to restFloor 0.35 gives 41 hairpins at 0.081 to 0.172, all fail.
Doc comment now names turnBackFloor. The restFloor comments in CouplePoseSolver.swift (near 590, 711, 782) wait
until body-r12 hands the solver back. path-r12's restFloor question (moved aside sets 21, 20, 18) is after DG-166.

### DG-166: own feet in 3D (test committed; the lift itself is PoseDetail's, not done)

OwnFeetClearanceTests.freeFootPassesBesideTheStandingFoot now measures the figure as drawn: solver pose refitted
to the rig and grounded with its pitches (as CoupleView). Each foot is a volume: heel 0.05 behind the ankle to
toe 0.20 ahead, half width 0.045 (mannequin box), sole to a top through heel 0.05, ankle joint, ball 0.035 and toe
0.02 m (toe from FigureGeometry; the rest unsourced). The free foot's centreline, sole to top, must stay outside
the standing foot. The old 0.05 m "low" band is gone: a lifted or rolled foot clear of the top passes.

Results (clean export of 069866a plus the file):
- All 77 rows the floor plan held are inside the standing foot in 3D, 0.010 to 0.042 m; none of the other 385
  movements is (closest clear 0.001 m, tango.baldosa leader 2 beat 5.37). Gate 283 pass, 0 fail, 0 skip, 89 known.
- Where they go through: mostly near the standing ankle and heel (standing foot along -0.05 to 0.05), not over the
  toes. Raising the whole free foot clear needs 0.031 to 0.116 m (median 0.063): over the ankle, not a cross.
- Crossing foot on its ball (free foot pitched heel up to at least 30, 40, 50 degrees, rolled about its ball, in
  the measure only): clears 12, 14, 16 rows. 30 degrees plus up to 2 cm more lift: 22.
- Falsified: the 30 degree roll put into the measure in the gate export leaves 12 rows unrecorded (open reverse
  turn leader 0 and 3, follower 3; promenade leader 0, follower 3; side step leader 2; walks follower 5; media
  luna follower 1; parada follower 4; vals.turn follower 3, 5, 7), no unheld movement fails; taken out, all 77
  are held again.

So a heel up crossing foot clears about one row in six. The rest pass through the standing ankle and need a route
or the marks changed. Who would make the lift: pitch is PoseDetail's (body-r12), and PoseDetail.at does not know
the feet cross; it needs the solver to say so (BodyPose has no such field). Not started: both files are
body-r12's now.

### DG-166: crossing foot on its ball, prototyped in the export, not landed

Prototype in PoseDetail.at (export only): when the moving foot's start and end marks lie on opposite sides of the
standing foot's line (a cross by its marks), the moving foot is pitched heel up toward -30 degrees in flight.
- Bump sin^2 over the flight, all styles: 0 rows cleared (the deepest moments sit early or late in the flight,
  where the bump is only about -10 degrees; ballroom.tango.side.step leader 2 is not a cross by its marks at all,
  its path crosses), and FeetMotionTests broke: ballroom level pins (five step leader 0.053, walks follower 0.049),
  grounding pitch jump 15 degrees, grounded knee 0.0153 m, released toes 12.5 degrees.
- Plateau (in over the first 0.15 of the flight, out over the last 0.15), Argentine only: 1 row cleared (tango.parada
  follower 4); PoseDetailPauseTests clearance pitch snaps (milonga 7.7, tango 8.5, vals 3.9 degrees against 3),
  PoseDetailFootTests sideStepsLandFlat (giro.right and media.luna side steps at -1.46) and pitchNeverJumps (vals 4.0).
So a cross found from the marks does not find the moments the feet go through, and the pitch it adds breaks the
pitch smoothness rules. To work it would need the solver's own path (when the free foot is actually over the
standing foot) handed to PoseDetail, and even the ideal roll (the measure only override) clears 12 of 77. Not
worth landing as is; DG-166 stays a measure. The rows need routes or marks.

### DG-166 round 2: the solver's crossing flag plus PoseDetail's roll (export only, not landed)

Built as main asked: `BodyPose.crossing` (0 to 1), set in `solved` from the free foot's own solved path where its
centreline comes within `footGap` of the standing foot's (first to last such sample, kept per movement like the
plan), eased over `crossEase` of the foot's travel and back to 0 at lift off and landing; PoseDetail.at reads it
and pitches the moving foot toward `crossPitch`. The flag finds the right moments (vals.turn follower 3 reads 1.00
from 0.2 to 0.45 of the movement, open reverse turn leader 0 and side step leader 2 likewise at the deepest beat).
Results, full kit suite in the export:

| variant | own feet rows cleared | what else broke |
|---|---|---|
| -30, ease 0.2, no taper, all styles | 1 (parada follower 4) | ballroom grounding pitch 45 deg, toe rise 15, pause snaps 30, pitchNeverJumps 30 and 45, roomFades 15, ballroom heel lead lands at -30 |
| -30, ease 0.2, flat at lift off and landing, all styles | 1 | ballroom grounding pitch 20 deg and pelvis 0.018 to 0.022, toe rise 15, pause snaps 3.6 to 3.8, pitchNeverJumps 7.7 (ballroom) and 3.7 (vals), roomFades 5.4, ORT leader level 0.019 against 0.014 |
| -40, ease 0.3, Argentine only | 0 | pause snaps tango 5.3 |

Why it clears so few where the measure only roll cleared 12: grounding turns a foot in the air about its ankle and
lifts it only until the ball is off the floor, so the ball drops to the floor and the arch sits about 1 cm lower
than the measure's roll about the ball kept at its own lift. Rows come within 0.002 to 0.014 m of clear and stay
held. Getting the measure's 12 would need the solver to raise the free ankle as well (the ball held at its lift),
which moves leg reach and the pelvis. Not landed: one row at best, and the pitch smoothness tests break.

### The 77 rows by figure and where they go through (3D probe, standing foot "along" range, extra lift needed)

Almost every row's contact runs along most of the standing foot (heel to toe), so the free foot is sliding past
lengthwise through it, not stepping over its toes or round its heel. By figure:
- ballroom.tango (32 rows: back corte, five step, ORT, promenade, side step, walks): feet nearly parallel in line
  (CBMP and promenade closes); a dancer passes beside, so these want the marks a foot's width apart or a route
  aside, ruled cases aside (promenade follower 3, walks follower 5, five step follower 7).
- tango.giro.left/right, media.luna, vals.turn (22 rows): molinete side and back steps round a pivoting standing
  foot; the free foot sweeps along the standing foot while it turns. A dancer keeps the free foot collected at the
  standing ankle until the pivot is done (the latePivot idea extended to side steps) or steps round the heel.
- tango.parada, sacada, salida.cruzada, basic8 follower 4 and 6, cruzada (13 rows): crosses and sacada contacts;
  the cross rows want the crossing foot in front of the standing toes (a toe route) and the sacada rows are ruled
  contact (TODO DG-138: unless a source says the feet touch).
- tango.sanguchito (8 rows), ocho.milonguero (2): close passes in a tight figure; marks or a heel route.
Not yet tried: the front of toes route with the free foot lifted over the standing toes at their height plus
clearance (toe top 0.02 m, so a sole near 0.04 m) measured in 3D; my earlier floor routes (item 2) went round the
toes in plan, not over them.

### Round 12 queue item 1: the giro rows, pivot first (export only, not landed yet)

Probe (every held row, standing foot frame): all 77 have their marks on two sides of the standing foot, start read
in the start frame and end in the end frame, so `besideRoute` refuses them all (`start.x * end.x > 0`) whatever the
pivot's timing (late pivot 0.01 to 1.0: none taken). For 24 rows the start mark is on the end's side once read in the
frame after the pivot: the giros, media luna follower 1 and 2, and some ballroom turns. A dancer pivots first and
then steps (molinete).

Prototype (diff kept at DerivedData/solver-r12-pivotfirst.diff): `BesideRoute.holdUntil` and `held`; for marks on
two sides, `besideRoute` finds the first progress at which the start mark lies on the end's side at least
`collectGap` out in the turning standing foot's frame (under 0.6), holds the free foot there on the floor plan until
then, and runs the usual collect route from it; `checked` judges the speed on the travel after the hold.
- Hold until the pivot is done: clears 7 (giro.left follower 1 to 3, giro.right follower 1 to 3, media luna
  follower 2); breaks LegClearance giro.left 0.003 m (leader right thigh to follower right thigh), giro.right's
  exempt pin (0.058 against its pin), FeetMotionTests collect speed (7 movements rest at the collect point).
- Hold only until the start mark is on the end's side: clears the 6 giro rows; still breaks LegClearance
  giro.left 0.014 m at beat 4.40 (leader right shin to follower right thigh) and the collect speed test (3
  movements, the held feet). The waiting foot stays out where the leader's leg is.
Next: draw the waiting foot in toward the standing ankle while it waits, so it leaves his leg's space, and ask
main for a FeetMotionTests exemption for a foot that waits for the pivot (that file is body-r12's).
- Drawing the waiting foot in to the end side collect point while it waits (straight on the floor plan): every
  suite green (285 tests in the export) but no row clears; the drawn in routes are all refused by their own checks
  (the straight draw passes the standing foot), so it is the same as no route.
So the giro rows clear only with the foot held out while the standing foot pivots, and that puts the follower's
waiting right leg 0.014 m from the leader's right shin in giro.left (beat 4.40). Not landed.

## Ruling (b) and the giros (2026-12-05)

main ruled (b) no: 0.014 m shin to thigh is legs passing through each other, and the 0.06 m rule stands outside the
ballroom right thigh allowance. So the 11 giro, media luna and vals.turn rows clear by pivot first stay held. What a
future layout would need for pivot first to land: her side and back marks moved out from his axis, or his feet moved
out from hers, by at least the 0.046 m his right shin came short in giro.left (0.014 m against the 0.06 m rule).
Not sent to content-r12: the giros were just reshaped to four steps for DG-60.

## Over the toes route for the crosses (2026-12-05, export only, rejected)

Tried: when the marks lie on two sides of the standing foot, route the free foot through a point 0.18 to 0.30 m ahead
of the standing ankle and carry its sole over the standing foot's top (heel 0.05, ankle, ball 0.035, toe 0.02, as the
3D measure draws it) plus 0.015 m, eased in and out over 0.15 of the progress; refused when the foot is over the
standing foot as it leaves or lands. Prototype kept at DerivedData/solver-r12-overtoes.swift.
- Uncapped: 44 rows clear (all 13 crosses' kind and the giros too), but 31 other failures: Argentine lift 0.087 m,
  ballroom 0.076 m, partner legs (cruzada 0.031, giro.left 0.013, sacada 0.041, salida.cruzada 0.059, ORT 0.021),
  11 boundary jumps, pelvis rate, grounded pitch jumps up to 13 degrees.
- Lift capped at 0.05 m: 37 rows clear. Of the 13 crosses: parada 0 and 2, sacada 5 and 6, salida.cruzada 5,
  basic8 follower 4, cruzada follower 2 (7). Still 28 other failures: feetLiftPerStyle (Argentine 0.049 m against
  1.5 cm), partner legs (giro.left 0.004, cruzada 0.040, sacada 0.042, ocho.milonguero 0.044, back.corte 0.043,
  ORT 0.035), freeFootComesInBeside (giro.right, media.luna, salida.cruzada, vals.turn), pelvis rate, grounded and
  shown pitch jumps (8 and 12 degrees), ballroom pinned level.
Why it cannot land: feetLiftPerStyle pins the Argentine moving ankle at 1.5 cm ("Brush through on every step",
https://web.mit.edu/al24406/www/dance/7june.html), and the standing foot's ball is 3.5 cm high, so any route over the
toes breaks a sourced rule. The Tango-L cross description (knee lined up in front of the knee) puts the foot in
front of the toes, on the floor, which is the floor detour already tried and refused for the partner's legs. The
crosses stay held under DG-138 unless the brush rule gets an exemption for the crossing beat.

## Pass aside route for the ballroom rows, and the heel route (2026-12-05, export only, rejected)

Tried from d1d4320 (with main's 34f4be9, 74 rows held): where the marks lie on two sides of the standing foot, try
each mark's side in turn; the foot comes in to the collect point on that side (0.08 m out, wider by up to 5 cm), and a
mark across the line is reached by a knot beside the standing toe (0.25 m ahead) or heel (0.25 m behind) first. A
mark across the line and not beyond the toe or heel is a true cross and refused. All of besideRoute's checks
(footGap, ankleGap, speed through the middle, staccato moving share) still apply. Prototype kept at
DerivedData/solver-r12-passaside.swift.
- 14 rows clear, only 2 of them ballroom: back.corte leader 2 and side.step leader 3. The rest are the giros (held
  by ruling (b)), basic8 follower 4 and 6, cruzada follower 2, salida.cruzada follower 5 and 7.
- It breaks partner legs: ballroom.tango.side.step 0.017 m (leader right shin to follower right shin),
  back.corte 0.041, basic8 0.051, cruzada 0.037, salida.cruzada 0.043, plus the side step pinned level (0.057
  against 0.037) and a 15.7 degree shown pitch jump. Not landed.
- Why the ballroom rows refuse it (refusal reasons logged in a run): most ballroom rows are not lengthwise passes.
  In the open reverse turn, promenade and rock turn the standing foot turns under the free foot, so a mark that sits
  beside the standing ankle on one side at the start (x -0.12, y 0) lands beside it on the other side at the end
  (x 0.12 to 0.18, y -0.10 to 0.08): there is no toe or heel to pass, the foot would have to go round it. 58 of 133
  movements were refused that way; 15 came within 0.004 m of footGap (0.042 to 0.046) even 5 cm wider; 16 slowed
  under the middle speed share.
- The heel route for sanguchito and ocho milonguero is the same machinery (the knot beside the heel): none of their
  10 rows cleared. Their marks cross beside the standing foot, not behind its heel.
So none of the 32 ballroom rows and none of the 10 sanguchito and ocho milonguero rows clears by a route that keeps
the partner legs, the 1.5 cm Argentine brush and the pitch checks. They need marks (content-r12) or a ruling.

## DG-70 engine: the free leg field (2026-12-05)

`Movement.freeLeg: PerRole<FreeLeg>?`, `FreeLeg { ankleHeight: Double?, kneeBend: Double? }` (Step.swift). Both are
what the free leg reaches at the middle of the foot's travel, eased in and out with the lift (sin squared of the
foot's progress). The solver (CouplePoseSolver.solved) takes ankleHeight as the lift's peak in place of the style's,
and for kneeBend moves the free ankle to the hip distance the law of cosines gives (`ankleFor`): kept at its height
and brought in along its floor direction from the hip, raised only when the bend cannot reach down that far
(90 degrees puts it 0.33 m up under a 0.93 m hip). No step uses it yet; the gancho is not authored.
Tests: SolverFreeLegTests (format, ankle height, knee bend 45 and 90 within 0.5 degree, sequence threading per role,
ankleFor's straight under case). Falsified in the export: ignoring ankleHeight fails 2 tests, skipping the knee bend
and the sequence threading fail 3, the straight under branch fails ankleForABend. Gate: 295 pass, 0 fail, 0 skip,
86 known on f19a56b plus these files.

## DG-164, restFloor and the move aside set (2026-12-05)

Measured on 570a9e9 by recording, per bundled movement and role, whether the free foot is moved aside (besidePlan)
or routed (BesideRoute), with `FootPath.restFloor` at 0.35, 0.25 and 0.15:
- moved aside 26, 24, 26; routed 33, 35, 33; together 59 at all three, never both in one movement.
- The only changes are four movements swapping mechanism: tango.media.luna leader 0, 1 and 2 (moved at 0.35 and
  0.15, routed at 0.25) and ballroom.tango.rock.turn leader 2 (routed at 0.35, moved at 0.25 and 0.15);
  tango.ochos.forward follower 0 is routed at 0.15. The plan is built in every case (its speed guard passes, e.g.
  media luna leader 0 moved 0.58 to 0.60 of peak against own 0.60 to 0.63), and the route is tried when the way
  with the plan still dips under footGap, which these sit on the edge of. No movement loses its pass beside.
- So the "unpredictable set" was the count in moveAsideEasesInAndOut counting only the move aside. It now counts
  movements passed beside by either (`posed` reports `routed`), pinned at 59; falsified by counting the moved
  only (26, fails).
- Lowering restFloor to 0.15 on a clean export of 570a9e9: 295 tests, 3 fail: freeFootPassesTheCollectPointAtSpeed
  (tango.salida.cruzada m5 follower 0.247 against 0.25), pelvisHeightRateHasNoKink milonga 0.042 and ballroom
  tango 0.121 over their pins. So restFloor stays 0.35; lowering it is a pelvis rate and collect speed question,
  not a move aside one.

## DG-171, Index out of range (2026-12-05)

Reproduced on adbde33 with content-r12's probe sanguchito (DerivedData/content-r12-probe-crash). The index was in
the test, CouplePoseSolverTests.moveAsideEasesInAndOut, not the solver. The probe's follower 1 move aside eases back
to nothing exactly on its mark (plan end 1.0), so a billionth of a beat before the mark it is 8.3e-26 m. The test took
any nonzero as a move: it reported "moved aside on a mark", then its "comes back" frame found the move under way on
its first slice and read `slices[-1]`. Fixed: the per movement check is `asideProfile`. A move under `asideNothing`
(1e-9 m) counts as nothing, and a frame whose first slice is already moving has no onset to measure. The solver
needs no change; its plan really is zero on the mark. Regression test moveAsideEndingOnItsMarkIsNotACrash feeds the
probe's first two movements. Restoring the exact zero and the unguarded index crashes it with signal 5; restored, it
passes. Gate on adbde33: 301 pass, 0 fail, 0 skip, 93 known.

## Outside swivel pelvis rate (DG-163, 2026-12-05)

Measured in an export of adbde33 plus content-r12's ballroom.tango.outside.swivel.json, nothing else changed.
- Seed 5 places it at beat 38 after a rock turn. The jump is at local beat 15.40, the middle of movement 11
  ("point your left foot to the side in promenade"), not at a step boundary, so the chaining does not cause it.
- Leader: movement 10 ends with his feet 0.535 m apart, the widest leader stance of any ballroom figure (next:
  walks 0.490, promenade 0.489; the follower's 0.599 there is also the widest). His pelvis is down to 0.772. In
  movement 11 his left foot is drawn from 0.5 m behind through via (-0.877, 0.622) then (-0.877, 1.122), in a one beat
  quick, and his pelvis rises 0.18 m in 0.3 beat, at up to 1.5 m per beat.
- Worst second difference, seed 5 leader: 0.333 as charted; 0.138 with movement 11's leader via removed (a straight
  draw); 0.259 with the via kept and the promenade stride cut to 0.45 m. So the via, drawing the trailing foot
  sideways first, is most of it, and the long stride the rest.
Not a solver fix: the pelvis following the leg's reach is the DG-41 machinery. The numbers went to main for
content-r12.

## DG-41 tango hook, the swing leg relieved of the pelvis (2026-12-05, export only, rejected)

At seed 2 follower beat 21.48 (tango.media.luna) the tango jump is the free left leg: its hip to ankle floor distance
goes 0.301, 0.227 (beat 21.42), 0.274 (21.47), 0.221 as it leaves the arc round the standing ankle. That leg is at
full reach, so its hip is the lower one (0.926 against 0.943) and follows the wobble.
Tried: the moving leg limits its hip only as the weight comes onto it, h + (pelvisHeight - h) (1 - shift) sin^4, for
the Argentine styles (ballroom wants its level, DG-117). Pelvis rate: tango 0.209 to 0.062, but milonga 0.049
(bound 0.042) and, unrestricted, ballroom 0.151. Full suite: the hip now sits above the swing leg's reach, so the
two bone IK pulls the ankle up toward it: Argentine lift 0.043 m against 1.5 cm (feetLiftPerStyle), the lift's
acceleration grows 7 to 10 times at fine sampling (liftLeavesAndMeetsTheFloorWithoutASpeedStep), 3 feet pass
through. Not landed. A higher hip cannot work: that leg is already at full reach, so any hip above the reach pulls
the ankle off its path, and no knee bend lengthens a leg. What is left is the foot's own path: the wobble in the hip
to ankle distance as it leaves the arc (`around`), which is FootPath and arc shape work.

## DG-41 closed: the arc exit eased in the floor plan (2026-12-05)

Cause, from a probe of seed 2 follower (tango.media.luna movement 4): the foot hooked out and back at both ends of
the arc round the standing ankle, e.g. x -0.611, -0.631, -0.611 over beats 21.46 to 21.50. The DG-157 blend eased
the foot's angle round the ankle onto the arc's rate, so the angular rate gap was multiplied by the foot's distance
from the ankle, which grows fast as it leaves the ring. Now the blend is in the floor plan: path + velocity gap *
(u - crossing) * smoothstep, the distance rounded onto the ring the same way inside and out, so place and velocity
meet the arc's at the crossing, bounded whatever the distance. `aroundEase` 0.35 to 0.5.
Pelvis rate, worst over seeds 1 to 7: tango 0.2092 to 0.0974 (0.1247 at ease 0.35, 0.0843 at 0.6, but 0.6 makes
four kept plan pairs in CouplePoseSolverTests give the same move aside); milonga 0.0383, vals 0.0096, ballroom
0.1177 unchanged. Tango now shares the 0.12 bound as a hard expectation; the DG-41 known issue is gone.
SolverAroundExitTests.hipToFootDistanceIsSmoothOffTheArc: 816 random detours, the hips' squared floor distance to
the foot near the ring, worst second difference 6.98 (old blend 12.12 at 0.35, 11.46 at 0.5), bound 9. Falsified
with the HEAD exit restored: it reads 12.12 and fails, and the pelvis test fails at 0.2092. AROUND-ACC fine to
coarse 1.104 (was 1.18), lift, own feet (73 held, none new), pitch and FeetMotion suites unchanged.
Gate on 25cab30 plus these files: 304 pass, 0 fail, 0 skip, 92 known. The test is a Solver*Tests file rather than
FootPathTests because `around` lives in CouplePoseSolver, not FootPath.
