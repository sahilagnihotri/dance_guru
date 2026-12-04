# ballroom-figures worker notes

## 2026-12-04 DG-87 sourced distances applied

Measured, not read. Each number below comes from a `swift test` run of the kit package.

- CLOSE_BACK 0.05 to 0.065 m. Source: Garza "right foot 2-3 inches back, so toe of right foot is level with middle
  of left foot" (https://rounddancing.net/dance/articles/guest/garza/tango.html), 0.051 to 0.076 m, and the ANSUR II
  ball to mid foot derivation of 0.071 m (leader) and 0.066 m (follower) in agent-notes/distance-research.md.
- closedFeetFollowTheTangoClose now pins the sourced band, 0.051 to 0.076 m. The research note suggested a lower
  bound of 0.045 m. I chose Garza's own 2 inches (0.051 m) so the test fails on the old 0.05 m value.
  Falsified: regenerated with CLOSE_BACK 0.05 and got 28 issues ("the leader's right is -0.05 ahead of their left"
  on every figure start and end). Restored 0.065 and it passes.
- Hold D: tried the sourced 0.26 to 0.28 m range (thighs touch, Yoshida 2022 and Hilton). The 0.06 m leg
  clearance rule rejects it:
  - D 0.28: back corte 0.059, ORT 0.053, promenade 0.031, rock turn 0.027, side step 0.027, walks 0.031 m.
  - D 0.30: promenade 0.046, rock turn 0.047, side step 0.047, walks 0.046 m. Back corte 0.067, ORT 0.061 pass.
  - D stays 0.32 m. Real partners' thighs touch, so the rule is stricter than the dance. Whether ballroom may
    break it is Sahil's decision (DG-87 stays open for that and a teacher check).
- Leg clearance at CLOSE_BACK 0.065, D 0.32: back corte 0.075, ORT 0.062, pause 0.216, promenade 0.061,
  rock turn 0.062, side step 0.062, walks 0.061 m.
- PP_L kept at (0.17, 0.36): the promenade link already sits at 0.061 m, 1 mm above the rule, so it cannot come
  closer. The source ([W2], hips touch at the point of the V) wants it much closer. Same decision as D.
- WALK kept at 0.30 m, comment now carries the Scientific American and Frontiers bounds. Still unsourced as a number.
- Torso offset (DG-72, about 0.15 m from half a body width) is engine work, not mine. Left for the movement engine.
- Still unsourced: link step 1 and 2 placements, promenade steps 3 and 4 travel, rock turn step sizes, PP_R,
  WALK, stance width 0.12 m.
- Scripts: HOLD and HOLD_CENTRE are now computed from the constants instead of hard coded (byte identical output
  at the old values, checked with diff -r), so a change of CLOSE_BACK or D moves the closed finishes with it.

### Sibling breakage seen (not mine)

The working tree holds a sibling's uncommitted Motion/CouplePoseSolver.swift and new Motion/FootPath.swift.
With them, the whole kit suite gives 192 cases, 189 passed, 3 failed, 0 skipped:
- LegClearanceTests.partnersLegsNeverMeet: ballroom back corte 0.035, ORT 0.005, rock turn 0.022, side step 0.022 m,
  and Argentine figures too (tango.ocho.milonguero 0.048, tango.giro.right 0.056, tango.basic8 0.059 m).
- CouplePoseSolverTests.collectsAtFortyPercent and movingFootPassesTheCollectPointAtSpeed (their own new tests).
My content on the committed engine (git archive HEAD of the package plus my JSON and test, in
DerivedData/iso-ballroom): 191 cases, 191 passed, 0 failed, 0 skipped.
