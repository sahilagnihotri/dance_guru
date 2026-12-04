# verify-r8: independent check of movement round 8 (2026-12-04)

Checked 2791c83 (DG-152 aside onset check), 83493b6 (DG-153 kept plan test) and the notes 4f14918, f550639.
Round 8 changes only CouplePoseSolverTests.swift under Packages (diffed 2172a6e..HEAD), so the solver is the
verify-r7 solver. Every run was on a clean export under DerivedData/verify-r8*, never the live tree.

## 1. Full kit suite, export of HEAD f550639, three runs

| Run | Tests | Passed | Failed | Skipped (xunit) | Known issues | Time |
|---|---|---|---|---|---|---|
| 1 | 246 | 246 | 0 | 0 | 136 | 38.4 s |
| 2 | 246 | 246 | 0 | 0 | 136 | 49.1 s |
| 3 | 246 | 246 | 0 | 0 | 136 | 52.9 s |

Prints identical across runs apart from the order of two tied FEET-LEVEL entries and a timestamp.
ASIDE-ACCELERATION 20 movements, worst 3.956 mm (rock.turn leader 1, beat 2.48). ASIDE-ONSET worst share 0.0001
(side.step follower 0 sets off). STACCATO ballroom max 0.500. Load was 24 to 61 during the runs.

## 2. Falsification

| Item | Mutation | Result |
|---|---|---|
| DG-152 | `smootherstep` returns `c` (linear ramp), full suite | moveAsideEasesInAndOut FAILS: onset share 1.029 at walks follower 4 comes back; acceleration 2.902 mm passes. ballroomTangoFootMovesSharplyThenHolds also fails (0.51). Matches the report |
| DG-152 | 06da62d profile at the call site (verify-r7 mutA2 file), full suite | moveAsideEasesInAndOut FAILS both: 5.972 mm and share 1.8728; freeFootMovesAsideOnlyBetweenItsMarks fails. 154.9 s. Matches |
| DG-153 | cache key without `via` | keptMoveAsidePlan FAILS, via pair 3.65 mm. Matches |
| DG-153 | key `moveFrom.angle` blanked | FAILS, start turn 16.0 mm. Matches |
| DG-153 | key `pivotEnds` and its nil flag blanked | FAILS, pivot timing 18.3 mm. Matches |
| DG-153 | key `collectGap` blanked / `collect` blanked | FAILS 6.68 mm / 8.55 mm |
| DG-153 | key `side`, `footStarts` alone, `footArrives` alone, `pivotEnds` value alone, `moveFrom.y`, `moveTo.y`, `standFrom.x` alone, `standFrom.y`, `sideWay` | test PASSES each. The clock and pivot singles are redundant today (one StyleAction value each); the y values are not |
| DG-153 | `moveFrom.y` and `moveTo.y` both blanked, full suite plus a whole run cache probe | whole suite PASSES (249 with probe, 136 known). Probe (cache kept across all 50 bundled steps and 12 generated sequences, against emptied before each pose, every 0.02 beat): 108 of 131424 poses differ, max 0.47 mm. HEAD: 0 differ. So a real collision in bundled data that no test catches |

The DG-153 pairs vary the marks in x only, never in step length (y), and move the standing foot in x only, both
ends together.

## 3. Look probes, HEAD against verify-r7 (DerivedData/verify-r8-probe: verify-r7's four probe files, solver-r8's ProbeR8Tests, a new lift probe)

All 1429 probe lines shared with verify-r7-probe.log are identical: free foot floor acceleration and one frame
moves (PROBE7-ASIDE-WORST acc 3.956 mm, jump 7.95 mm, both rock.turn leader mv1), own feet gaps (min 0.065 m
side.step leader beat 11.41), partner clearance (min 0.0612 tango.ocho.cortado), pelvis ranges, grounding jumps
(2.97 / 3.04 deg, pelvis 0.0061), knee swing (GKNEE 0.0312 m), toe rise (10.83 deg), hand reach, below floor
(none), both heels up. Cache probe 23058 poses diff 0.

Foot lift (new, solver ankle rise, every 0.01 beat): no cross is lifted. Highest lift per figure is the style's
footLift: 0.025 m in every ballroom figure but pause, 0.010 m in every Argentine figure that moves, 0 in pauses
and embraces. While passing the standing foot (ankles under 0.12 m apart) the lift is the same 0.025 / 0.010.

## 4. New things a dancer might see

Nothing new: the solver is unchanged. The verify-r7 items stand: rock.turn leader mv1's 3 cm, half beat sideways
bow at 7.95 mm per frame (DG-149 open), and 76 crosses still passing through the standing foot (DG-138 open).

## Issues

- minor: keptMoveAsidePlanBelongsToItsOwnMovement does not vary step length. Dropping moveFrom.y and moveTo.y
  from the key passes the whole suite, yet changes 108 bundled poses by up to 0.47 mm.
- note: the onset bound 0.1 lets a ramp with a speed step under about 9 percent of peak pass (by arithmetic, not run).
- note: solver-r8's lift over figures come from reading the bounds; feetLiftPerStyle bounds 0.015 / 0.03 were not
  run against a 0.05 lift here either.
