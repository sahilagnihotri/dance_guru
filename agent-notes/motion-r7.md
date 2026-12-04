# motion-r7: grounded knee swing (DG-147) and walks toe flick (DG-148)

---- 2026-12-04 ----

## DG-147: the grounded knee swings sideways

All runs on a clean export of HEAD (DerivedData/motion-r7-probe, verify-r6 probes plus ProbeR7KneeTests).

Trace, seed 5, human leader right leg, beats 5.12 to 5.32. "bend" is the knee's offset from its hip to ankle
line, split along the foot (fwd) and across it (side), metres.

| beat | solver bend fwd / side | refit bend fwd / side | grounded bend fwd / side |
|---|---|---|---|
| 5.19 | 0.0195 / -0.0003 | 0.0237 / 0.0143 | 0.0165 / 0.1442 |
| 5.23 | 0.0343 / -0.0005 | 0.0263 / 0.0087 | 0.0890 / 0.1134 |
| 5.26 | 0.0609 / -0.0011 | 0.0496 / 0.0086 | 0.1382 / 0.0425 |

The solver's knee bends straight forward over the toes, by 2 cm. The leg is near straight; its foot stands on
its ball at -25 degrees, which raises the ankle 5.7 cm, so the grounded leg bends 14.6 cm. The direction of that
bend came from the old knee measured against the NEW hip to ankle line:

- `HumanRetarget.refit` took `(oldKnee - oldHip)` square to the refitted hip's line. The refitted hip sits
  elsewhere (rig hip width), so part of the solver's thigh leaked in as a 1.4 cm sideways bend, as large as
  the real 2.4 cm forward one.
- `PoseDetail.knee` took `(oldKnee - newHip)` square to the raised hip and rolled ankle's line, the same leak.

With a 2 cm true bend, a 1.4 cm leak pointed the grounded knee 82 degrees sideways; as the solver knee bent
further the true bend won and the knee swung 14 cm across in 0.07 beat. Not a pole flip or an IK branch: both
use the bend as their pole correctly, the pole itself was wrong.

Fix: both now take the old knee's bend square to the OLD hip to ankle line (the solver's own bend), then
project it square to the new line. After: grounded bend 0.146 fwd / -0.001 side all through, the knee moves
about 3 mm per 0.01 beat.

New test `FeetMotionTests.groundedKneeNeverSwingsSideways(drawn:)`: seeds 1 to 7 generated ballroom, both
roles, mannequin and human, pair grounding, 0.01 beat, 179200 leg frames per figure. The change of the bend
across the foot may not exceed 0.015 m per 0.01 beat (bound unsourced: about twice the worst after).

| code | mannequin | human |
|---|---|---|
| HEAD (both fixes reverted) | 0.112 at 5.23 seed 5 leader right, FAIL | 0.034 at 5.25 seed 5 leader right, FAIL |
| grounding fix only (refit at HEAD) | 0.007, pass | 0.028 at 5.23 seed 5 leader right, FAIL |
| refit fix only (grounding at HEAD) | 0.112 at 5.23, FAIL | 0.023 at 33.15 seed 7 leader right, FAIL |
| both | 0.007 at 27.50 seed 3 leader left | 0.008 at 27.50 seed 3 leader left |

So both parts were needed and the test guards each. The mannequin had it worse than verify-r6 saw on the human.

Full kit on the export with both fixes: 256 tests (242 plus the probe suites and the new test), 0 failed,
136 known issues (unchanged). Compared with verify-r6's run and probe logs at 06da62d:

- PELVIS-RANGE: all 100 lines identical. FEET-LEVEL, FEET-ROCK, FEET-GROUND-JUMP pitch and pelvis identical.
- PROBE-HEEL: identical except back.corte follower mannequin "no room" range 0.060 to 0.059.
- EMBRACE (hand reach): identical.
- Partner leg clearance moved by millimetres in most figures because refitted knees now point where the
  solver's do. Minimum still ocho.cortado, 0.0608 to 0.0612. Up: baldosa 0.066 to 0.088, basic8 0.066 to
  0.073, walks 0.081 to 0.094. Down most: ochos.back 0.183 to 0.154, giro.left 0.171 to 0.162, vals.turn
  0.170 to 0.161, media.luna 0.146 to 0.141. CLEARANCE-MARGIN worst open.reverse.turn 0.079 to 0.078.
- PROBE-GKNEE worst grounded knee move 0.0505 m (seed 5 leader 5.23) to 0.0312 m (seed 5 leader 32.41,
  where the knee angle changes 6.0 degrees in 0.01 beat, same as before: a bend, not a swing; not looked at).

---- 2026-12-04 ----

## DG-148: the walks follower's front toes flick

Probe ProbeR7ToeTests (DerivedData/motion-r7-probe), ballroom.tango.walks movement 1 on its own, follower right
foot (the front foot the body moves back off), asked pitch from `PoseDetail.at`, room from it, shown pitch after
pair grounding, human:

| t | asked | room before | shown before | room after | shown after |
|---|---|---|---|---|---|
| 0.70 | 5.3 | 25.0 | 6.3 | 8.8 | 5.5 |
| 0.75 | 7.5 | 25.0 | 16.0 | 12.5 | 9.9 |
| 0.80 | 9.7 | 25.0 | 24.1 | 16.2 | 15.8 |
| 0.90 | 13.4 | 25.0 | 25.0 | 22.4 | 22.4 |
| 1.00 | 15.0 | 25.0 | 25.0 | 25.0 | 25.0 |

Cause: toe room (25, `Footwork.toeRoom`) fades in over the movement's first half beat whatever the release, so it
was whole by t 0.5. `grounded` weights it from 5 to 10 degrees asked, so as the release crossed that band the
shown pitch jumped to the full room: 6.3 to 24.1 in 0.1 beat while 5.3 to 9.7 were asked. That is about four
times what the release asks, 18 degrees in about 0.06 s at walking tempo; a viewer sees the toes snap up. The
release itself never asks more than about 4.5 degrees in 0.1 beat (15 over a smoothstep across half a beat).

Fix (PoseDetail.at, toeRoom): the room is also capped at the asked pitch times the footwork's own ratio of toe room
to toe release (25 to 15), so it grows with the release and the whole room arrives with the whole release. No new
constant. The foot still ends at 25 with 15 asked: that is DG-141's room keeping the level, left as designed.

New test `FeetMotionTests.releasedToesRiseWithTheRelease(drawn:)`: seeds 1 to 7, both roles, both feet,
mannequin and human, pair grounding. The shown toes-up pitch (below flat counted as flat) may not rise more than
12 degrees over any 0.1 beat (unsourced bound, just over the 10.8 that remains).

| code | mannequin | human |
|---|---|---|
| HEAD toe room (reverted) | 17.88 at 33.80 seed 7 follower right, FAIL | 18.17 at 5.80 seed 5 follower right, FAIL |
| fixed | 10.83 at 27.81 seed 2 follower right | 10.83 at 27.81 seed 2 follower right |

Per 0.01 beat the change is small either way (worst shown step 1.9 degrees both before and after, at a heel
coming down near flat), which is why a 0.01 beat bound could not see the flick; the 0.1 beat window does.

Guards kept green (fixed code): ballroomTangoHoldsItsLevel (same 9 known issues, same values),
ballroomGroundingNeverJumps (pitch 2.969 human, 3.044 mannequin, pelvis 0.006 both, unchanged; frames raised over
5 mm 38744 to 38526 and 35701 to 35441), roomFadesOverHalfABeat (toe change worst 0.75 degrees in 0.01 beat,
unchanged; frames fading 26000 to 32226), ballroomFootNeverRocksFromBallToHeel (0 rocks of 26872).

Pelvis ranges per role (PELVIS-RANGE, every ballroom line, mannequin and human), identical before and after to the
millimetre; none rose:

| figure | role | mannequin | human |
|---|---|---|---|
| walks | follower | 0.076 | 0.085 |
| walks | leader | 0.042 | 0.031 |
| side.step | follower | 0.060 | 0.051 |
| side.step | leader | 0.037 | 0.034 |
| rock.turn | follower | 0.059 | 0.048 |
| rock.turn | leader | 0.038 | 0.035 |
| promenade | follower | 0.029 | 0.038 |
| promenade | leader | 0.042 | 0.031 |
| open.reverse.turn | follower | 0.041 | 0.042 |
| open.reverse.turn | leader | 0.011 | 0.014 |
| back.corte | follower | 0.013 | 0.017 |
| back.corte | leader | 0.009 | 0.008 |

Mid movement the walks follower's pelvis sits up to 7 mm lower than before (0.907 to 0.900 at t 0.80), since less
room is taken early, but its range over the figure is unchanged (where its extremes fall was not traced). The argentine styles
have no toe room, so nothing changes there.
