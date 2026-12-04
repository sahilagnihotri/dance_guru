# solver-r7: the move aside, eased (DG-144 to DG-146, DG-138 crosses)

---- 2026-12-04 ----

## DG-144: the move aside eases in and out

### Measure

Floor plane acceleration of a foot: the second difference of its ankle's floor point sampled every 0.01 beat over
one movement of a bundled step on its own, in mm per (0.01 beat)^2, the larger of the two feet. Probe source:
DerivedData/probe-r7/ProbeR7Tests.swift (not committed). My figures differ from verify-r6's for the same
movements (verify-r6 gives rock.turn leader mv2 3.14 to 16.19; this probe gives 2.42 to 6.83 for the same
movement and the same 0.01 beat sampling, and the verify-r6 trace probe, rerun here, prints 6.00 at 4.31 and
6.83 at 4.51, the same as mine). I did not find where verify-r6's larger figures come from.

### Change (CouplePoseSolver.besidePlan)

`beside(at:)` was a tent capped at 0.6 m per unit of progress under the need at 48 samples, with the need at the
current progress as an unlimited floor. Its speed stepped where the tent started and where the floor took over.
It is now a fixed plan per movement (`Beside`): nothing, a quintic smootherstep ease out over at most
`besideEase` (0.25 of the travel, unsourced), held at the most any sample needs from the last sample before the
stretch that needs a move to the first after it, then an ease back. Position, speed and acceleration are all
continuous, and the move is zero at footT 0 and 1. The need is sampled 192 times (`besideSamples`, unsourced)
instead of 48, so no floor at the current progress is needed. Where a mark is closer to the stretch than
`besideEase`, the ease runs on into the stretch as long as it still covers every sample's need there. The guards
(marks clear, besideMost, ankle gap, besideSlowest, besideComesIn) are unchanged and run on the eased plan.

The ease runs on the foot's progress along its travel (its displacement from the start mark projected on the
start to end travel, 0 to 1), not on its clock (footT). With the clock, rock.turn leader 1 moved aside before
its foot set off and FeetMotionTests.ballroomTangoFootMovesSharplyThenHolds failed: moving fraction 0.510
against its 0.5 bound (HEAD 0.500; the second of 100 speed samples went from 0.11 to 0.25 of the peak, over the
0.2 threshold). Measured on the same movement:

| ease on | rock.turn leader 1 moving fraction | its whole foot acceleration | worst move aside acceleration |
|---|---|---|---|
| clock, quintic, ease 0.25 | 0.510 (fails) | 0.94 | 0.86 |
| clock, quintic, ease 0.20 | 0.510 (fails) | | 1.34 |
| clock, septic | 0.510 (fails) | | 1.11 |
| half clock, half travel | 0.510 (fails) | 1.22 | 1.39 |
| a quarter clock | 0.510 (fails) | 1.96 | 2.01 |
| a tenth clock | 0.500 (0.19 of peak, at the edge) | | 3.14 |
| travel, piecewise quadratic (C1 only) | 0.500 | | 3.56 |
| travel, quintic (chosen) | 0.500 | 3.90 | 3.96 |

The reason is geometric: that foot sets off on the standing foot's own track, 30 cm in front of it, and its heel
reaches the standing foot's toe after 5 cm of travel, so it must be 3 cm aside within its first 5 cm.

### Before and after

Whole foot acceleration per movement, every movement whose figure changed by more than 0.005 mm. e151115 is the
commit before the move aside; 06da62d is HEAD's profile. Same probe for all three.

| Movement | e151115 | 06da62d | now |
|---|---|---|---|
| rock.turn leader 1 | 0.30 | 2.85 | 3.90 |
| rock.turn leader 2 | 2.42 | 6.83 | 2.27 |
| side.step leader 4 | 3.09 | 6.25 | 2.51 |
| side.step follower 5 | 3.05 | 4.63 | 3.04 |
| rock.turn follower 3 | 3.02 | 4.28 | 3.00 |
| side.step follower 2 | 2.30 | 3.16 | 2.30 |
| rock.turn follower 6 | 1.14 | 2.42 | 1.22 |
| side.step follower 8 | 1.16 | 2.37 | 1.24 |
| sanguchito leader 8 | 0.27 | 0.93 | 0.69 |
| ochos.back follower 3 | 0.30 | 1.84 | 0.24 |
| media.luna leader 0, 1, 2 | 0.31, 0.31, 0.15 | 1.52, 1.61, 0.63 | 0.27, 0.26, 0.10 |
| ocho.cortado follower 0 | 0.26 | 1.31 | 0.32 |
| ochos.forward follower 0 | 0.21 | 1.15 | 0.30 |

Against 06da62d every movement is lower except rock.turn leader 1, 2.85 to 3.90 (see above). The largest over all
540 movements is unchanged, open.reverse.turn follower 1, 24.23 at beat 1.45, which has no move aside.

The move aside alone (`CouplePoseSolver.posed(...).aside`, second difference): worst 3.956 mm at rock.turn leader
1 beat 2.48, under 2.3 mm everywhere else; 06da62d profile 5.972 mm at rock.turn leader 2 beat 4.30. 20
movements are moved aside: the 19 cleared by DG-138 plus ballroom walks follower 4 by at most 0.1 mm.

Full kit suite on the dev export: 243 tests, 0 failed, 136 known issues (127 of them
OwnFeetClearanceTests.freeFootPassesBesideTheStandingFoot, unchanged), so the 19 stay cleared. FEET-STACCATO
ballroom max 0.500.

### Test

`CouplePoseSolverTests.moveAsideEasesInAndOut`: every movement of every bundled step, both roles, every 0.01
beat: the move aside is zero on both marks, and its second difference stays under 4.5 mm (unsourced, between
3.956 now and 5.972 on the old profile). It also asks that at least 19 movements are moved aside, so it cannot
pass on nothing.

Falsified: in an export with the 06da62d `beside(at:)` put back at the solver call site
(DerivedData/solver-r7-fals), the test FAILS, "the move aside adds 5.97 mm per (0.01 beat)^2 at
ballroom.tango.rock.turn leader 2 beat 4.30". With the eased plan it PASSES (3.956 mm), in the full suite run.

## DG-145: freeFootMovesAsideOnlyBetweenItsMarks goes through the solver

The test called `CouplePoseSolver.beside(at:)` on a hand made path, so it would pass with the solver no longer
using the move. It now calls `solver.solve(from:to:t:offset:collect:)` on a two pose fixture (her left standing at
the origin, her right swinging from 0.3 m behind to 0.3 m ahead on a straight track 3 cm to its right) and reads
the poses: both ankles on their marks at t 0 and 1, the free ankle more than 4 cm beyond its track somewhere
(the way round the standing ankle alone gives 3 cm), and the centreline gap at least 0.045 m wherever the feet
overlap along the line of travel. Measured: 4.6 cm beyond, gap 0.046 m. It also moved after
freeFootComesInBesideTheStandingFoot, whose doc comment it had split.

Falsified: with the move aside set to 0 at the solver call site (`asideMove = 0 * ...` in `solved`), the test
FAILS: widest 0.03 m, gap 0.03 m. Restored, it PASSES (CouplePoseSolverTests 20 of 20).

## DG-146: the move aside plan is kept per movement

`solved` worked out `besidePlan` (192 need samples plus the guards' samples) for every pose. It is now kept in
`CouplePoseSolver.besidePlans` (a `Mutex` dictionary, emptied at 4096 entries, unsourced size), keyed by
everything `standAt` and `freeAt` read: the side, collect gap and collect flag, the style's foot clock and pivot
end, both feet's start and end marks, the standing ankle's place, any via points, and the standing foot's turn
(through the side vector) only when `around` used it to choose the way round (`aroundUsingSide`). Keying on the
turn always would miss on every frame of a pivot.

Identity: the pose dump (every bundled step, both roles, every 0.07 beat, 12883 lines of pelvis, feet, knees and
foot yaws printed to 12 decimals) before the cache (DerivedData/probe-r7/dump-item1.txt) and after: largest
difference 0.

Timing, the same probe (every bundled step, both roles, every 0.01 beat, 89888 debug poses, run on its own):
e151115 5.51 s; before the cache 25.70 s (21.07 s on 06da62d); after 5.28 s. Full kit suite on the dev export
(with the 6 probe tests): 124 s before, 34 s after, 243 kit tests 0 failed 136 known issues both times.

No new test: the cache must not change a pose, and the identity check above is what shows it.
