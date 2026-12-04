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
