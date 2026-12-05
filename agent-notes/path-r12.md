# path-r12 notes

## path-r12 2026-12-05

### DG-161 item 1: a floor that rises only where the curve turns back

Design. `FootPath`'s pace density is the square root of the curve's own speed squared plus a floor squared. Round
10 used one floor (0.35 of the mean speed) everywhere. Now each knot carries a floor share from the turn there
(the angle between the chord in and the chord out): `restFloor` 0.35 below 150 degrees, rising by a smoothstep
to `turnBackFloor` 1.0 at 179 degrees and over. Along each segment the share eases from one knot's to the next
with a smoothstep, so the floor and the pace density stay continuous (and flat across each knot), and the
velocity with them. The ends of the path take `restFloor`. So bends under 150 degrees are paced exactly as
before, and only near turn backs does the foot slow more.

Sweep (export of b2154da with a config file read by a probe FootPath, suites FootPath, CouplePoseSolver,
FeetMotion, OwnFeetClearance; base = floor away from turn backs, pin = floor at a 179 degree knot, ramp 150 to
179, whole segment):

| base | pin | hairpin worst mm/(0.01 beat)^2 | hairpin slowest | resting worst (FeetMotion) | slowest brush (seeds) | fastest hairpin (seeds) | FOOT-ACCEL 1000 / 10000 | moved aside | result |
|---|---|---|---|---|---|---|---|---|---|
| 0.35 | 0.35 (head) | 9.55 (traspie.side leader m0) | 0.019 | 0.158 | 0.408 | 0.172 | 165.56 / 169.33 | 21 | pass |
| 0.35 | 1.0 | 2.01 (traspie.side leader m1) | 0.007 | 0.029 | 0.408 | 0.0349 | 104.44 / 106.09 | 21 | pass, own feet gaps unchanged (no row moved over 3 mm) |
| 0.35 | 2.0 | 1.23 | 0.003 | 0.012 | 0.408 | 0.0174 | 103.62 / 105.23 | 21 | pass |
| 0.15 | 1.0 | 1.87 | 0.004 | 0.027 | 0.593 | 0.0339 | 203.59 / 214.44 | 20 | pass, three gaps moved (ochos.forward follower 0 0.046 to 0.078) |
| 0.25 | 1.0 | 1.93 | 0.005 | 0.028 | 0.481 | 0.0346 | 144.39 / 148.37 | 18 | FAIL moveAsideEasesInAndOut (18 < 19) |

Chosen: base 0.35, pin 1.0. Lowering the base would speed the brushes (0.593 at 0.15) but changes which
movements the move aside planner moves, in no monotone way (20 at 0.15, 18 at 0.25), so that is a solver
question, left open (new TODO, see the end). With the hairpin carried by its own floor, the sanguchito leader 8
and seeds 6 and 12 limits no longer bear on the hairpin: they only bound the base.

Media luna (DG-157 residue) unchanged: 463.38 / 471.22 m per beat^2 at 0.0001 / 0.00001 beat.

The 150 to 179 band (FeetMotion, the 17 movements now there), near = ground covered over the 0.01 of the movement
round the closest approach per fastest frame, slowest = slowest frame share in the middle 60 percent:

| movement | turn | near head / new | slowest head / new |
|---|---|---|---|
| ballroom.tango.walks m3 leader | 151.3 | 0.655 / 0.651 | 0.661 / 0.658 |
| ballroom.tango.walks m0 follower | 155.6 | 0.390 / 0.339 | 0.377 / 0.306 |
| ballroom.tango.walks m0 leader | 155.6 | 0.448 / 0.390 | 0.432 / 0.352 |
| tango.cruzada m3, m4 leader | 163.7 | 0.239 / 0.131 | 0.207 / 0.128 |
| ballroom.tango.back.corte m3 follower | 170.7 | 0.322 / 0.104 | 0.241 / 0.102 |
| ballroom.tango.open.reverse.turn m5 follower | 171.2 | 0.278 / 0.087 | 0.139 / 0.073 |
| tango.parada m1 follower | 172.6 | 0.336 / 0.336 | 0.323 / 0.323 |
| ballroom.tango.side.step m6 leader | 173.3 | 0.414 / 0.118 | 0.161 / 0.114 |
| ballroom.tango.rock.turn m4 leader | 173.4 | 0.414 / 0.117 | 0.168 / 0.110 |
| ballroom.tango.promenade m2 leader, walks m4 leader | 175.6 | 0.301 / 0.071 | 0.327 / 0.095 |
| ballroom.tango.five.step m5 leader | 176.9 | 0.361 / 0.081 | 0.481 / 0.032 |
| ballroom.tango.side.step m4 follower | 177.4 | 0.216 / 0.047 | 0.192 / 0.040 |
| ballroom.tango.rock.turn m2 follower | 177.4 | 0.214 / 0.047 | 0.236 / 0.031 |
| ballroom.tango.side.step m6 follower | 178.1 | 0.374 / 0.081 | 0.058 / 0.141 |
| ballroom.tango.rock.turn m4 follower | 178.3 | 0.374 / 0.080 | 0.047 / 0.138 |

tango.parada m1 follower does not change: its path does not turn at the collect point as the test computes it
(probably no collect knot on the real path; not traced).

Tightened `footRestsWhereItTurnsBack`: slowest < 0.015 (was 0.03), worst < 3 (was 11).

Falsified on a clean export of 665be34 (`DerivedData/path-r12-head`, head FootPath, new FootPathTests): FAILS,
10 records: slowest 0.019 against 0.015 on milonga.side leader and follower m0 to m3 and tango.ocho.milonguero
follower m0, and worst 9.55 against 3 at milonga.traspie.side leader m0. With the new FootPath (`DerivedData/path-r12-gate`):
passes.

Gate, clean export of 665be34 plus FootPath and FootPathTests: 276 tests, 276 passed, 0 failed, 0 skipped,
105 known issues. 665be34 alone: 276 tests, 0 failed, 0 skipped, 105 known issues.

### DG-161 item 2: the 150 to 179 degree band is checked

`FeetMotionTests.freeFootPassesTheCollectPointAtSpeed` now measures the band with the same fine sampled measure as
the hairpins (shared in a local `nearCollect`), and also how far the foot's closest approach misses the collect
point. tango.parada follower m1 misses it by 0.064 m (its peak frame is 12, its approach frame 27; the turn the
test computes is not the turn its path takes), so a band movement that misses by 5 mm or more is counted
(`off the collect point 1`) and not judged. The other 16 are judged:

- 160 degrees or more (13 movements): near < 0.15. Measured with the new floor 0.047 to 0.131 (worst tango.cruzada
  leader m3 and m4, 163.7 degrees). Under the single 0.35 floor 0.214 to 0.414.
- under 160 (3 movements, ballroom.tango.walks m0 leader and follower at 155.6, m3 leader at 151.3): near >= 0.25
  (the brush bound). Measured 0.339 to 0.651.
- `turning >= 15`.

Also tightened the hairpin rest bound from 0.35 to 0.06 (measured 0.029, was 0.158 under the single floor).

Falsified (clean export of 665be34, `DerivedData/path-r12-head`, new FeetMotionTests):
- old FootPath (one 0.35 floor): FAILS. 13 band movements at 0.214 to 0.414 against 0.15, and 53 hairpins over
  0.06, worst milonga.traspie.side m2 leader 0.158.
- new FootPath with `turnBackFrom` 120 (the floor rising from 120 degrees): FAILS. ballroom.tango.walks m0 leader
  0.223 and follower 0.190 under 0.25 (and ballroom.tango.side.step m2 follower stops at 0.220, the brush branch).
- new FootPath as committed: passes (16 turning, 1 off, resting worst 0.029).

Gate, clean export of 0e43604 plus FeetMotionTests: 276 tests, 276 passed, 0 failed, 0 skipped, 105 known issues.

### Open (for main to file)

- new: the floor away from turn backs (`FootPath.restFloor` 0.35) could come down so the foot brushes faster
  through sharp bends (0.15 gives slowest brush 0.593 against 0.408), but it moves the move aside planner in no
  monotone way (21 moved at 0.35, 20 at 0.15, 18 at 0.25, failing `moveAsideEasesInAndOut`'s 19). A solver question.
- new: tango.parada follower m1 does not pass through its collect point (0.064 m off); not traced.
- suggestion for solver-r12 (CouplePoseSolverTests is theirs): `footPathBrushesThroughTheCollectPoint` hairpin
  bound 0.2 now measures 0.0349 and could tighten to 0.05; its doc comment and CouplePoseSolver.swift comments
  at lines 590, 711, 782 still describe `restFloor` as the hairpin floor.

### Trace: why tango.parada follower m1 misses its collect point by 0.064 m

Probed on a clean export of 4ebee99 (`DerivedData/path-r12-trace`, scratch test `ProbeParadaTests`, not committed).

Movement: weight on the left foot at (-0.229, 0.363), which pivots from 120 to 230 degrees (tango, `pivotEnds` 0.3).
The free right foot goes from (-0.06, 0.35) to (0.244, 0.304). No via points, collect not switched off.

- The solver's first way, `FootPath` through the collect point on the free foot's own side, does pass that
  point: closest 0.00002 m at u 0.384. That point is (-0.269, 0.432), which is local (+0.08, 0) in the
  standing foot's start frame. The test uses the same point. But that way comes within 0.047 m of the standing
  ankle, through the standing foot, because both marks lie on the other side of it. In the standing foot's
  frames the start is at local (-0.096, -0.140) and the end at (-0.259, 0.400): the free right foot starts and
  ends on the standing left foot's left.
- So DG-138's `BesideRoute` takes over (`CouplePoseSolver.besideRoute`: today's way is under `footGap`, and both
  marks are on one side). It collects on the marks' side, at local (-0.08, 0), in the standing foot's frame as
  that foot pivots. Measured: the drawn ankle passes within 0.0001 m of local (-0.08, 0) in the turning frame,
  at t 0.3325. The move aside is zero throughout.
- Seen through that route's own knots, the turn at its collect point is about 31 degrees, not 172.5: in
  (0.016, 0.140), out (-0.179, 0.400). By that measure it is a brush, and its slowest share of 0.323 would pass
  the 0.25 brush bound.

Cause: the test's measure, not the solver or the content. `FootPathTests.collect` (and with it
`freeFootPassesTheCollectPointAtSpeed`) puts the collect point on the free foot's own side, fixed in the
standing foot's start frame. For a movement that takes a `BesideRoute`, the foot collects on the other side,
in the pivoting frame. The solver behaves as DG-138 meant it to. No content change is indicated (no source
checked on the parada's crossed position).

Fix (owner path-r12 files, FeetMotionTests/FootPathTests; nothing in CouplePoseSolver or scripts/content):
when a movement takes a `BesideRoute`, take the collect point and turn from the route. That is local
(side * (collectGap + wider), 0) in the standing foot's turning frame, with side the sign of the start's local
x. Judge it by that turn. Until then it stays counted as `off the collect point` and is not judged. This is the
only band movement affected.

### DG-165: the collect point taken from the route

`FootPathTests.routeCollects` rebuilds what the solver's `BesideRoute` collects at. That is the standing foot's
frame at movement fraction t (the solver's `standAt`, through `footProgress`), the side the marks lie on (the
sign of the start's local x, nil when the marks are on both sides), and each candidate collect knot from
`CouplePoseSolver.besideRouteKnots`, with the turn there along the route.

In `freeFootPassesTheCollectPointAtSpeed`, `nearCollect` now takes a point that moves with t. Where a movement
turning 150 degrees or more on its own side misses that collect point by 5 mm or more, the route's knots are
tried. The first one the foot passes within 5 mm supplies the point and the turn, and the movement goes to the
branch that turn selects. New expectation: `offCollect == 0`.

Measured (clean export of 28b309d plus FootPathTests and FeetMotionTests): `FEET-COLLECT-ROUTED tango.parada m1
follower turn 172.550 on its own side, 30.504 along the route, near 0.599`. Then `FEET-COLLECT-BRUSH ... slowest
0.323`, judged as a brush against 0.25. Totals: measured 397, resting 53 (worst 0.029), turning 16 (off the
collect point 0, routed 1), pivoting 11, slow 0.

Falsified: in the export the route lookup was switched off (the old collect measure). The test FAILS with
`offCollect == 0` ("1 movements turning 150 degrees or more pass neither their collect point nor a route's"):
measured 396, turning 16 (off the collect point 1, routed 0), so parada m1 is not judged again. With the lookup
restored it passes.

Gate, the same export: 277 tests, 277 passed, 0 failed, 0 skipped, 105 known issues.
