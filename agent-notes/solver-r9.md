# solver-r9: rock turn step, crosses, collect hairpin, cache key, acceleration probes (DG-149, DG-138, DG-139, DG-156, DG-151)

---- 2026-12-04 ----

## DG-149: rock.turn leader movement 1 takes the clock ease

Ruling (agent-notes/research-ballroom.md, DG-149): keep the start mark; for this movement only allow the clock
ease and a staccato moving fraction up to 0.52; the global bound stays 0.5; do not land the hybrid.

Change: `besidePlan` now shapes two plans, the travel ease (as before) and the clock ease (progress = the foot's
own clock), and takes the clock ease only when the travel ease's peak second difference of the moved foot (192
clock samples, `besidePeakAcceleration`) is more than `besideClockGain` = 3 times the clock ease's.

Probe (DerivedData/solver-r9-dev, ProbeR9Tests.modes, output DerivedData/solver-r9-modes.txt): all 20 moved
movements, travel ease against clock ease, peak second difference over 192 clock samples (x1e6):

| Movement | travel | clock | ratio | whole foot acc travel / clock (mm, 0.01 beat) | moving fraction travel / clock |
|---|---|---|---|---|---|
| rock.turn leader 1 | 1695 | 310 | 5.46 | 3.90 / 0.94 | 0.500 / 0.510 |
| sanguchito leader 8 | 746 | 295 | 2.53 | 0.69 / 0.25 | 0.820 / (Argentine) |
| ocho.cortado follower 0 | 348 | 214 | 1.62 | 0.32 / 0.24 | |
| ochos.forward follower 0 | 300 | 198 | 1.52 | 0.30 / 0.19 | |
| the other 16 | | | 1.00 or under | | |

So a gain of 3 takes the clock ease for rock.turn leader 1 alone, as ruled. A gain of 2 would also take
sanguchito leader 8 (Argentine, not staccato, 0.69 to 0.25 mm); not done, as the ruling names one movement.

Tests:
- FeetMotionTests.ballroomTangoFootMovesSharplyThenHolds: `staccatoAllowed` = rock.turn leader 1 at 0.52, every
  other ballroom movement still 0.5, and the test asks that every allowance names a bundled movement.
- CouplePoseSolverTests.rockTurnFirstStepMovesAsideSmoothly: whole foot second difference for that movement at
  most 1.5 mm per (0.01 beat)^2 (unsourced, between 0.94 and 3.90), and the aside still over 2 cm.

Results on an export of e2bf5e1 plus my three files (DerivedData/solver-r9-a): 247 tests, 0 failed, 0 skipped,
136 known issues. ROCK-TURN-1 0.939 mm, aside 29.6 mm. FEET-STACCATO ballroom max 0.510 (the allowed one),
ASIDE-ACCELERATION worst 2.196 mm (rock.turn leader 2; was 3.956 at rock.turn leader 1), ASIDE-ONSET 0.0001.

Falsified:
- HEAD solver with the new tests: rockTurnFirstStepMovesAsideSmoothly FAILS (3.897 mm); the rest of
  CouplePoseSolverTests and FeetMotionTests pass.
- New solver, `staccatoAllowed` emptied: FeetMotionTests fails with one issue (the 0.510 staccato), 9 known.
- Restored: passes.

## DG-139: the collect point test's hairpin

Probe (DerivedData/solver-r9-dev, ProbeHairpinR9Tests, output DerivedData/solver-r9-hairpin.txt and
solver-r9-hairpin-bundled.txt).

Random paths: the test's draw over seeds 0 to 299 gives 59113 paths; 43 fail the "still moving" check (seeds 9,
11, 15, 18, ...; seed 108 has none). All 43 turn through 179.4 to 180 degrees at the collect point (the mark lies
back along the way the foot came in). Along the curve the foot is not slow there: 0.72 to 1.49 of its mean speed.
The test measured the straight distance across the collect point over 0.004 of the movement, which is near nothing
when the foot turns round. So the failure is the measure, not a slowdown.

Change: the test now samples seeds 1 to 16 (3152 paths, 41 turning 179 degrees or more) and measures those hairpins
along the curve (40 pieces) instead of straight across. 179 is unsourced, under the 179.4 seen.
Falsified on an export of 0873b6d plus the new test (DerivedData/solver-r9-b):
- hairpin measure removed (always straight across): FAILS, seeds 9, 11, 15 (turns 179.8, 180.0, 179.7).
- FootPath mutated to stop at the collect point (smoothstep to rest at knot 1, then out): FAILS on paths of every
  turn (15.7 to 178.8 degrees).
- restored: passes, COLLECT-PATH checked 3152, hairpins 41.

Bundled content: hairpins do occur. Of 436 movements with a collect and over 5 cm of path, 51 turn exactly 180
degrees at the collect point and 34 more turn 120 to 178. The 180 ones are side and box steps where the foot
starts 4 cm outside the collect point, comes in to it, and goes back out along the same line (or the reverse):
milonga.side, tango.side, vals.side mv 2 and 3, milonga.traspie.side mv 0 to 3, milonga.traspie.box mv 3, vals.box
mv 2 and 5, tango.baldosa mv 5, tango.basic8 mv 7, tango.salida.cruzada mv 8, both roles. On those the straight
measure is 0.029 (traspie) to 0.147 (side) of mean speed, so the old test's measure would call them stopped, but
along the curve the foot keeps its speed and reverses on the spot. That reversal at speed is a kink: whole foot
second difference at the reversal 12.47 mm per (0.01 beat)^2 in milonga.traspie.side mv 0 and 1 (beats 0.11, 0.89),
6.33 in milonga.side mv 0 to 3 (solver-r8 PROBE-ACC, unchanged solver for these Argentine movements). A real foot
that reverses must come to rest. Not fixed: making FootPath slow to rest at a reversal changes about 85 bundled
movements and how sharp a turn counts as a reversal is a design choice (turns run continuously from 120 to 180).
Reported as a deferral.

## DG-156: the move aside key no longer needs sideWay

`aroundUsingSide` uses the standing foot's turn at this moment (`sideWay`) only to pick the way round, and only when
the path crosses the 0.06 m ankle ring nearly through its middle (`usesSide`). Probe (DerivedData/solver-r9-dev,
ProbeSideR9Tests, output DerivedData/solver-r9-side.txt), counting every solve where `usesSide` is true:

| Where | solves going round by the side | with a move aside plan |
|---|---|---|
| bundled steps, both roles, every 0.01 beat (89888 poses) | 3601 | 0 |
| 20000 random swings past a standing ankle, neutral, tango and ballroom styles, 39 moments each | 99710 | 0 |

Why (an argument for a still standing foot, not a proof): the way round spans more than 0.9 of a half turn, so it
comes within 9 degrees of the standing foot's own line, 0.06 m ahead of or behind its ankle. The free ankle lies on
the free centreline, so the gap there is at most about 0.01 m (0.014 m behind, past the heel); reaching footGap
0.046 needs over 0.03 m aside, more than besideMost plus the centimetre besideNeeded searches.

Change: when `usesSide`, the solver takes no plan at all (Beside.none) and does not touch the cache; the key loses
`usesSide` and `sideWay`. Poses are unchanged by construction (every such solve already had no plan).

Test `goingRoundTheAnkleTakesNoMoveAside`: 4000 seeded swings along the standing foot's line (within 30 degrees),
0.30 to 0.45 m behind to as far ahead, up to 5 cm aside, feet within 15 degrees of parallel, so both marks are
clear and only the pass is not; 723 go round by the side, 0 get a plan from besidePlan.
Falsified in an export (DerivedData/solver-r9-c):
- besideMost 0.05: FAILS, 26 of 723 get a plan.
- besideMost 0.05 and the ankle gap guard removed: FAILS, 26 of 723.
- A first draft with random headings and yaws passed both mutants (0 of 644): most of its swings had a mark
  inside the standing foot, which besidePlan refuses first. Replaced by the swings above.
- Restored: passes, 0 of 723.

## DG-151: why verify-r6's and solver-r7's foot acceleration figures differ

Probe (DerivedData/solver-r9-probe151.swift) run on an export of 06da62d (the solver verify-r6 measured,
DerivedData/solver-r9-r6-151.txt) and on 0873b6d (DerivedData/solver-r9-dev-151.txt). Both probes take the
largest second difference of an ankle's floor point. They differ in two ways:
- verify-r6 (ProbeR6LookTests.freeFootPaths) samples every movement at 200 steps, so h = beats / 200 (0.005 beat
  for a one beat movement), and divides by (h / 0.01)^2 to report "per (0.01 beat)^2".
- solver-r7 (and PROBE-ACC, and moveAsideEasesInAndOut) samples every 0.01 beat and reports the raw figure.
- verify-r6 takes only the foot that travels further; solver-r7 the larger of both. That made no difference in any
  movement below.

At 06da62d, mm:

| Movement (beats) | raw at 0.01 | verify-r6 (h 0.005, x4) | normalised at 0.001 | at 0.0001 |
|---|---|---|---|---|
| rock.turn leader 2 (1) | 6.83 | 16.19 | 96.87 | 656.07 |
| side.step leader 4 (1) | 6.25 | 16.46 | 60.70 | 447.30 |
| rock.turn follower 3 (1) | 4.28 | 9.40 | 48.41 | 527.24 |
| side.step follower 5 (1) | 4.63 | 8.12 | 27.22 | 528.95 |
| walks leader 0 (2) | 5.43 | 5.43 (h is 0.01) | 29.91 | 213.88 |

Both reproduce exactly (16.19, 16.46, 9.40, 8.12 are verify-r6's; 6.83 is solver-r7's). They differ because
verify-r6 scales by h^2, which holds only for motion whose speed changes smoothly. The 06da62d move aside stepped
the speed at its ends, and there the second difference falls only as h, so the scaled figure grows without
bound as h shrinks (6.83 at 0.01 becomes 656 at 0.0001). For a two beat movement verify-r6's h is 0.01 and the two
agree exactly (walks leader 0, 5.43).

Which is right: solver-r7's, for comparing against the tests, since it is the measure the bounds are written in (a
fixed 0.01 beat frame). verify-r6's figure is not a property of the motion: it depends on the sampling step and on
the movement's length, so one beat and two beat movements are not comparable in it. Neither is an acceleration
where the speed steps; there the true acceleration is unbounded.

Side finding: at 0873b6d the scaled figure still grows as h shrinks (rock.turn leader 2: 2.27 raw at 0.01, 2.77
at h 0.005, 13.24 at 0.001, 151.37 at 0.0001; walks leader 0 the same as at 06da62d, 213.88), so the foot's speed
still steps somewhere in those movements even though the move aside is now eased. Not traced; likely candidates
are the corners where `around` joins its arc to the path and the straight chords FootPath moves along between its
24 samples per segment. walks leader 0 at beat 0.730: the raw second difference at h 0.0001 (0.0214 mm) is a speed
step of about 0.21 m per beat. Reported as a deferral.
