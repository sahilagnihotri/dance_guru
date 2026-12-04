# motion-r5: the ball then heel rock of DG-117 (2026-12-04)

---- 2026-12-04 ----

## What was wrong

7b3691f gave every standing ballroom foot heel room (-25 deg) in `PoseDetail.grounded`. The front foot of a
backward walk is asked for a toe release from t 0.5. Before that its asked pitch is flat, so the room let it
rise onto its ball while the hips sank, and then the asked toe release rocked it back through flat onto its
heel. Measured, walks mv1, follower right, human, 0.2 beat steps (beat 2.0 to 4.0; asked in brackets):
-15 (-15), -9.7 (-9.7), -1.9 (-1.6), -4.8 (0), -8.7 (0), -13.3 (0), -11.4 (1.6), +5.3, +9.7, +13.4, +15.

## Fix

Heel room is now per foot (`PoseDetail.leftHeelRoom`, `rightHeelRoom`, `heelRoom(_:)`). In `PoseDetail.at`
a standing foot whose asked release is a toe release (`Stride.release > 0`) loses its room over the first
0.5 beat of the movement (`roomFadeBeats`, smoothstep), so it keeps what it landed with for a moment and the
grounded pitch does not jump. Every other foot keeps the style's -25. The 0.5 beat is tuning, not sourced.
After the fix the same foot goes -15, -9.7, -1.6, 0, 0, 0, +1.6, +5.3, +9.7, +13.4, +15: exactly the asked
pitches.

## Pelvis range per ballroom figure and role (m), before (7b3691f) and after

Measured with a scratch probe at 0.01 beat over each whole figure (pair grounding, mannequin and human);
`pelvisRangesMeasured` and `ballroomTangoHoldsItsLevel` print the same to the mm. Every row is the same to
0.1 mm: the room on toe releasing feet never set a pelvis extreme.

| figure, role | before mannequin / human | after mannequin / human | no room at all mannequin / human |
|---|---|---|---|
| back.corte follower | 0.0129 / 0.0175 | 0.0129 / 0.0175 | 0.0595 / 0.0710 |
| back.corte leader | 0.0114 / 0.0111 | 0.0114 / 0.0111 | 0.0170 / 0.0178 |
| open.reverse.turn follower | 0.0409 / 0.0422 | 0.0409 / 0.0422 | 0.0679 / 0.0733 |
| open.reverse.turn leader | 0.0135 / 0.0160 | 0.0135 / 0.0160 | 0.0186 / 0.0235 |
| promenade follower | 0.0591 / 0.0546 | 0.0591 / 0.0546 | 0.0938 / 0.1043 |
| promenade leader | 0.0422 / 0.0311 | 0.0422 / 0.0311 | 0.1082 / 0.1092 |
| rock.turn follower | 0.0593 / 0.0514 | 0.0593 / 0.0514 | 0.0975 / 0.0971 |
| rock.turn leader | 0.0453 / 0.0422 | 0.0453 / 0.0422 | 0.0592 / 0.0598 |
| side.step follower | 0.0600 / 0.0576 | 0.0600 / 0.0576 | 0.0982 / 0.0978 |
| side.step leader | 0.0544 / 0.0584 | 0.0544 / 0.0584 | 0.0621 / 0.0675 |
| walks follower | 0.0833 / 0.0913 | 0.0833 / 0.0913 | 0.0968 / 0.1061 |
| walks leader | 0.0421 / 0.0311 | 0.0421 / 0.0311 | 0.1081 / 0.1091 |
| pause, both | 0 / 0 | 0 / 0 | 0 / 0 |

The whole bob gain of 7b3691f is kept. `pinnedLevel` in `ballroomTangoHoldsItsLevel` already holds these
values (the larger of mannequin and human, to the mm), checked against them plus 3 mm, so the pins are
unchanged; only its comment records the remeasure. Argentine rows unchanged (heel room 0 there).

`ballroomGroundingNeverJumps` (generated sequence, seed 7): 3.870 deg at beat 32.30 and 0.013 m at 32.34,
as before; frames raised over 5 mm 5336 against 5546 before (the toe releasing feet no longer lift the hips
a little in their first half).

## Test

`FeetMotionTests.ballroomFootNeverRocksFromBallToHeel`: every ballroom figure, both roles, mannequin and
human, 101 samples per movement, after the pair grounding. Per foot while its solver ankle is on the floor:
a pitch that falls more than 5 deg below its highest so far to under -5 deg, and later goes over +5 deg, is a
rock. 26872 foot frames measured.

Falsification, in a clean `git archive HEAD` copy (DerivedData/clean-motion-r5) with my two files:
- 7b3691f source with the new test: fails, 8 rocks (walks mv1 follower right, mannequin ball -12.1, human
  -14.2; rock turn mv1 and side step mv3 follower right; ORT mv0 follower left and mv2 leader right, human;
  each about -5 then +5.3 at t 0.7).
- Fix switched off (`guard false, ...` in `room`): fails with the same 8. Restored: passes, 0 rocks.

## Left as it is

Counting across movement boundaries (scratch probe), 3 "rocks" remain after the fix against 11 before:
rock turn leader right (beat 7.39, mannequin) and side step leader right (beat 9.39, mannequin and human).
Timeline, side step leader right, mannequin: -7.4 at beat 7.0 (room from the movement before), flat by 7.4,
flat to 9.0, then the asked toe release. That is a heel lowering, a 1.6 beat flat hold, then a toe release:
two separate actions, not the rock, so the committed test stays per movement.

## Suites

Clean copy of HEAD plus my files: 238 passed, 0 failed, 0 skipped (xunit file; it does
not list known issues). The feet suite run shows the 9 known issues of ballroomTangoHoldsItsLevel (2 cm target). Not run on the live tree: a sibling has untracked test
files there (Steps/OwnFeetClearanceTests.swift and probes). None of them uses heel room.
