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

## DG-149: rock.turn leader movement 1, not fixed

Probe source (not committed): DerivedData/probe-r8/ProbeR8Tests.swift (verify-r7's and solver-r7's probes with
a staccato fraction and own feet gap per movement), ProbeNeedR8Tests.swift (the need along the travel),
run in DerivedData/solver-r8-base (HEAD) and solver-r8-dev (variants read from probe-r8/beside-mode.txt).

### Where the foot comes near

The premise "the heel reaches the standing toe after 5 cm of travel" does not hold. The start mark puts the
free toe 0.050 m behind the standing heel on the same track (gap 0.050 at u 0, 0.046 needs only 4 mm less).
By the foot's own clock (smoothstep along the arc):

| clock u | beat | travel so far | gap unmoved | move needed |
|---|---|---|---|---|
| 0.042 | 2.446 | 0.3 cm | 0.047 | 0 |
| 0.0625 | 2.469 | 0.7 cm | 0.043 | 12.9 mm |
| 0.083 | 2.492 | 1.3 cm | 0.039 | 20.9 mm |
| 0.146 | 2.560 | 3.5 cm | 0.021 | 29.6 mm (peak) |
| 0.31 | 2.744 | 14 cm | 0.048 | 0 |

So the need starts while the foot has travelled under 1 cm and its own speed is still under a fifth of its
peak. Starting the aside "where the foot actually comes near" is the same as starting it at the start of
travel; there is no later place to start it.

### Variants measured (rock.turn leader 1; the staccato bound is 0.5)

| Aside profile | whole foot acc (mm per (0.01 beat)^2) | aside acc | largest aside step per 0.01 beat | moving fraction | own gap |
|---|---|---|---|---|---|
| HEAD, ease on travel progress | 3.90 | 3.956 | 7.95 mm (verify-r7) | 0.500 | 0.046 |
| ease on the clock from footT 0 | 0.94 | 0.821 | 3.8 mm | 0.510 FAILS | 0.046 |
| ease on the clock from half of where the path reaches a quarter of its peak speed | 4.41 | 4.332 | | 0.500 | 0.046 |
| ease on the clock from where the path reaches a quarter of peak speed | no plan fits: gap back to 0.019 (also walks follower 0 0.029, sanguchito leader 8 0.031) | | | | |

The other side (past the inside of the standing foot) is a cross and needs more than `besideMost`. The
foot must be 13 mm aside within the first 7 mm of its travel; keeping its speed under the staccato
threshold until its path is under way leaves about 5 mm by then (an estimate from constant acceleration,
not run; the half way variant above is the measured case), so with the 0.5 staccato bound and these
marks no aside profile both clears the foot and stays smoother. Left as it is: it needs a ruling on the
staccato bound for this movement, or a chart change to the rock turn's start mark (the free foot 5 cm
further to the side, or the toe further behind the heel). DEFER(DG-149) stays open.

Side finding (not committed): the hybrid, ease on the clock from where the path reaches a quarter of its
peak speed and fall back to the travel ease when that does not fit, passes the full kit suite (252 with
probes, 0 failed, 136 known issues, staccato max 0.500) and lowers the aside acceleration of 17 of the 20
moved movements (rock.turn leader 2 2.196 to 0.860, side.step follower 0 1.943 to 0.710, side.step leader 4
1.480 to 0.556, rock.turn follower 3 0.900 to 0.224), but the whole foot acceleration is mixed (side.step
leader 4 2.51 to 2.86, media.luna leader 0 0.27 to 0.31; rock.turn follower 6 1.22 to 1.13, ocho.cortado
follower 0 0.32 to 0.23), and rock.turn leader 1 falls back, unchanged. Not committed, as it does not help
DG-149 and is not a clear gain.

## DG-138 crosses: none cleared

Classified at HEAD with DerivedData/probe-r8/ProbeCrossR8Tests.swift over the 127 held movements (this
probe leaves out `around` and the move aside, so its split differs from solver-r6's 81/27/19 at e151115):
marks 19, cross 76, swing 32. Crosses by figure: back.corte 3, open.reverse.turn 8, promenade 4, side.step
4, walks 6, baldosa 2, basic8 4, cruzada 2, giro.left 8, giro.right 8, media.luna 6, ocho.cortado 1,
ocho.milonguero 2, parada 2, sacada 4, salida.cruzada 2, sanguchito 2, vals.turn 8.

Lift over: OwnFeetClearanceTests counts a free foot only while its sole is under 0.05 m (the mannequin
foot box's depth), so clearing the standing foot's box means a sole at least 0.05 m up while crossing.
FeetMotionTests.feetLiftPerStyle (sourced: Argentine feet brush, ballroom feet skim low) holds the moving
ankle's peak rise to 0.015 m Argentine and 0.03 m ballroom. A 0.05 m lift fails that test for every one of
the 76. Not run: this follows from the two bounds as written.

Around: the least steady move along the standing foot's toe or heel direction that clears every crossing
sample, searched in 5 mm steps to 0.5 m: under 0.10 m for 1 movement (tango.sanguchito follower 7, heel
0.055 m), 0.10 to 0.20 m for 5, 0.20 to 0.30 m for 41, 0.30 m or more for 29. The move aside is capped at
0.02 m because a 2.5 cm move already broke ballroom grounding (solver-r6); detours of 14 to 50 cm would put
the free foot far off its charted line.

Counts before and after: 127 held (76 cross by this probe), unchanged. Needs a ruling: either a higher lift
allowed only while the foot crosses (the lift bounds would need a source for crossing feet), or chart
changes. DEFER(DG-138) stays open.

## Final suite

Clean export of 4f14918 (DerivedData/solver-r8-export): 246 tests, 0 failed, 0 skipped, 136 known issues,
38.9 s (DerivedData/solver-r8-final-swift-testing.xml). The new test keptMoveAsidePlanBelongsToItsOwnMovement
is among them. ASIDE-ONSET worst share 0.0001, ASIDE-ACCELERATION 3.956 mm, FEET-STACCATO ballroom max 0.500.
