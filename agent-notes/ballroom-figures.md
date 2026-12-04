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

## 2026-12-04 DG-100: rock turn closed finish, a real side step and a visible close

Source: de Boer, http://dance.djurredeboer.nl/standard/tango/rock_turn.html. Man 5 "RF back", 6 "LF to side &
slightly fwd", 7 "RF closes to LF, slightly behind"; lady 5 "LF fwd", 6 "RF to side & slightly back", 7 "LF
closes to RF, slightly in front"; "Steps 5-7 are known as a Closed Finish". Turn "1/4 between 5-6, body turns
less". No distances in the chart; the 0.15 m close is the DG-100 brief's visibility floor, not a dance fact.

- Before: man step 6 landed 0.10 m left of the right foot, so the close moved his right 0.049 m (invisible).
- Now: man step 6 lands 0.28 m left and 0.03 m forward of the right; the close moves his right 0.16 m.
- The constraint that shapes it: her right on step 6 must pair in the hold's new facing (the validator checks
  the closed end shape, and a -50 pair_a on step 6 failed bundledStepsHaveNoIssues with endShapeDiffers for the
  follower). With only step 6 widened her right travelled 0.71 m on one quick. Measured sweeps (python over the
  generated JSON) then set:
  - leader step 5 lands 0.04 m behind his left (was 0.14): still a 0.41 m step back from where the right stood;
  - follower step 4 pair_a -55 (was -75): her right moves 0.05 to the side and 0.14 ahead, still a small step
    forward;
  - follower step 5 pair_a -50 (was -80): her left moves 0.11 to the side and 0.43 ahead.
  Result: her step 6 travels 0.56 m (0.56 side, 0.10 back: "to side & slightly back"), her feet are 0.54 m apart
  after it, and her close travels 0.40 m (was 0.51 with the -80 frame, which also put her right thigh 0.047 m
  from his left shin, failing leg clearance).
- New test rockTurnClosedFinishIsASideStepAndAVisibleClose. On the old JSON it failed 4 times: step 6 landing
  side -0.0997 and -0.100, close 0.0494 and 0.0492 m. Passes now in both figures.
- Isolated full suite (HEAD 286f49c plus my files): 194 cases, 194 passed, 0 failed, 0 skipped.
  LEG-CLEARANCE rock.turn 0.062 m, side.step 0.062 m.
- Shared tree: 196 cases, 194 passed, 2 failed, 0 skipped, both against the sibling's uncommitted Motion work.
  partnersLegsNeverMeet: ORT 0.055, tango.basic8 0.060, tango.cruzada 0.052, tango.sanguchito 0.057 (not mine
  apart from the ORT, which passes at 0.062 on the committed solver). collectsAtFortyPercent: rock.turn leader
  0.41 / follower 0.44 travel and the same in side.step fail under the sibling's FootPath solver, where they pass
  on the committed one. Before DG-100 that shared failure was only the ORT follower (0.34). Whoever lands
  FootPath should rerun it against the new rock turn step 5 and 6.
- Open: her close is 0.40 m on a slow, long for a close. Narrowing it further means pairing her step 5 still
  nearer the new facing, which turns her "LF fwd" into a diagonal. Needs a teacher's eye.

## 2026-12-04 DG-99 CBMP and the net turn pinned in tests

Sources (quoted words):
- de Boer walk_LF and progressive_link step 1: "LF fwd in CBMP" / lady "RF back in CBMP".
- de Boer closed_promenade step 2: "RF fwd & across in CBMP" / "LF fwd & across in CBMP".
- de Boer side_step steps 1 and 3: "LF fwd in CBMP" / "RF back in CBMP", "1/8 to L gradually over 1-3".
- Rock turn step 5: de Boer says "RF back". Dance Central (https://www.dancecentral.info/ballroom/international-style/tango/rock-turn/)
  says "RF back in CBMP" and the lady's "LF fwd in CBMP".

New tests in BallroomFigureTests.swift:
- cbmpStepsLandOnOrAcrossTheStandingFootsLine. It covers walks 0, 2 and 5, promenade 0 and 3, side.step 0 and 2,
  and rock.turn 0, so 16 role steps. The moving foot must land on or across the standing foot's line, measured
  in the standing foot's angle, with 0.01 m of tolerance.
- everyFigureDeclaresTheTurnItMakes. The declared netTurn must match the turn each standing foot and each foot
  actually makes, start to end, for both roles. The figures turn walks 0, promenade 0, side.step 45, rock.turn 0,
  back.corte 135, ORT 270 and pause 0.

Falsification:
- The first version of the CBMP test used the weighted foot as the standing foot, so it compared the moving foot
  with itself and passed on the old JSON. Fixed to `moving.other`.
- On the old JSON the fixed test failed 16 times, giving the short of the line distance for leader and follower:
  - walks 0: 0.027 and 0.145
  - walks 2: 0.10 and 0.10
  - promenade 0: 0.10 and 0.10
  - side.step 0: 0.049 and 0.131
  - side.step 2: 0.079 and 0.161
  - rock.turn 0: 0.12 and 0.12
- The net turn test was falsified in the isolated copy by changing side.step ends_turned_by from 45 to 405,
  which the validator's modulo check alone does not catch as a figure fact. Both
  everyFigureDeclaresTheTurnItMakes and sideStepTurnsAnEighthLeftAndTheRockTurnFollowsInThatFrame failed, giving 405 against 45. The copy
  was then resynced.

Script changes:
- Couple.pa records the frame the follower was last paired in, and about_centre measures from it. A step that
  keeps pair_a=c.pa leaves her offset alone, so both partners can be in CBMP on the same step. When a step turns
  the hold by an angle θ, she moves relative to him by a chord of about 0.326 x 2 sin(θ/2).
- Walks: the LF walk lands on the right foot's line, keeping the pair frame. On the RF walk the hold turns half
  the eighth (22.5), and link step 2 turns the rest. With the whole eighth on the RF walk she travelled 0.65 m
  on the walk and 0.52 m on the link.
- Link step 1 now goes 0.13 m forward, up from 0.10. From closed feet it moves 0.12 m across onto the line, and
  the travel cue rule needs along > |side|.
- Side step:
  - Steps 1 and 3 turn the hold 15 degrees about the couple's centre with the leader's left placed 0.04 m across,
    which lands it 0.08 m across his line. Her right lands on her line (0.000).
  - Step 2 now goes 0.18 m to the side, down from 0.23. At 0.23, step 3 moved more to the side than forward
    (0.27 against 0.20), which failed the cue rule.
  - Her step 2 is 0.14 m to her side, and her stance there is 0.14 m.
  - Rejected: the step 1 hold lock, where step 3 failed the cue at a 0.20 width, and turning the hold 0 to 45 on
    step 2, which squeezed her stance to 0.03 to 0.11 m.
- Walk to the rock turn: the RF walk goes straight along the line.

Measured cue and leg clearance:
- The Python mirror of travelCuesMoveTheFootThatWay printed no failures.
- Leg clearance minimums:
  - side.step 0.062 m at beat 1.00 (leader left shin to follower left shin)
  - walks 0.074 m
  - promenade 0.061 m
  - rock.turn 0.062 m

Suites, whole kit:
- Isolated copy at HEAD 4bb7f18 plus this change: 202 cases, 202 passed, 0 failed, 0 skipped.
- Shared tree: 202 cases, 202 passed, 0 failed, 0 skipped. The FootPath collect and leg failures that siblings
  saw earlier do not reproduce at 4bb7f18.

Deferred:
- Rock turn step 5 in CBMP is not pinned. Turning the hold back to put her LF fwd in CBMP made her step 6 travel
  0.75 to 0.84 m and her step 5 0.61 to 0.71 m. Before DG-99 his RF lands 0.12 m short of the line and her LF
  0.094 m short. de Boer does not say CBMP there, and Dance Central does.
