
## 2026-12-04 validator: DG-102

- StepValidator now flags `turnNotMultipleOf45(declared)` and `turnDiffersFromDanced(declared, danced)`.
- Danced turn is the leader's accumulated torso change from start through each movement, each change taken the shorter way round, counterclockwise positive. A movement turning exactly 180 is ambiguous, so the direction check is skipped (dancedTurn returns nil).
- First run measured: three bundled figures dance a whole circle (danced +360, -360, +360) and declare 0. A strict equality check failed bundledStepsHaveNoIssues on them, so declared 0 with a danced multiple of 360 is accepted (the figure ends in its own start shape).
- Old test accepted -270 for a real +90 (modulo 360); it now expects turnDiffersFromDanced(-270, 90).
- Falsified: disabled both new checks, ran StepValidatorTests: failures in threeQuarterTurnDirectionIsChecked (-90 and 630 not flagged), declaredTurnEndsInStartShapeTurned (-270), turnMustBeMultipleOf45 (100), wronglyDeclaredTurnFails, undeclaredTurnStillFails (7 issues). Restored: passes.
- Kit suite with --skip LoopCarryTests: 188 tests in 22 suites passed, 0 failed, 0 skipped. LoopCarryTests (untracked sibling work, Playback/LoopCarry.swift) fails on ballroom.tango.back.corte and open.reverse.turn gaps; not mine, not touched.
- Limit: a figure whose single movement turns the torso by more than 180 would be misread; none bundled.
