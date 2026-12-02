# steps-b agent notes

## 2026-12-03 round 3: leg clearance floor plans (DG-42)

Tooling. `LegClearanceTests.perStep()` now names the closest bone pair at the worst frame, e.g.
`LEG-CLEARANCE tango.rebote 0.001 m at beat 2.85, leader left thigh to follower right thigh`. A per frame trace
prints hips, knees and feet of both partners for every frame closer than 0.1 m: write a step id into
`Packages/DanceGuruKit/.build/LEG_TRACE` (ignored by git) or set `LEG_TRACE`, then run
`swift test --package-path Packages/DanceGuruKit --filter LegClearanceTests/partnersLegsNeverMeet`. Empty the file
afterwards. An env prefix on the command breaks the sandbox exclusion, so use the file. In the trace, z is minus
the floor y.

Baseline measured at 4cd8f1b (whole library): plain in line walking sits at 0.060 to 0.072 m (rock, side, the
lesson walk all at 0.060). Known issues: basic8 0.005 m at 11.95 (leader left shin to follower left shin),
crosswalk 0.005 m at 10.00 (leader right shin to follower left shin), rebote 0.001 m at 2.85 (leader left thigh to
follower right thigh), giro.left 0.034 m at 5.15 (leader right shin to follower left shin), vals.turn 0.030 m at
2.65 (leader right thigh to follower left thigh).

### tango.rebote: fixed
Cause, from the trace: the rebound left each dancer with feet 0.45 m apart (forward 0.30 then rebound 0.15 past
the start). The solver drops the pelvis to reach a wide stance (leader 0.87 m, follower 0.84 m against 0.96 and 0.94
standing), both knees bend forward toward the partner by about 0.2 m, and at beats 2.85 to 3.00 the leader's left
knee (floor y 0.08) and the follower's right knee (floor y 0.02) sit in the same x = -0.13 track. The foot marks
themselves stay 0.35 m apart, as in standing.
Measured variants (min clearance of the step): forward 0.30, rebound 0.10 past start: 0.040 m at 2.90. Forward
0.30, rebound 0.05: 0.060 m (the close at 3.50). Forward 0.25, rebound 0.10: 0.060 m at 3.50, the rebound phase
itself at least 0.090 m (beat 2.30). Chosen: forward 0.25, rebound 0.10 behind the start, so the stance is one
0.35 m stride and the step still travels back. Teaching note updated with the figures.
Rule of thumb from this: a stance longer than about 0.36 m with both partners facing in one track puts the knees
together.
New test `StepTechniqueTests.reboteIsForwardReboundClose` pins the figure (2, 1, 1 beats, forward then rebound past
the start, stride no longer than 0.36 m, close collected).
Falsified: with the HEAD rebote JSON restored and rebote off the known list, `partnersLegsNeverMeet` fails
(0.001 m at 2.85) and `reboteIsForwardReboundClose` fails (stance 0.45). Fixed data restored: both pass.
Whole package: 140 tests passed, 0 skipped, 4 known issues (basic8, crosswalk, giro.left, vals.turn).
