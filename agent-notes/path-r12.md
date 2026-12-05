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
