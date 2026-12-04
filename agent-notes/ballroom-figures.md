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

## 2026-12-04 DG-97 walks curve an eighth left, link turns back into promenade

- Sources fetched today: de Boer LF walk (http://dance.djurredeboer.nl/standard/tango/walk_LF.html) "Facing LOD",
  "1/8 to L before step 1", "Over consecutive LF and RF Walks, more or less gradual turn may be made". Dance
  Central progressive link (https://www.dancecentral.info/ballroom/international-style/tango/progressive-link/):
  step 1 "DW", "No Turn"; step 2 "Facing DW", "1/4 to R"; "Walks naturally curve to left", so a link after two
  walks begun DW starts with the man's feet along LOD. Dance Central's "1/4 to R" on step 2 reads as body turn
  into PP; his feet go from LOD to DW, an eighth. I did not find a source that states the feet turn as a number.
- Authored: the walks face 22.5 then 45 (half the eighth on each), link 1 keeps 45, link 2 faces 0 in PP. The
  closed promenade figure stays byte identical (link now authored in the couple's frame, checked with diff -r).
- The curve pivots about the couple's centre, not the leader: pivoting about his foot threw the follower's first
  back walk 0.20 m to her side for 0.18 m back (travelCuesMoveTheFootThatWay caught it).
- Travel per step, walks figure, old to new (m): walk 1 leader 0.235 to 0.18, follower 0.235 to 0.226; walk 2
  0.60 to 0.546 and 0.60 to 0.694; link 2 follower 0.199 to 0.392; promenade step 1 follower 0.222 to 0.358.
- New test walksCurveAnEighthLeftAndTheLinkTurnsBackIntoPromenade. Falsified: on the old JSON it failed with
  leader [0,0,0,0,0,0,0,0] and follower [180,180,180,90,...]; passes after.
- Kit suite on the committed engine plus my content: 192 cases, 192 passed, 0 failed, 0 skipped. In the shared
  tree the sibling's uncommitted CouplePoseSolver work gives 194 cases, 189 passed, 5 failed (leg clearance across
  ballroom and Argentine figures, their own collect tests, and my two before the pivot fix). Walks leg clearance
  on the committed engine: 0.062 m (was 0.061 m).

## 2026-12-04 DG-98: progressive side step turns an eighth left, rock turn in the turned frame

Source: de Boer, http://dance.djurredeboer.nl/standard/tango/side_step.html. Man step 1 "LF fwd in CBMP", facing
"between DW and LOD"; step 2 "RF to side & slightly back"; step 3 "LF fwd in CBMP", "Facing LOD"; "1/8 to L
gradually over 1-3". At a corner it ends "Facing DW of new LOD" and a Rock Turn may follow.

- Side step leader facings 15, 30, 45 (the eighth spread evenly; the even split is my choice, the chart only
  says "gradually"). Each foot lands at the same offset from the standing foot, in the step's own frame, as the
  unturned figure had: step 1 (-0.09, 0.315), step 2 (0.23, -0.05), step 3 (-0.12, 0.30). The hold turns about the
  couple's centre (about_centre, shared with the DG-97 walks).
- rock_turn(c, base): every angle and offset measured from base. The rock turn figure uses base 0 and its JSON
  values are unchanged (only 45 became 45.0 in the file). side.step uses base 45 and declares ends_turned_by 45.
- Bug caught by the test: the rock turn's close had no angle, so it defaulted to 0 and the side step's last step
  faced 0 instead of 45. Fixed with a=base.
- New test sideStepTurnsAnEighthLeftAndTheRockTurnFollowsInThatFrame. It failed on the old JSON with facings
  [0, 0, 0], rock turn [-22.5 ... 0] and netTurn 0, and passes now. rockTurnGoesAQuarterRightAndBack and
  rockTurnStepsTakeTheShapeTheChartGives now measure from rockTurnBase; both failed on the old side step JSON.
- Isolated full suite (HEAD 0045380 plus my files): 193 cases, 193 passed, 0 failed, 0 skipped.
  LEG-CLEARANCE side.step 0.061 m (was 0.062), rock.turn 0.062 m.
- Shared tree: 195 cases, 193 passed, 2 failed, 0 skipped. Both from the sibling's uncommitted Motion work
  (FootPath.swift, CouplePoseSolver.swift): partnersLegsNeverMeet fails on walks 0.006 m, ORT 0.023, back corte
  0.045, and also on milonga.traspie.box, milonga.traspie.side and tango.baldosa, which I do not touch;
  collectsAtFortyPercent fails on the ORT follower travel 0.34.
