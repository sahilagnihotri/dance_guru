# solver-r6: DG-138, free foot passes beside the standing foot

---- 2026-12-04 ----

## What was asked

Classify the 146 movements held in `OwnFeetClearanceTests.throughToday` by cause, then change the solver swing
so the free foot passes beside the standing foot without moving any mark. Keep partner leg clearance, clearance
margins, hand reach, the FootPath via and collect tests and the rest of the kit green.

## Classification at e151115 (before)

A held movement is one whose low free foot (lift 0.002 to 0.05 m) passes with its centreline under 0.045 m from
the standing foot's centreline (heel 0.05 m behind the ankle, toe 0.20 m ahead). Each held movement was probed for
its gap at both marks (free foot on its start mark and on its end mark, against the standing foot there).

| Cause | Meaning | Count |
|---|---|---|
| marks | a mark itself is already inside the standing foot (start or end gap under 0.045) | 19 |
| cross | both marks clear, but the free foot ends on the other side of the standing foot (charted cross, pivot across) | 81 |
| swing | both marks clear and on the same side: the straight or round swing alone passes through | 46 |
| total | | 146 |

marks by figure: back.corte 2, open.reverse.turn 2, promenade 4, walks 4, parada 2, sanguchito 5.

## The change

`CouplePoseSolver.solve`: after the existing round the ankle (`around`, ankleGap 0.06 m), the free foot is moved
straight sideways along the standing foot's right by `beside(at:natural:stand:free:)`. It samples the whole
movement on the foot's own clock (48 samples of footT, standing foot place and turn as solve computes them) and
takes the least sideways move that keeps the two centrelines `footGap` (0.046 m) apart, eased by a rate limit.
It is zero at footT 0 and 1, so the ankles stay exactly on their marks. It moves nothing when:

- either mark is already inside the standing foot (the marks cause),
- any sample needs more than `besideMost` (0.02 m, searched in whole centimetres so up to 0.03 m), which rejects
  crosses and pivots turning across,
- it would bring the ankles closer than min(ankleGap, the unmoved distance),
- it slows the foot through the middle of its travel below `besideSlowest` (0.4) of its peak speed,
- it would stop a step that came in under `besideComesIn` (0.14 m) from coming in.

All five tuning values are unsourced and say so in their comments.

`around` now returns a closure for the whole path so the crossings are found once; the old single point form
still exists and calls it.

## After

| Cause | Before | After |
|---|---|---|
| marks | 19 | 19 |
| cross | 81 | 81 |
| swing | 46 | 27 |
| total | 146 | 127 |

The 19 movements now clear (gap before, all 0.046 after):
promenade follower 2 (0.044), rock.turn leader 1 (0.019), leader 2 (0.017), follower 3 (0.039), follower 6 (0.043),
side.step leader 4 (0.027), follower 0 (0.033), follower 2 (0.029), follower 5 (0.038), follower 8 (0.043),
ballroom walks leader 0 (0.045), follower 0 (0.029), media.luna leader 0, 1, 2 (0.041 each),
ocho.cortado follower 0 (0.034), ochos.back follower 3 (0.028), ochos.forward follower 0 (0.034),
sanguchito leader 8 (0.031).

Swing movements still held, 27: open.reverse.turn 3, rock.turn 3, side.step 2, giro.right 8, media.luna 3,
ochos.back 3, ochos.forward 2, sanguchito 3. Each one is turned down by one of the guards above; which guard
turns down which movement was not broken down.

## What the tuning cost

- besideMost 0.12 (with besideSlowest 0.3) and then 0.06 fixed 29 and 27 movements but broke `FeetMotionTests.ballroomGroundingNeverJumps`:
  seed 2, follower left, beat 38.74 in ballroom.tango.side.step, 8.52 degrees of pitch in one frame. Her free
  left moved about 2.5 cm aside and the grounded partner leg clearance fell under its floor, so
  `PoseDetail.grounded` fell back to pitch 0 for one frame. At 0.02 the test passes and 19 movements are fixed.
- besideSlowest 0.3 left 6 movements slower than the FeetMotionTests collect speed bound. At 0.4 none are.
- Without besideComesIn, sanguchito leader came in only to 0.19 m on a long step and failed
  `freeFootComesInBesideTheStandingFoot`.

## Partner clearance, before and after (LegClearanceTests and ClearanceMarginTests prints)

Same run against the HEAD solver and the changed one. Only one figure moved:

| Figure | Before | After |
|---|---|---|
| tango.media.luna | 0.149 m at beat 0.40 | 0.146 m at beat 0.40 |

Every other LEG-CLEARANCE and CLEARANCE-MARGIN line is identical (minimum still ocho.cortado 0.061, rock.turn
0.065, baldosa and basic8 0.066; margins open.reverse.turn 0.079, sanguchito 0.076, ochos.forward 0.075,
side.step 0.092).

## Tests

- Full kit: 242 tests, 0 failed, 0 skipped; OwnFeetClearanceTests records 127 known issues, none unrecorded.
- New `CouplePoseSolverTests.freeFootMovesAsideOnlyBetweenItsMarks`: a foot swinging straight past 3 cm to the
  side is moved more than 1 cm aside at the middle, clears 0.045, and is back to zero at both ends.
- Falsified: with `beside` returning zero, the new test fails (moved 0.0 m) and all 19 cleared movements fail as
  unexpected in `freeFootPassesBesideTheStandingFoot` at their old gaps. Restored, both pass.

## Left open

- marks (19): a mark is inside the standing foot. Needs a content or chart change; the solver must not move marks.
- cross (81): the free foot ends on the far side. Passing beside cannot fix these; a lift over the standing foot
  for a charted cross, or chart changes, would.
- swing (27): turned down by the guards. Not broken down per guard; giro.right leader (8) and media.luna
  leader 3 to 5 turn the free foot while the pivot is still turning, which looks like the reason, but this is
  unverified. Two more cleared at besideMost 0.06 and were given up for grounding.
