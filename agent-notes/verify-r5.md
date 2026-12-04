# verify-r5: independent check of movement round 5 (2026-12-04)

Checked da02c23 (DG-117, a foot asked for a toe release gets no heel room) and 4dda6f9 (DG-127, rock 6 via on the
near side, OwnFeetClearanceTests). Every run was on a clean `git archive` export under DerivedData/verify-r5*,
never the live tree. Each `swift test` ran bare with `--disable-sandbox`; chained runs fail to write the manifest.

## 1. Full kit suite, clean export of HEAD 4dda6f9

240 passed, 0 failed, 0 skipped, exit 0. 155 known issues: 146 in freeFootPassesBesideTheStandingFoot and 9 in
ballroomTangoHoldsItsLevel. The new tests ran: ballroomFootNeverRocksFromBallToHeel (26872 foot frames, 0 rocks),
freeFootPassesBesideTheStandingFoot, sideStepRockSixPassesBesideHisRightHeel (0.065 m at beat 11.41, lift 0.023).
ballroomGroundingNeverJumps: 3.870 deg at beat 32.30, 0.013 m, 5336 frames raised (5546 at 7b3691f).
The reported counts (238 after da02c23, 240 after 4dda6f9) hold.

## 2. Falsification (each mutation in its own export)

| Item | Mutation | Result |
|---|---|---|
| DG-117 toe release room | PoseDetail.swift back to 7b3691f (mutA) | ballroomFootNeverRocksFromBallToHeel FAILS, 8 rocks (walks mv1 mannequin follower right, ball -12.1 then heel 5.28). Matches the claim |
| DG-127 near side via | side step JSON back to 5985ff7, far side via (mutB) | sideStepRockSixPassesBesideHisRightHeel FAILS (0.000 at beat 11.46, lift 0.025); freeFootPassesBesideTheStandingFoot FAILS with an issue outside the known list |
| DG-127, no via | side step JSON back to 5985ff7^ (mutC) | Only sideStepKeepsRoomOverTheMargin fails. Own gap is 0.059, over 0.045, so BOTH own feet tests PASS. content-r5 says both were falsified against 5985ff7^; that is not true |
| 0.5 beat room fade | `room * (1 - smoothstep)` replaced by `0` (mutD) | Nothing in the movement suite fails. No test guards the fade length |

## 3. Flaky test, older than this round

footPathBrushesThroughTheCollectPoint (6d8318d, DG-118) draws 200 paths from an unseeded
SystemRandomNumberGenerator and checks `speed > 0.05 * length * 2 * dt`. It failed in 2 of 5 runs on exports that do
not touch FootPath (mutB 0.000150 against 0.000185, mutD 0.000118 against 0.000212). It needs a seeded generator.
No TODO entry exists for it.

## 4. Round 4 probes re-run on HEAD

Pelvis range, m, solver / mannequin / human: identical to the round 4 table for all twelve ballroom rows (walks
leader 0.108 / 0.042 / 0.031 ... back.corte leader 0.017 / 0.011 / 0.011). Side step partner margin at 0.01 beat:
0.0920 m at beat 6.31, right shin to right shin, unchanged. The seven ballroom JSON files regenerate byte
identical from scripts/content/author_steps_ballroom.py.

- Below the floor: lowest point 0.0000 m, 0 frames below 2 mm.
- Both heels up at once: 0 frames.
- Heel up on a weighted foot: same as round 4. Worst walks and promenade follower 8.8 deg extra at share 0.70,
  ORT follower right 15.0 against 10.1 asked at share 0.96 (back step onto the ball).
- The round 4 look bug is gone. Walks mv1 follower standing right, human: 0.0, +1.6, +5.3, +9.7, +15 (was down to
  -13.3 then up to +15). The ball then heel rock no longer shows.
- Ball then heel cases left by my looser probe: 16, all the asked -15 to +15 (a back step landing on the ball,
  then a toe release). That is the model's footwork, not grounding.

## 5. Things checked against 7b3691f to see whether they are new

- Heel first rolls: heel at -25 at t 0 carried over from the previous movement, rolling through flat to toes up
  +15 by t 0.3 to 0.75 (walks mv5 follower left, promenade mv3 follower left, side.step mv3 leader right,
  rock.turn mv4 and side.step mv6 follower right). The same list prints on the round 4 export, so NOT new. In
  walks the follower's left goes -24.6, -21.2, -10.5, +5.3 at t 0.3, then +15. About 30 deg in 0.3 beat, a quick but
  continuous roll through the foot; I would not call it wrong without seeing it.
- Mannequin pitch jump 5.60 deg per 0.01 beat at beat 26.45, seed 2 (follower right -5.6 to 0.0). The same number
  at the same beat on 7b3691f, so NOT new. It is over the 4 deg bound, which ballroomGroundingNeverJumps only
  checks for the human on seed 7. Human worst over 6 seeds is 3.87.

## 6. Own feet, every figure

Both feet on the floor with the centrelines touching (gap under 0.045, many at 0.000): back.corte leader 2.74 to
3.22, ORT leader 0.74 to 1.22, promenade both roles 0.74 to 1.22, walks both roles 4.74 to 5.22, parada follower
7.88 to 8.13, sanguchito leader 5.94 to 6.13, sanguchito follower 1.88 to 2.13 and 3.88 to 8.07. Some are real
stances (feet together, a sanguchito sandwich); the ballroom half beats at x.74 to x.22 look like a weight change
with the feet still overlapping and want a look. These sit inside the 146 held known issues, which carry no TODO
ID and no DEFER tag: the test comment points only at agent-notes. Under the project rule that leaves them parked.

## Issues

- important: content-r5's falsification claim is wrong for 5985ff7^. The own feet tests pass at 0.059 with no via;
  only sideStepKeepsRoomOverTheMargin catches that case.
- important: footPathBrushesThroughTheCollectPoint is flaky (unseeded random, 2 of 5 runs red). Older than round 5.
- medium: 146 known issues in freeFootPassesBesideTheStandingFoot have no TODO ID or DEFER tag.
- minor: nothing guards the 0.5 beat room fade (mutD passes).
- note, older: mannequin pitch jump 5.6 deg on seed 2; ballroom feet overlap for half a beat while both are down.
