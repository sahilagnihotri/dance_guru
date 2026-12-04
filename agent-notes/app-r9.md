# app-r9

## 2026-12-04: round 9 app items

- DG-142: `CoupleScene.human(sequence:atBeat:...)` in CoupleView.swift fits, grounds, then takes the embrace from the grounded poses; `update` calls it. Test `HandHoldTests.handTargetsFollowTheGroundedBodies` scans a generated ballroom sequence (advanced, 4 phrases, seed 7) every 0.05 beat with `HumanRig.for(role)` rigs.
  - Measured: largest pelvis raise 0.0829 m at beat 44.2; the hand targets rise up to 0.0829 m with grounding.
  - Falsified: embrace taken from the fitted poses before grounding (the old order) failed 5 expectations (all four hands off, and no hand rose). Restored: HandHoldTests, HumanFigureTests and FigureRenderTests 26 of 26 passed on My Mac.
- DG-137: new `StepIssue.halfTurnWithoutPivot(index:)`: a leader movement whose torso turns half a turn (within 0.5 degree) with his pivot within 0.5 degree of zero. `wrapped(_:)` factored out of `dancedTurn`. A movement past half a turn with no pivot still reads the short way round: the content holds only the end facing, so there is nothing else to read; a declared long way turn is then reported as `turnDiffersFromDanced` (pinned in `turnPastHalfWithoutPivotReadsTheShortWay`, which documents the limit and passes on the old code too).
  - Bundled content: `bundledStepsHaveNoIssues` stays green, so no bundled movement is a no pivot half turn.
  - Falsified: the append replaced by a no-op, `halfTurnWithoutPivotIsReported` failed 2 expectations (both declared directions); restored, StepValidatorTests and BundledStepsTests 37 of 37 passed.
