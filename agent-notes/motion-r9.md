# motion-r9: DG-150, DG-140, DG-141, DG-121, DG-116, DG-41, DG-119, DG-120

Baseline: clean export of e2bf5e1 (DerivedData/motion-r9-base), DanceGuruKit 246 tests, 246 passed, 0 failed,
0 skipped, 136 known issues.

---- 2026-12-04 ----

## DG-150: the walks follower's toes at 25 degrees where 15 is asked

Ruling (agent-notes/research-ballroom.md, DG-150, confidence low): 15 degrees, accept up to 20. Ballroom
`Footwork.toeRoom` 25 to 15, the toe release itself, so grounding never lifts released toes past what is asked.

Measured on every ballroom figure alone, both roles, after the pair grounding, every hundredth of each movement.
Highest shown toes up pitch (degrees, mannequin / human):

| figure role | toe room 25 (HEAD) | 20 | 15 (landed) |
|---|---|---|---|
| walks follower | 25.0 / 25.0 | 20.0 / 20.0 | 15.0 / 15.0 |
| rock.turn leader | 24.3 / 23.7 | 19.6 / 19.4 | 15.0 / 15.0 |
| side.step leader | 24.3 / 23.7 | 19.6 / 19.4 | 15.0 / 15.0 |
| open.reverse.turn follower | 22.8 / 22.6 | 17.4 / 18.8 | 15.0 / 15.0 |
| rock.turn follower | 22.2 / 22.1 | 18.6 / 18.6 | 15.0 / 15.0 |
| promenade follower | 19.0 / 19.3 | 17.0 / 17.2 | 15.0 / 15.0 |

Pelvis ranges (the level, mannequin / human) at 25 and at 15, metres: identical in every row except rock.turn
leader 0.038 to 0.039 (mannequin), side.step leader 0.037 / 0.034 to 0.038 / 0.035, back.corte leader human 0.008
to 0.009. Walks follower stays 0.076 / 0.085. So the 25 degree room bought almost no level: the range extremes
fall where the toe room is not working. No pin in ballroomTangoHoldsItsLevel rose by more than 1 mm (pins allow 3),
so no repin. At 15 the toe room equals the release and adds nothing; the mechanism is kept for a later value.

The ruling's order (DG-117 stride first, then lower to 15) did not matter here: the level does not depend on it.

New test `FootAngleTests.toesNeverLiftPastAWalkingHeelStrike`: no drawn ballroom foot shows more than 20 degrees
toes up (34744 foot frames). Falsified: toe room back to 25, FAILS (25.000 at walks follower right beat 4.0, 417
of 34744 frames over 20); restored 15, passes (worst 15.000).

Full suite on the work copy with the change: 249 tests (246 plus 2 probes and the new test), 0 failed, 0 skipped,
136 known issues. TOE-RISE worst 10.83 to 9.35 degrees per 0.1 beat; FEET-GROUND-JUMP pitch 2.969 / 3.044
unchanged; ROOM-FADE toe change 0.75 to 0.45 degrees per 0.01 beat; FEET-ROCK 0 rocks of 26872.
