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

---- 2026-12-04 ----

## DG-121: a released heel through a pause, and the clearance bisection between frames

Probe (work copy, every 0.01 beat, generated sequences seeds 1 to 7, advanced, all four styles):

- No bundled step has a gap between movements any more (checked every step JSON), so the "pause gap" of
  agent-notes/pose-detail.md is now a pause movement: the dancer keeps the weight and the free foot stays put.
  There the free foot's released heel eased down on the foot clock (`footStarts` to `leadBy`) across the whole
  pause. Traced: vals seed 3 leader right, heel -20 at the end of vals.walk (beat 72.0), still -17.5 at 72.5,
  -5.2 at 73.5, flat only near 74.2 (2.25 beats into the 3 beat pause). Ballroom tango pause: -25 untouched
  for 0.4 beat, flat by 1.5 beats.
- The longest still and heel up stretches outside pauses (ballroom 1.11 beats at -25, tango 1.68, vals 2.52)
  are the trailing foot releasing while the body moves forward off it, and ballroom's staccato wait before the
  foot leaves. Both are the footwork as designed, not this item.

Fix (PoseDetail.at): in a pause (Stride.holds: weight kept, free foot travels under `strideMetres`) the free
foot's pitch settles to flat over `flattenBeats` (0.5 beat) from the pause start, as a landed lead flattens.
Continuous at the pause start (it starts from the previous end pitch).

Clearance bisection at frame rate: shown pitch change per 0.01 beat after the pair grounding, mannequin legs:
tango 2.079 degrees (622 frames reduced by the bisection), milonga 1.199 (0 reduced), vals 0.600 (0 reduced);
human figures in the probe gave the same worst values. Under the 3 degree `pitchNeverJumps` bound everywhere, so
nothing to fix; it is now tested in the Argentine styles too (ballroom has `ballroomGroundingNeverJumps`).

New tests in PoseDetailPauseTests:
- `releasedHeelSettlesInAPause`: 131 pauses, 28 start with a released foot; every foot within 0.5 degree of
  flat from half a beat in. Falsified: the settle line disabled, FAILS (17.476 degrees, vals seed 3
  vals.pause leader right, 0.5 beat in); restored, passes (0.000).
- `clearanceNeverSnapsTheShownPitch(style:)` tango, milonga, vals: worst shown change 3 degrees per 0.01 beat.
  Falsified: the pair grounding returning `both(0)` (pitch dropped to flat whenever the bisection engages),
  FAILS tango 19.958 degrees at seed 4 beat 59.03; restored, passes (2.079).

Full suite on the work copy: 249 tests, 0 failed, 0 skipped, 136 known issues. FEET-LEVEL, FEET-GROUND-JUMP,
TOE-RISE, FEET-ROCK identical to the DG-150 run.

Not done: the 0.45 mm body position seam at some ballroom figure boundaries (BodyPath) was not looked at.

---- 2026-12-04 ----

## DG-116: joined hands pulled in under 0.2 m with no test

The hold is pulled in on purpose (`HumanRetarget.joinedHands`: when the partners travel apart it comes in toward
whichever shoulder would otherwise straighten its arm, `holdReach` 0.9). So this is bounded, not changed.
`joinedHands` now also returns `pulledIn`, how far the hold came in from its rest place.

Measured on `couples()` (every bundled step alone, 32 frames each, 1600 frames, human rigs): 357 frames pulled
in, 187 of them under 0.2 m out beyond the leader's left shoulder; unpulled holds sit at least 0.236 m out
(tango.salida.cruzada beat 9.29). Every under 0.2 frame is a pulled one. After a pull the reaching arm sits at its
hold reach to 3e-16 of it; no wrist beyond its hold reach (2e-16).

New test `HumanRigTests.joinedHandsComeInOnlyToKeepTheArmsInReach`: every frame under 0.2 m out must be pulled;
after a pull the reaching arm is within 0.02 of its reach (about 9 mm, so the pull goes no further than needed);
no wrist past 1.002 of its reach. The existing 0.06 m floor in joinedHandsMeetPalmToPalm (measured 0.065) still
bounds how close. Falsified, each FAILS then passes restored:
- `holdOut` 0.28 to 0.15 (pulled in for no reason): unexplained frames, e.g. back.corte beat 0 at 0.114 m.
- pull overshoot (`over * 1.5`): slack 0.223 of reach at tango.basic8 beat 6.19.
- no pull at all: pulled 0 and an arm 0.446 past its reach at tango.basic8 beat 6.19.
Rig, retarget and arm raise suites: 37 passed after restore.

---- 2026-12-04 ----

## DG-140 and DG-141: unsourced tuning values against the research

Ruling (agent-notes/research-ballroom.md, DG-140 and DG-141, confidence low): heel lead and toe release at most
about 20 degrees (ordinary gait heel strike about 19); keep -25 heel room on the trailing ball (inside push off);
the 4 degrees per 0.01 beat pitch bound stays a labelled pin (about 870 degrees per second at 130 bpm).

No value changed in this commit: ballroom forward lead and toe release are 15 (inside 20), heel release and heel
room -25 (kept), toe room already 15 (DG-150). Comments now cite the ruling (Footwork, the type header,
roomFadeBeats, the 6 cm and 5 degree grounding scales), and say unsourced where nothing was found: back lead -15,
every Argentine angle (-15, -20, 10), roomFadeBeats 0.5, the 6 cm / 5 degree scales and the 5 to 10 degree toe band.
FeetMotionTests.ballroomGroundingNeverJumps now says its 4 degree and 1.5 cm bounds are pins (comment only).

New test `FootAngleTests.footworkStaysInsideTheGaitRuling(style:)`: toes up asks (forward lead, toe release, toe
room) 0 to 20, heel up asks (back lead, heel release, heel room) 0 to -25, every style. Falsified: ballroom forward
lead 25 and Argentine heel release -30, FAILS (4 issues: ballroom forward lead 25, tango, milonga, vals heel
release -30; the drawn test also failed, 1938 frames over 20); restored, passes.

Out of my paths, still unsourced and untouched (solver files): move aside footGap +1 mm, besideMost 0.02,
besideRate 0.6, besideSlowest 0.4, besideComesIn 0.14, the 4.5 mm move aside acceleration bound, the 4096 entry
plan cache. The 12 degree per 0.1 beat toe rise bound is already labelled unsourced in FeetMotionTests.

Full suite on a work copy of HEAD e3ce3bc plus these edits: 254 tests, 0 failed, 0 skipped, 136 known issues.

---- 2026-12-04 ----

## DG-119 and DG-120: CBM torso timing and pivot timing

DG-119 ruling: keep the body path (f91ef00), drop the 35 percent target, and test that on ballroom movements
turning more than 20 degrees the torso's share of the turn stays within 0.10 of the body floor share at t 0.25
and t 0.5. Measured on the body path itself (`bodyPath`, every ballroom figure alone, both roles): 39 movements,
78 checks, 28 more than 0.10 apart, worst 0.266 (side.step leader movement 3 t 0.5: torso 0.327, body 0.593).
Others: rock.turn leader and follower mv 1 t 0.5 (0.327 / 0.491, 0.327 / 0.561), promenade and walks follower
mv 4 / mv 6 t 0.25 (0.156 / 0.286), back.corte mv 1 t 0.5 (0.333 / 0.530). The ruling's two halves conflict:
f91ef00's agreement is an average, per movement it is off by up to a quarter of the turn. Likely cause: torso
and floor take separate monotone tangents in `bodyPath` (not traced key by key).

So I did not change the body path (the ruling says keep it; changing it is the open decision). New test
`TorsoTurnTimingTests.ballroomTorsoTurnsWithTheBody`: the 0.10 target as a known issue (DG-119), and pins on
the worst (0.266 + 0.03) and the count over 0.10 (28 + 3), both margins unsourced. Falsified: torso on the
staccato foot clock (`smoothstep((u - 0.2) / 0.55)` per key span in `bodyPath`), FAILS the count pin (44 of 78
over 0.10; the worst alone stayed 0.263, so the worst pin by itself would not catch it); restored, passes.

DG-120: the ruling (ballroom turns the foot with the weight shift, no early pivotEnds; Argentine pivotEnds 0.3)
is what `StyleAction.of` already does (CouplePoseSolver.swift, not my file). Nothing to apply. Head angles and
the 0.25 beat snap stay unsourced per the ruling.

## DG-41: pelvis height rate kinks (not done, outside my paths)

Probe, solver pelvis height every 0.01 beat, generated sequences seeds 1 to 7, both roles; worst change of rate in
one 0.01 beat: ballroom 0.268 m per beat (seed 2 follower beat 53.38, rate 0.501 to 0.234), tango 0.220
(seed 4 follower 53.45), milonga 0.134, vals 0.058. The kink comes from the solver's hip height,
`min(pelvisHeight, ankle.y + sqrt(reach^2 - flat^2))` and `levelled` in CouplePoseSolver.solved (around its line
320), which is CouplePoseSolver.swift, excluded from my paths. A soft min there with a test on this probe's
measure is one commit for the solver owner. Not attempted.

## Final run

Clean export of HEAD 8cee50d plus TorsoTurnTimingTests (DerivedData/motion-r9-export): 255 tests, 255 passed,
0 failed, 0 skipped, 137 known issues (136 before plus the new DG-119 one). PELVIS-RANGE, FEET-GROUND-JUMP,
TOE-RISE, KNEE-SWING, EMBRACE unchanged from the per item runs above.
