# solver-r10: pelvis rate kinks, the round the ankle test, crosses (DG-41, DG-159, DG-138)

## solver-r10 2026-12-05

All runs on an export of HEAD (DerivedData/solver-r10-export, `git archive HEAD Packages` plus my files), because
a sibling's half edited FootAngleTests.swift did not compile in the shared tree at the time.

### DG-41: pelvis height rate

Measure (SolverPelvisRateTests.worstRateJump): solver pelvis height every 0.01 beat over generated sequences, every
style, advanced, four phrases, seeds 1 to 7, both roles; the worst change of rate between one 0.01 beat and the
next, m per beat. It reproduces motion-r9's figures exactly.

| Variant | ballroom | milonga | vals | tango |
|---|---|---|---|---|
| HEAD (hard limits, sine lift) | 0.268 | 0.148 | 0.058 | 0.220 |
| soft cap and soft levelling, width 0.02, hipDrop 0.04, sine lift | 0.187 | 0.070 | 0.031 | 0.204 |
| the same with the lift as sin squared | 0.106 | 0.043 | 0.026 | 0.205 |
| hard limits, sin squared lift | 0.342 | 0.131 | 0.049 | 0.219 |
| soft cap only (hard levelling), sin squared lift | 0.318 | 0.138 | 0.031 | 0.205 |
| soft cap only, sine lift | 0.352 | 0.135 | 0.039 | 0.204 |
| landed: soft cap, soft levelling, width 0.02, hipDrop 0.05, sin squared lift | 0.106 | 0.036 | 0.026 | 0.205 |

Causes found by probing the worst frames (a temporary probe, not committed):
- ballroom seed 7 follower 37.38 (HEAD): one hip reaches its limit while rising at 0.5 m per beat and stops; the
  pelvis is the mean of the two hips, so its rate halves in one frame. Same in milonga and vals.
- ballroom seed 2 leader 52.20 (after the soft min): the staccato foot sets off at t 0.2 and its lift `sin(pi u)`
  leaves the floor at speed, so the leg's reach and the hip height change rate at once. Hence sin squared, which
  has the same peak at the middle (movingFootLiftsMidway unchanged) and no upward speed at either end.
- tango seed 3 follower 61.45 (all variants): the free foot's own path has a corner where `around` joins its arc
  round the standing ankle (ankle 0.060 m from the standing ankle there, x speed 1.4 to 0.5 m per beat in one
  frame). The pelvis follows the foot. Not a height limit, so the soft min cannot help. DEFER(DG-41): needs the
  arc joined tangentially, or a new ID; same corner solver-r9 suspected for DG-151's side finding.
- What is left in ballroom (seed 2 leader 30.21) and milonga is the pelvis following the foot as it sets off,
  spread over five or more frames at about 0.1 per frame: curvature, not a corner.

Constraints that shaped the landed variant:
- A smooth minimum that never exceeds the hard one has to dip below it near the corner. Under the cap (pelvisHeight
  against reach) the dip is harmless. Under the levelling (higher hip against lower hip plus hipDrop) at hipDrop
  0.04 it bends the higher, nearly straight leg's knee forward: tango.basic8 and tango.salida.cruzada legs fell
  from 0.073 to 0.064 m at width 0.02 (0.0696 at 0.01, 0.0716 at 0.005, 0.0684 with the soft levelling in the
  solver only), under ClearanceMarginTests' 0.072 m.
- Shifting the band above the hard limit (never lower than the hard levelling) keeps the margin but lets the hips
  tilt up to hipDrop plus the width, and HumanRigTests.refitUsesTheModelsBones holds the tilt to hipDrop.
- So hipDrop goes from 0.04 to 0.05 with the plain soft levelling at width 0.02: the higher hip starts following
  about where it did at 0.04 and tilts at most 0.05. Margin and tilt tests pass. Unsourced tuning; the visible
  change is up to 1 cm more hip tilt in wide steps. Main session: flag if 0.05 is not acceptable.
- `levelled` stays hard for HumanRetarget.refit and PoseDetail; the solver uses the new `softLevelled`.
- The quiet stance is lowered by at most heightEase / 4 = 5 mm (standing over one foot, the leg reaches only
  4.5 mm over pelvisHeight): emptySequenceStandsFacingPartner now asks for pelvisHeight less at most that.

Test: SolverPelvisRateTests.pelvisHeightRateHasNoKink, bounds ballroom 0.12, milonga 0.042, vals 0.03 (measured
values with about 15 percent spare, unsourced); tango one sided pin 0.21 plus a known issue at the ballroom bound
for the `around` corner.

Falsified (export, --filter SolverPelvisRateTests):
- HEAD solver: FAILS ballroom 0.268, milonga 0.148, vals 0.058, tango pin 0.220.
- heightEase 1e-9 (hard limits, rest kept): FAILS ballroom 0.260, milonga 0.153, vals 0.049, tango pin 0.219.
- lift back to plain sine (soft limits kept): FAILS ballroom 0.187, milonga 0.061.
- restored: passes.

Full kit suite on the export with the change: 263 tests, 0 failed, 0 skipped, 144 known issues (one new, the
tango corner). OwnFeetClearanceTests, LegClearanceTests, ClearanceMarginTests (basic8 and salida cruzada over the
margin, exempt rock.turn 0.0649 unchanged, ocho.cortado 0.0609 against its 0.0612 pin, within the 3 mm it allows), feet on marks, HumanRigTests all pass.

### DG-159: a round the ankle test through the solver

First checked whether the skip can change a pose at all: a probe (temporary, not committed) replicating the
solver's per moment `aroundUsingSide` and `besidePlan` over 3000 random movements with the standing foot turning up
to 150 degrees and sliding up to 3 cm, neutral, tango and ballroom actions, with and without the collect: 15260
solves go round by the side, 0 get a plan. So reverting the skip changes no pose, and no test of poses can fail
on it. What the skip does change: the solver neither works out nor keeps a plan for such a solve, which is what
lets the kept plan's key leave out the standing foot's turn at the moment (DG-156).

Change: the key is built by `CouplePoseSolver.besideKey` (moved out of `solved`, same contents), so a test can
look a movement's plan up.

Test SolverRoundTheAnkleTests.solverSkipsTheMoveAsideGoingRoundTheAnkle: the goingRoundTheAnkle swings (seed
159, 800 draws), each solved through `solved` at 23 moments. For the 137 that go round by the side: no moment
moves aside and no plan is kept under the movement's key. Control: the other 663 are solved once and their plan
must be found under the test's key (more than half; another test empties the shared store now and then, seen
once: 662 of 663), so the key is the solver's own.

Falsified (export of 41db2fe plus my files):
- skip reverted (`if usesSide && false`): new test FAILS, 137 of 137 kept; goingRoundTheAnkleTakesNoMoveAside
  still passes (723, 0), which is DG-159's point.
- skip reverted and besideMost 0.05: new test FAILS (137 kept, 161 moments moved aside); the old test fails too
  (26 of 723).
- restored: passes, 137 round, 0 kept, 0 moved, control 662 to 663 of 663.

Full kit suite (export of 53022a1 plus my files): 264 tests, 0 failed, 0 skipped, 144 known issues.

### DG-138 crosses: not started in code, and why it belongs with the content

The solver poses one dancer at a time and never sees the partner, so a solver wide route (solver-r9's `crossLane`)
cannot tell the five figures where the lane walks into the partner's foot (side.step 0.024 m, baldosa 0.010,
basic8 0.003, cruzada 0.003, salida.cruzada 0.001) from the 26 where it is clear. Gating it per figure needs either
a per movement flag in the step JSON or authored via points, and both are content (scripts/content, step JSON),
not my paths. Making the solver partner aware (solve the partner at each sample of the plan and reject a lane that
comes within 0.06 m) is possible through `posed(sequence:)`, which has both roles, but it doubles the work per kept
plan and ties one dancer's path to the other's, a design change I did not want to start at the end of a round.

Proposed split (needs the main session's call; DG-138):
1. content: for each cross-room movement (23, solver-r9's class table), author the beside then across route as via
   points with `collect` off, using solver-r9's lane geometry (lane at the collect gap on the start mark's side,
   across level with the start or end mark once clear lengthwise), and check LegClearanceTests per figure. Start
   with the figures the r9 lane cleared without touching the partner: rock.turn (leader 0, follower 0, 1), walks
   (leader 1, 5, follower 1), promenade leader 3, ORT follower 2, ocho.cortado follower 2, sacada follower 1, 5.
2. solver-r10 or its successor: take each cleared movement out of OwnFeetClearanceTests.throughToday in the same
   commit as the content change (the table fails as an unrecorded known issue when one comes clear).
3. cross-short (38) and the pivots (22) need the ruling's "collect beside the ankle, pivot, then step out" timing,
   a solver change, after 1 and 2.

### DG-157: the speed step where `around` joins its arc

Probe at HEAD (temporary, not committed), largest scaled floor acceleration of either ankle (second difference
over h squared, m per beat squared) over one movement, at h 0.001 and 0.0001 beat:

| Movement | HEAD 0.001 / 0.0001 | eased join 0.001 / 0.0001 |
|---|---|---|
| open.reverse.turn follower 1 | 1246 / 18579 | 918 / 7872 |
| media.luna follower 4 | 2042 / 17833 | 367 / 1068 |
| promenade leader 3 | 905 / 8899 | 136 / 180 |
| giro.left follower 7 | 721 / 7391 | 131 / 511 |

Growing tenfold for a tenfold finer step is a speed step. What is left: ORT follower 1 at beat 1.446 is the foot
reversing at the collect point (FootPath, path-r10's DG-139), not `around`; media.luna's 1068 is a single sample
spike at t 0.4697 (about 0.09 m per beat of speed step against the 1.6 removed), not traced, possibly one of
FootPath's chord joins (path-r10); unverified until their FootPath lands. The rock.turn, side.step and walks
figures path-r10 listed under the lift (13133 at 0.0001 in rock.turn leader movement 4) are the foot reversing at
the collect point too (x 0.21990, 0.21995, 0.22000, 0.21992): FootPath's, not the lift.

Change (CouplePoseSolver.aroundUsingSide): polar form round the standing ankle. Distance: the path's own, rounded
up onto the ring with a quadratic smooth maximum (`softMax`, band 0.01 m), so never inside the ring and no corner
where it meets it. Angle: the path's own up to the crossing, the arc's (as before) between the crossings, and over
a stretch before and after (`aroundEase` 0.25 of the detour's progress, counted as at least `aroundSpanLeast`
0.15) own + rate gap * (u - crossing) * smoothstep, so angle and angle rate are continuous. Marks unchanged.

A first version blended the arc's angle extrapolated backwards: it swung the foot sideways before the crossing and
made besidePlan refuse its fixture (freeFootMovesAsideOnlyBetweenItsMarks narrowest 0.016, keptMoveAsidePlan pairs
all zero). Replaced. Tuning the stretch: at least 0.2 took tango.salida.cruzada m5 follower to 0.246 of its peak
speed at the collect point (FeetMotionTests bound 0.25); at least 0.1 left the tango pelvis jump at 0.250; 0.15
passes everything.

Cost, reported plainly: the tango pelvis rate jump at seed 3 follower 61.47 (media.luna) reads 0.233 at 0.01 beat
sampling, against 0.205 for the old corner: the foot now leaves the arc with a short hook (about 3 cm outward)
instead of a corner. Its acceleration is finite now, but at 0.01 beat it reads a little worse. SolverPelvisRateTests'
tango pin moves from 0.21 to 0.245; vals improves (0.026 to 0.012). DEFER(DG-41) still covers it.

Test SolverAccelerationTests.aroundTheAnkleKeepsTheFootSpeedContinuous: 290 detours of quadratic paths through
the ring, scaled acceleration at 1e-3 and 1e-4 of progress: worst ratio 1.25 (bound 1.5; from 1e-4 to 1e-5 the
values grow only 1 to 3 percent, so 1.25 is coarse sampling of a fast changing acceleration), closest to the ankle
0.0600 m, marks unmoved. Falsified: with HEAD's join the ratio is 19.15 (FAILS); restored, passes.

Full kit suite (export of 53022a1 plus my files): 265 tests, 0 failed, 0 skipped, 144 known issues.
FeetMotionTests collect speed passes, move aside fixture 0.0466 narrowest, own feet table unchanged.

### DG-157: the lift's vertical speed step

Already fixed by the DG-41 commit (53022a1): the lift is `footLift * sin(pi * footT)^2`, whose rate is zero at
footT 0 and 1, so the clamped ramp of the staccato foot clock no longer steps the vertical speed. path-r10's
alternative `sin(pi * smoothstep(footT))` would also be C1; not needed.

Test SolverAccelerationTests.liftLeavesAndMeetsTheFloorWithoutASpeedStep: a straight swing 0.25 m beside the
standing foot (no detour, no collect), ankle height over the movement at 1e-3 and 1e-4: ballroom 1.6313 and 1.6313,
tango 0.1974 both, neutral 0.7896 both. Falsified: with the plain sine lift ballroom reads 142.80 at 1e-3 and
1428.00 at 1e-4 (FAILS, ratio 10.0; 142.8 is path-r10's figure); the Argentine and neutral styles start their foot
at t 0 so they show no step there. Restored: passes.

### DG-157: path-r10's lift points rechecked on the solver (export of HEAD 092c0cd's solver)

Largest scaled vertical acceleration of either ankle within 0.02 beat of the beat path-r10 named, m per beat
squared, at h 0.001 and 0.0001 beat (temporary probe, not committed):
- ballroom.tango.rock.turn beat 4.2, leader and follower: 1.63 and 1.63 (path-r10 read 142.8 before sin squared).
- ballroom.tango.side.step beat 4.2, both roles: 0.00 and 0.00 (both feet level there now; was 142.8).
- ballroom.tango.walks beat 1.5, both roles: 0.41 and 0.41 (was 71.4).
All settle as sampling gets finer, so no vertical speed step is left at those points.

The tango pelvis pin did not drop with the C1 join (0.233 against 0.205 for the corner, see above), so it stays a
one sided pin at 0.245 with the DG-41 known issue rather than becoming a plain bound.
