# app-r9

## 2026-12-04: round 9 app items

- DG-142: `CoupleScene.human(sequence:atBeat:...)` in CoupleView.swift fits, grounds, then takes the embrace from the grounded poses; `update` calls it. Test `HandHoldTests.handTargetsFollowTheGroundedBodies` scans a generated ballroom sequence (advanced, 4 phrases, seed 7) every 0.05 beat with `HumanRig.for(role)` rigs.
  - Measured: largest pelvis raise 0.0829 m at beat 44.2; the hand targets rise up to 0.0829 m with grounding.
  - Falsified: embrace taken from the fitted poses before grounding (the old order) failed 5 expectations (all four hands off, and no hand rose). Restored: HandHoldTests, HumanFigureTests and FigureRenderTests 26 of 26 passed on My Mac.
