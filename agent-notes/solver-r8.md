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
