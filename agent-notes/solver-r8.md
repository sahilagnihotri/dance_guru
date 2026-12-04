# solver-r8: move aside checks, rock turn step, crosses (DG-152, DG-153, DG-149, DG-138)

---- 2026-12-04 ----

## DG-152: moveAsideEasesInAndOut now catches a speed step

verify-r7's linear ramp (`smootherstep` returning `c`) kept the second difference low (2.90 mm, under the
eased 3.96), so the second difference bound alone cannot tell a steady ramp from an ease. The test now also
looks at the speed where the move sets off and where it comes back: it finds the first and last 0.01 beat
frames that are moved aside, samples the frame before (and after) every 0.0001 beat, and takes the speed over
the first three moved slices as a share of the move's fastest speed in that movement (0.01 beat sampling).
An eased move is at rest there; a ramp is already at full speed. Bound `asideOnsetSpeedMost` 0.1, unsourced.

Measured with CouplePoseSolverTests on exports of HEAD 3965dfc (DerivedData/solver-r8-*):

| Profile | ASIDE-ACCELERATION | ASIDE-ONSET worst share | Test |
|---|---|---|---|
| HEAD, eased | 3.956 mm, rock.turn leader 1 beat 2.48 | 0.0001, side.step follower 0 sets off | passes |
| linear ramp (verify-r7 mutA solver file) | 2.902 mm (passes that bound) | 1.0290, walks follower 4 comes back | FAILS on the onset check |
| 06da62d profile (verify-r7 mutA2 solver file) | 5.972 mm (fails) | 1.8728, side.step follower 0 comes back | FAILS on both checks |

Falsified: both mutants fail (ramp on the new check alone); HEAD passes, 20 of 20 in the suite.

## DG-153: a test for the kept move aside plan

`CouplePoseSolverTests.keptMoveAsidePlanBelongsToItsOwnMovement`: twelve pairs of two pose movements built
from the DG-145 swing (her left standing at the origin, her right from 0.3 m behind to 0.3 m ahead, 3 cm to
the side), each pair differing in one input the plan reads: via, collect flag, collect gap, start mark, start
turn, end mark, end turn, standing foot's place, standing foot's start turn, its end turn, pivot timing
(style tango, `pivotEnds`), foot clock (ballroom tango, `footStarts` and `footArrives`). For each pair, both
ways round, it empties `besidePlans`, solves the second movement at 39 moments for the fresh move aside, then
at each moment solves the first and straight after it the second, and asks that the move aside is the same.
It also asks that the two movements' fresh moves differ, so no pair checks nothing (all twelve do differ).
The side (which foot moves) is not varied on its own: it cannot change without every mark changing too.

Falsified, each in its own export of 2791c83 with only the cache key changed (DerivedData/solver-r8-mutC*):

| Key mutation | Result |
|---|---|
| via left out (verify-r7 mutC) | FAILS: via pair, 3.65 mm off, both orders |
| start turn (`moveFrom.angle`) left out | FAILS: start turn pair, 16.0 mm off, both orders |
| `pivotEnds` and its nil flag left out | FAILS: pivot timing pair, 18.3 mm off, both orders |
| none (HEAD) | passes, 0.32 s |

The test empties the shared cache, and other tests running in parallel can empty it too (at 4096 entries).
Either can only make a stale entry disappear, so it can only hide a bad key in one run, never fail a good one.
