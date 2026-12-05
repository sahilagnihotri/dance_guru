# path-r10: the free foot's path (DG-139, DG-157)

## path-r10 2026-12-05

Owned: `Motion/FootPath.swift`, `Tests/.../Motion/FootPathTests.swift`, one function in
`CouplePoseSolverTests` (`footPathBrushesThroughTheCollectPoint`, allowed by the brief). Needed outside that:
one function in `FeetMotionTests` (`freeFootPassesTheCollectPointAtSpeed`), see below.

Probes live outside the repo tree in `DerivedData/path-r10-dev` (new FootPath, probe suites
`ProbePathR10Tests`, `ProbeTimeR10Tests`) and `DerivedData/path-r10-base` (the FootPath of 3d6678d with the
same probes); outputs `DerivedData/path-r10-*.txt`.

### DG-157: where the foot's speed steps

Measure: largest second difference of the moving ankle sampled every h beat, scaled to (0.01 beat)^2 by
(h / 0.01)^2 (solver-r9's measure). Where the velocity is continuous it settles as h shrinks; where it steps
it grows tenfold for each tenfold finer h. Floor point only (y dropped) unless said.

Old FootPath (3d6678d), floor, scaled at h = 0.01 / 0.001 / 0.0001 beat:

| Movement | 0.01 | 0.001 | 0.0001 |
|---|---|---|---|
| ballroom.tango.rock.turn leader 2 | 2.27 | 13.24 | 151.37 |
| ballroom.tango.walks leader 0 | 5.43 | 29.91 | 213.88 |
| ballroom.tango.side.step leader 4 | 2.51 | 16.85 | 153.15 |
| milonga.traspie.side leader 0 | 12.47 | 70.57 | 907.96 |
| milonga.side leader 0 | 6.33 | 50.33 | 641.03 |
| tango.basic8 leader 7 | 1.40 | 17.64 | 200.07 |

Cause: FootPath moved along straight chords between 24 curve samples per segment, so the velocity turned a
little at every sample (a step in velocity), and at a hairpin it reversed at speed.

New FootPath, same rows, floor: rock.turn 2.23 / 2.31 / 2.33, walks 3.10 / 3.95 / 4.01, side.step 2.33 /
2.59 / 2.61, traspie.side 7.92 / 16.43 / 17.20, milonga.side 3.01 / 4.35 / 4.44, basic8 0.79 / 0.97 / 0.98.
All converge.

What is left is in `CouplePoseSolver.swift` (solver-r10's file), traced by switching parts off in the dev copy
(`probeMode`: 1 = foot on `path.position` instead of `around`, 2 = no move aside):

| Movement | new FootPath, floor, 0.0001 | without `around` | without the move aside |
|---|---|---|---|
| ballroom.tango.open.reverse.turn follower 1 | 1989.58 at 1.456 | 28.54 | 1989.58 |
| tango.media.luna follower 4 | 1643.42 | 0.81 | 1643.42 |
| tango.giro.left follower 7 | 753.14 | 0.45 | 753.14 |
| ballroom.tango.promenade leader 3 | 1147.45 | 1.47 | 1147.45 |
| vals.turn follower 4 | 1056.35 | 0.40 | 1056.35 |
| ballroom.tango.back.corte leader 2 | 1230.51 | 11.12 | 1230.51 |

1. `around` (the arc round the standing ankle) joins the path with a corner: switching it off removes the jump.
   The move aside does not step.
2. The lift, `footLift * sin(pi * footT)` with `footT` a clamped linear ramp, steps the vertical speed at
   `footStarts` and `footArrives`: 3D scaled 142.80 at beat 4.2 in rock.turn leader 2 and side.step leader 4
   at 0.0001 beat, 71.40 at 1.5 in walks leader 0, while the floor alone converges. `sin(pi *
   smoothstep(footT))` or similar would make it C1.

Both reported to main at 01:20; main forwards them to solver-r10. solver-r10 committed a93f790 (around joins its
arc without a speed step). The lift ramp is still open as far as I know. Not mine to edit.

### The change

FootPath now evaluates the centripetal Catmull Rom curve itself (Barry and Goldman pyramid with its analytic
derivative), and paces it by a smooth function of the clock: the paced distance has density
sqrt(|C'|^2 + f^2), where |C'| is the curve's own speed in its centripetal parameter and f = `restFloor` (0.25)
times its mean; the parameter is a cubic Hermite of the paced distance over a table of 24 entries per segment
with slopes 1 / density, so the velocity is continuous. Centripetal Catmull Rom has zero derivative exactly at
a knot where the path turns straight back (for collinear knots a, c, b with b back toward a the tangent
sqrt(L1) - sqrt(L2) - (L1 - L2) / (sqrt(L1) + sqrt(L2)) is 0), so there the foot's speed falls to zero smoothly.

### Tuning restFloor (random paths seeds 1 to 16, 3152 paths; bundled 259 movements turning 90 degrees or more)

Random paths, min speed near the collect point over mean speed, and worst acceleration / length (per
movement^2) at 2000 samples:

| restFloor | turn >= 179 speed | turn 150 to 170 | turn 120 to 150 | worst acc |
|---|---|---|---|---|
| 0.1 | 0.037 to 0.370 | 0.287 to 1.394 | 0.654 to 1.474 | 1506 |
| 0.25 | 0.003 to 0.087 | 0.140 to 1.107 | 0.466 to 1.377 | 305 |
| 0.5 | 0.000 to 0.037 | 0.089 to 0.771 | 0.329 to 1.178 | 93 |
| 1.0 | 0.001 to 0.019 | 0.065 to 0.532 | 0.248 to 0.938 | 37.5 |

Bundled hairpins (53 movements at 180 degrees), worst floor second difference at 0.001 beat scaled to
(0.01 beat)^2: 0.35 gives 9.72, 0.4 gives 8.00, 0.5 gives 5.88 (old FootPath 70.57).

But a higher floor slows the foot through every sharp bend, and that moves where the free foot is when the
standing foot turns. Full suite in the dev copy:
- 0.5 (and 0.5 with a fourth power blend): OwnFeetClearanceTests fails in ballroom.tango.side.step follower 0
  and 2, ballroom.tango.walks follower 0 (and leader 0 at 0.5), tango.sanguchito leader 8 (gaps 0.026 to
  0.044 m against 0.045); moveAsideEasesInAndOut (19 moved aside) and ballroomGroundingNeverJumps (5.9 and
  7.8 degrees) fail too.
- 0.35: side.step follower 2 and sanguchito leader 8 still fail (0.029 m).
- 0.25: everything passes.
So `restFloor` is 0.25: the most stop the move aside tolerates today. A gentler stop needs the move aside to
stop depending on the pace (needs new ID if wanted).

`perSegment` 16, 24, 48: worst random acceleration 93.01, 92.97, 93.03 at floor 0.5; 24 kept.

Cost: 20000 builds 0.77 s old, 1.25 s new; 1e6 positions 0.24 s old, 1.07 s new (debug build). Full kit suite
on clean exports: 63.5 s at 3d6678d, 76.6 s with the change (machine shared with three other workers).

### Measured with restFloor 0.25

- Random paths (`footPathBrushesThroughTheCollectPoint`, speed along the curve over 0.004 of the movement either
  side of the collect point, over mean speed): slowest brush (turn under 150) 0.481, fastest hairpin (179 or
  more) 0.289. Old FootPath: 0.760 and 1.4974.
- `FootPathTests.footVelocityNeverSteps` (seeds 1 to 4, 797 paths plus straight back shapes, acceleration over
  length per movement^2): 293.41 at 1000 samples, 310.62 at 10000. Old: 2834.30 and 29209.71.
- `FootPathTests.footRestsWhereItTurnsBack` (53 bundled movements turning 179 or more, ankle every 0.001
  beat): slowest at most 0.054 of the fastest, worst 16.20 mm per (0.01 beat)^2 at milonga.traspie.side leader
  1 (17.20 at 0.0001 beat on mv 0). Old: slowest 0.161 to 0.192, worst 70.57 (907.96 at 0.0001). At the 0.01
  beat frame the worst hairpin second difference goes 12.47 to 7.92.
- `FeetMotionTests.freeFootPassesTheCollectPointAtSpeed`: without a change 49 movements fail, all hairpins (worst
  milonga.traspie.side m0 leader 0.045). See below.

### FeetMotionTests.freeFootPassesTheCollectPointAtSpeed (Sahil approved this one function, 2026-12-05)

The permission classifier refused my edit to this file (outside my owned paths). Main approved one function
with two conditions (the set is chosen by measured geometry; the hairpins must be asserted to rest and the
others to pass at speed); Sahil approved the edit of this one function. Applied with the patch: `DerivedData/path-r10-patch/feet_test.py <file> REST_BOUND=0.35
REST_WORST=0.258 BRUSHED=391 RESTING=53 TURNING=16`.

The rewrite classifies each movement by the turn at its collect point (`FootPathTests.collect`, from the marks
and `collectGap`, no names):
- under 150 degrees, 391 movements: the old assertion, slowest speed in the middle 60 percent at least 0.25 of
  the peak.
- 179 degrees or more, 53 movements: rest. The 100 frame track is too coarse (a reversal inside one frame
  covers little ground whatever the speed; measured: nearest frame speeds 0.327 new against 0.551 old, and the
  frames either side 0.766 new against 0.848 old, no separation). So the four frames round the point nearest
  the collect point are sampled 100 times each, and the ground covered over the 0.01 of the movement centred
  on the closest approach is compared with the fastest frame. New FootPath: worst 0.258. Old FootPath: all 53
  at 0.5 or more, worst 0.812 (milonga.traspie.side m2 leader). Bound 0.35.
- 150 to 179, 16 movements: slow with the turn, not checked. This band is left unchecked under DG-139: neither
  the brush bound nor the rest bound is asserted there.

Falsified on clean exports of a93f790:
- old FootPath (3d6678d's): FAILS, 53 of 53 hairpins over the bound.
- FootPath mutated to rest at every knot: FAILS, 384 of 391 brushed movements slow (worst 0.000), so the brush
  branch still catches the brush through being removed.
- restored: passes.

### Falsification

New tests against the old FootPath (DerivedData/path-r10-base, the new tests copied in):
- footVelocityNeverSteps FAILS: 29209.71 against 350, and 2834.30 to 29209.71 against 1.2x.
- footRestsWhereItTurnsBack FAILS: 53 movements slowest 0.161 to 0.192 against 0.1; worst 70.57 against 20.
- footPathBrushesThroughTheCollectPoint FAILS: hairpins at 1.38 to 1.50 against 0.35.
FootPath mutated to rest at every knot (dev copy): footPathBrushesThroughTheCollectPoint FAILS the brush bound
on paths of every turn (1.7 to 149.7 degrees). Restored: the clean export passes.

### Suite

Clean export of 3d6678d plus this change: DanceGuruKit 267 tests, 267 passed, 0 failed, 0 skipped, 144 known
issues. 3d6678d alone: 265 tests, 144 known issues. Same known issues count; no OwnFeetClearanceTests entry
cleared or broken by the change at restFloor 0.25. Own feet (non exempt) closest 0.065 m in both.
The live tree did not build at the time (motion-r10's FootAngleTests in progress), so the gate is the export.
Again on a clean export of a93f790 (solver-r10's join of `around`) plus this change and the FeetMotionTests
rewrite (REST_BOUND 0.35): 268 tests, 268 passed, 0 failed, 0 skipped, 144 known issues (75.1 s).
Commit gate, clean export of aad7e32 plus FootPath, FootPathTests, the CouplePoseSolverTests function and the
FeetMotionTests function as committed: 269 tests, 269 passed, 0 failed, 0 skipped, 144 known issues (88.2 s).
Pushed as 569c516, on top of content-r10's 8433f6e, which landed after the gate above. Clean export of 569c516
itself: 269 tests, 269 passed, 0 failed, 0 skipped, 135 known issues (8433f6e cleared nine own feet entries).

### DG-157 residue: tango.media.luna follower 4 (main, 2026-12-05)

solver-r10 measured a spike at t 0.4697 (a speed step of about 0.09 m per beat, scaled 1068 at 0.0001 beat) after
a93f790. Traced on an export of 8c6d4c2 (`DerivedData/path-r10-trace`, `ProbeLunaTests`, window t 0.44 to 0.52,
drawn left ankle, floor, m per beat^2):

| h (beat) | old FootPath (8433f6e) | FootPath of 569c516 |
|---|---|---|
| 0.0001 | 1126.32 at t 0.469700 | 467.85 at t 0.489 |
| 0.00001 | 6146.34 at t 0.469710 | 476.57 at t 0.48911 |
| 0.000001 | 90026.56 at t 0.469706 | 477.37 at t 0.48912 |

With the old FootPath it grows about tenfold per tenfold finer step: a velocity step of 90026.56 x 1e-6 = 0.09 m
per beat, a vertex of the straight chords. 569c516 already removed it; what is left converges (477 m per beat^2
where the foot rounds the standing ankle, a finite acceleration, not a step). Over the whole movement with
`around` switched off the foot reads 8.15 at 0.0001 beat; the move aside plays no part (modes 2 and 3 equal 0 and 1).
Height is no part either: 3D equals floor here.

Test `FootPathTests.mediaLunaFootHasNoSpeedStep` (fine < 600 and fine < 1.2 x coarse, at 0.00001 and 0.0001
beat). Falsified: with the old FootPath swapped in it FAILS (6146.34; 1126.32 to 6146.34); restored it passes
(467.85, 476.57). Clean export of 8c6d4c2 plus the test: 270 tests, 270 passed, 0 failed, 0 skipped, 135 known
issues.

## DG-161 gentler hairpin stop (2026-12-05)

### Step 1: the full suite with restFloor 100

Clean export of c902acd (`DerivedData/path-r10-rf`) with `FootPath.restFloor = 100` (pace uniform in the curve
parameter): 270 tests, 152 failure records, 0 skipped. FootPathTests pass (main's run: hairpins slowest 0.003,
worst acceleration 1.59). What breaks:

- `CouplePoseSolverTests.footPathBrushesThroughTheCollectPoint`: 133 records, every movement with a turn of 137
  to 150 degrees at the collect point now nearly stops there (speed under 0.4 of the mean). Uniform pace in the
  curve parameter slows the foot at every sharp bend, not only at a turn straight back.
- `FeetMotionTests.freeFootPassesTheCollectPointAtSpeed`: 108 movements stop at the collect point, worst
  ballroom.tango.side.step m2 follower 0.116.
- `CouplePoseSolverTests.moveAsideEasesInAndOut`: fewer than the 19 movements DG-138 cleared are moved aside.
- `FeetMotionTests.ballroomTangoHoldsItsLevel`: ballroom.tango.walks follower pelvis moves 0.046 m, pinned 0.041.
- `OwnFeetClearanceTests.freeFootPassesBesideTheStandingFoot`, 15 rows: ballroom.tango.promenade follower 2
  (0.044 m), rock.turn follower 6 (0.013), side.step follower 0, 2, 8 (0.030, 0.027, 0.013), walks leader 0
  (0.042), walks follower 0, 4 (0.027, 0.044), tango.media.luna leader 0, 1, 2 (0.042, 0.043, 0.043),
  ocho.cortado follower 0 (0.042), ochos.back follower 3 (0.013), ochos.forward follower 0 (0.041),
  sanguchito leader 8 (0.007), vals.ochos.back follower 3 (0.013).

Most of the own feet rows lose their move aside plan: `besidePlan` rejects a plan whose moved foot is slower than
`besideSlowest` (0.4) of its fastest through the middle of its travel, and a foot paced this way is already that
slow on its own.

### Step 2: the move aside no longer gives way to a slower foot; restFloor 0.35

Cause, traced with probes in `besidePlan` (`DerivedData/path-r10-d161`, scratch only): a higher floor does not
move the plan so much as make the plan's own guards refuse it. `besideSlowest` (0.4) rejects any plan whose
moved foot goes slower than 0.4 of its fastest through the middle of its travel, and a foot that slows round a
sharp bend is already that slow without any move aside. With the travel ease refused, the clock ease was never
tried and the foot got no plan at all. Keying the plan to the arc share of the curve (tried, `FootPath.arcShare`
in the scratch copy) does not help on its own: at 0.35 the suite passes the same with or without it, and at 0.5
tango.sanguchito leader 8 fails either way, so it was left out.

The change (CouplePoseSolver.besidePlan):

- `besideSlowestShare` 0.4: the moved foot need be no faster through the middle than 0.4 of the free foot's own
  slowest without the move aside, where that is the lower bound.
- Where the travel ease is refused, the clock ease is tried before the foot goes without a plan.

Measured at restFloor 0.35, feet suites (FootPath, CouplePoseSolver, FeetMotion, OwnFeetClearance):

| variant | failures |
|---|---|
| neither change (head solver) | side.step follower 2 0.029 m, sanguchito leader 8 0.029 m (own feet) |
| without the share | the same two rows |
| without the clock fallback | sanguchito leader 8 0.029 m |
| both | none |

Ceiling, with both changes, full suite: 0.35 passes; 0.38 and 0.42 fail `freeFootPassesTheCollectPointAtSpeed`
on tango.sanguchito m8 leader (0.236 and 0.218 of its fastest, against 0.25) and `footPathBrushesThroughTheCollectPoint`
seeds 6 and 12 (turns of 138.7 and 145.2 degrees under 0.4); 0.5 the same (sanguchito 0.182). At 0.5 with the old
absolute guard and no fallback sanguchito leader 8 loses its gap (0.026 m) instead. That movement is the limit:
above 0.35 it can keep its own feet gap or its speed through the collect point, not both, and a share below 0.4
would only trade one for the other. Going further is a redesign of the hairpin pace (a floor that falls only
where the curve turns straight back, not at every sharp bend), not a tuning; recorded under DG-161.

Measures at 0.35 (against 0.25):

| measure | 0.25 | 0.35 |
|---|---|---|
| FootPathTests hairpins, slowest share | 0.054 | 0.019 |
| FootPathTests hairpins, worst mm per (0.01 beat)^2 | 16.20 (milonga.traspie.side leader m1) | 9.55 (leader m0) |
| footPathBrushesThroughTheCollectPoint slowest brush / fastest hairpin | 0.481 / 0.289 | 0.408 / 0.172 |
| FeetMotion resting worst | 0.258 | 0.158 |
| footVelocityNeverSteps fine / coarse | 293.41 / 310.62 | 169.33 / 165.56 |
| media luna fine / coarse | 467.85 / 476.57 | 471.22 / 463.38 |

Tightened: `footRestsWhereItTurnsBack` slowest < 0.03 (was 0.1) and worst < 11 (was 20);
`footPathBrushesThroughTheCollectPoint` hairpins < 0.2 (was 0.35). FeetMotionTests' 0.35 rest bound was left
as it is (Sahil's approval covered the one edit; 0.158 measured now).

Falsified on clean exports of e77d09f:

- Head sources with the tightened tests: FAIL, 46 records (37 hairpins at 0.236 to 0.281 against 0.2; slowest
  0.054 against 0.03 on milonga.baldosa and traspie.side; worst 16.20 against 11).
- restFloor 0.35 with the head solver: FAIL, own feet side.step follower 2 and sanguchito leader 8 (0.029 m).
- Both: full suite 270 tests, 0 failed, 0 skipped, 129 known issues, the same 129 as head alone, so no
  OwnFeetClearanceTests row moved.
