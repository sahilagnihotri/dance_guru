# motion-r10: DG-119, DG-158

## motion-r10 2026-12-05

### DG-119: ballroom torso turns with the body

Before (HEAD cab6430 curve): 78 ruling checks, 28 over 0.10, worst 0.266 (side.step leader mv 3 t 0.5).

Tried first, kept in the code as the key slopes: torso tangent at each inner key chosen from the floor's
velocity along each neighbouring chord (weighted so both sides err alike), held monotone. Alone it gives 14 of
78 over, worst 0.163. The rest cannot be met by a C1 monotone Hermite: at a key where the turn reverses or
stops (back.corte mv 0 to 1, walks and promenade follower mv 6 / mv 4, side.step mv 3) the torso slope must
be 0 while the floor still moves, and the cubic's tangent basis spreads that over the whole span.

Landed (BodyPath.swift, ballroom tango only, other styles unchanged): on a span whose chord is over
`followTravel` 0.05 m the torso takes the floor's own share of the chord (the floor Hermite projected on the
chord), plus a short ease `keyEase` (u (1 - u/w)^2, w = `keyEaseSpan` 0.25 of the span) at each key that bends
the rate onto the key's torso slope. So the torso rate stays continuous (bodyVelocityIsContinuous and the
boundary jerk test still pass) and is 0 at reversals, and the share gap is at most 4/27 w times the rate gap.

Measured (working tree = HEAD 9d13c28 plus my files): 78 checks, 0 over 0.10, worst at the ruling points
0.000; every 0.02 of every movement worst 0.048 (back.corte follower mv 0 t 0.92: torso 0.942, body 0.893);
overshoot past either end of the turn 0.000.

Test: TorsoTurnTimingTests.ballroomTorsoTurnsWithTheBody, now a plain test, two sided: no ruling check over
0.10, no point of the movement (every 0.02) over 0.10, overshoot at most 0.01. Known issue removed.

Falsified:
- follow off (`follows = ... && false`, the old monotone torso): FAILS, 28 of 78 apart, worst 0.266, anywhere
  0.271. Restored: passes.
- `keyEaseSpan` 0.75: FAILS, 2 of 78 apart (worst 0.103), anywhere 0.145. So the every 0.02 check catches an
  ease that only lines up at the two ruling points. Restored 0.25: passes.

Full kit suite, working tree on HEAD 9d13c28 plus my files: 270 tests, 270 passed, 0 failed, 0 skipped, 128
known issues (129 at HEAD less the DG-119 one). Earlier clean export of 05a5cbf plus my files: 262 of 262, 0
skipped, 142 known issues (143 less 1). Argentine styles keep the monotone torso, so their pivot timing is
untouched.

### DG-158: the 15 degree toe room held by a test

FootAngleTests.toesNeverLiftPastAWalkingHeelStrike now also holds every drawn ballroom foot to the asked toe
release (15) plus `askedMargin` 0.1 (measured worst 15.000, walks and back.corte, float rounding only), on top
of the ruling's 20. footworkStaysInsideTheGaitRuling also asks toeRoom <= toeRelease for every style.

Falsified (PoseDetail ballroom toeRoom):
- 25: FAILS both tests (worst 24.3, rock.turn leader right beat 8.01; 356 frames over 20, 1213 over 15.1).
- 17, inside the old 20 bound: FAILS both new checks (worst 16.857, 0 frames over 20 so the old check passed,
  553 over 15.1; toe room 17 over the toe release 15). Restored 15: passes.

Full kit suite after restore, working tree = HEAD a2e09ff plus FootAngleTests: 270 of 270, 0 failed, 0 skipped,
128 known issues.
