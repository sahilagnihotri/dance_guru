# shod-r13 notes (DG-69, the shod body failures)

## 2026-12-08 Which failures are body side

Probe: `DerivedData/shod-r13-1` = HEAD 49d9556 + `DerivedData/main-r13a.diff` + `DerivedData/body-r13-shod.patch`.
Kit: 310 tests in 45 suites, 11 failing tests (340 issues, 94 known), 0 skipped:

- Probe's own (assume bare default rigs): FootShapeHeelTests.heelsBendTheKneesBySource, refitStandsTheAnklesInTheShoes.
- Content (her hip about 4.7 cm higher, R6): LegClearanceTests.partnersLegsNeverMeet, FeetMotionTests.ballroomTangoHoldsItsLevel,
  ClearanceMarginTests (exemptFiguresHoldTheirMeasuredGap, everyFigureClearsTheMarginOrIsExempt, figureKeepsRoomForTheFootPathChange).
- Hold (main's DG-175 diff in the probe, arms not legs): HumanRigTests.joinedHandsMeetPalmToPalm (sanguchito beat 8.13 at 1.0020
  of the way, bound 1), SacadaFamilyTests.holdSitsBetweenThemOnTheOpenSide sanguchito (1.0020; its DG-178 known issue not recorded).
  Not mine; reported to main.
- Body: PoseDetailFootTests.groundedFeetStayOnTheFloorAndClearThePartner and PoseDetailFootTests.backStepsLandOnTheBallThenLowerTheHeel
  (its ballroom row only, see below).

### groundedFeetStayOnTheFloorAndClearThePartner: the test's foot did not wear the shoe

Ball slide 0.0273 m (limit 0.002) at ballroom.tango.side.step follower beat 11.05 right; lowest contact 0.0123 m.
The test's `contact` helper put the heel and ball `ankleHeight` below the bare ankle and ignored the shoe's rest pitch
and sole, while grounding rolls the foot about the shoe's own ball (`FootShape.contacts`). The bare ball point sits
about 6 cm from the shoe's ball under a 22.3 degree rest pitch, so any roll swings it. Helper now turns
`foot.contacts` by the pitch (the same formula FootShapeHeelTests.points uses); barefoot it is the same expression.
Shod after: slide 5.4e-16 m, lowest contact 0.0 (every contact on the floor), released 3261, kept 1.039.

### backStepsLandOnTheBallThenLowerTheHeel: two causes

Five rows shod. Probe (ShodProbeTests, export only) per row, solo grounding and couple:

| row | solo drawn | flat leg margin shod / bare | full pitch margin shod / bare |
|---|---|---|---|
| tango.basic8 F right beat 10 | -15.00 | 0.0012 / 0.0138 | -0.0139 / -0.0015 |
| tango.salida.cruzada F right beat 10 | -15.00 | 0.0012 / 0.0138 | -0.0139 / -0.0015 |
| tango.giro.left F right beat 2 | -15.00 | 0.0052 / 0.0216 | -0.0287 / -0.0168 |
| tango.giro.left F right beat 6 | -15.00 | 0.0046 / 0.0210 | -0.0291 / -0.0172 |

(margins over the 0.06 floor; pairs his left shin to her left shin, his left shin to her right thigh.)
Alone each leg reaches the full -15 (the reach cap is not what takes it). The couple grounding scales both
dancers' pitches down until the legs clear: shod her flat legs already sit 1.2 to 5.2 mm over the floor (13.8 to
21.6 bare) because she stands taller, so the release is cut to -0.56 to -2.09. This is the same partner spacing
as LegClearanceTests' content rows: CONTENT (R6: floor plans accommodate a taller follower), not body.

ballroom.tango.open.reverse.turn F right beat 0 (landing -15, drawn 5.28 off flat after landing, bound 5): BODY.
The heel room (DG-117) lifts a standing heel toward `PoseDetail.standingHeight`, which was the straight-kneed level,
while refit stands shod hips lower by the Titchenal knee bend. So the sourced bend's drop read as a leg falling short:
her right hip 12.4 mm short of the level at beat 1.3 shod against 10.3 bare, and the room lifted her heel to -9.34 at
beat 1.4 (bare -8.97). Fix: `standingHeight` bends the knees `HumanRig.kneeBend(heel:)` more, as refit does; barefoot
it returns the same expression. After: short 8.1 mm at 1.3, drawn -7.66 at 1.4, row passes.

## 2026-12-08 Landed

- 9dd6b50 PoseDetailFootTests contact helper on the shoe (test only).
- d68c5e6 PoseDetail.standingHeight with the Titchenal knee bend, tests
  FootShapeHeelTests.standingLevelIsRefitsStandingHipInHeels and heelRoomLeavesALegThatReachesTheShodLevel. Both build
  shod rigs explicitly, so they run in the bare kit.

Falsified:
- Helper: old helper back in the shod export, groundedFeetStayOnTheFloorAndClearThePartner fails (slide 0.0273 m,
  lowest contact 0.0123); restored, passes (slide 5.4e-16, lowest 0.0).
- Standing level: HEAD's standingHeight back in a bare export, both new tests fail: levels 0.8 to 4.4 mm over refit's
  standing hip for the four shod rows (follower 7.5 cm 0.98781 against 0.98351), a reaching leg lifted -1.75 deg
  (her) and -0.30 (him); bare rows still equal. Restored, both pass (levels equal to 1e-16, reaching 0.0, 1 cm short
  -4.17 deg).

Gates:
- Bare: HEAD 49d9556 + main's tree diff of 2026-12-08 04:57 (DG-175 work, R5) + these files: kit 312 tests,
  0 failed, 0 skipped, 93 known issues. Bare the change is bit-identical (kneeBend(0) is 0, guard returns the old
  expression; the helper is the same formula).
- Shod (probe + both fixes): 314 tests, 10 failing tests (was 11 with the hold pair; minus groundedFeet). Left:
  probe's own 2; content LegClearance, 3 ClearanceMargin, ballroomTangoHoldsItsLevel; backSteps on the 4 Argentine
  rows (content, partner spacing, above); the DG-175 hold pair (main's, sanguchito 1.0020 between shoulders).
- ballroomTangoHoldsItsLevel shod rows fall 4 to 5 mm with the fix: five.step 0.079 to 0.075 (pin 0.062), side.step
  0.070 to 0.065 (0.060), rock.turn 0.069 to 0.065 (0.059), ORT 0.062 to 0.058 (0.042), back.corte 0.029 to 0.025
  (0.017), promenade 0.043 to 0.039 (0.038, now inside pin + 0.003). The rest stays content (R6).

No sourced body fix exists for the 4 Argentine back step rows: the release is cut by the 0.06 partner floor (an app
rule) because her taller legs sit nearer his; R6 forbids bending her knees further to hide it. They need content
spacing (her marks for a taller follower) under DG-69; flagged to main for its TODO line.

## 2026-12-08 Gate on HEAD, shod revert (main's ruling)

- Bare: export of HEAD e88cc1b (38039a3 DG-175 plus my three commits only): kit 313 tests, 0 failed, 0 skipped,
  92 known issues.
- d68c5e6 falsified shod as well: HEAD's PoseDetail.swift of 38039a3 in the shod export, the back step test lists the
  ORT row again (drawn 5.28 off flat) next to the 4 content rows, and both new tests fail; restored, only the 4
  content rows remain and both new tests pass.
- 9dd6b50 loosens no bound: floor -0.002, slide 0.002, released > 50, pitched > 500, kept 0.9, loss -1e-4 all unchanged.
  It is stricter shod: the old helper put every shod contact 1.2 cm or more above the floor, so the floor check
  could not see a sinking shoe; now the lowest contact reads 0.0.

### Content rows for DG-69 (no body fix; measured on the shod probe)

Back step test, follower right foot, asked -15 deg heel up on landing (need at least 5). Alone each leg reaches the
full -15 (shod leg at 0.817 to 0.917 of its length after the roll). The couple grounding scales the pitch until the
legs clear the 0.06 floor (unsourced app rule):

| row | drawn landing | flat margin shod / bare | full -15 margin shod / bare | closest pair |
|---|---|---|---|---|
| tango.basic8 beat 10 | -0.56 | 0.0012 / 0.0138 | -0.0139 / -0.0015 | his left shin, her left shin |
| tango.salida.cruzada beat 10 | -0.56 | 0.0012 / 0.0138 | -0.0139 / -0.0015 | his left shin, her left shin |
| tango.giro.left beat 2 | -2.09 | 0.0052 / 0.0216 | -0.0287 / -0.0168 | his left shin, her right thigh |
| tango.giro.left beat 6 | -1.85 | 0.0046 / 0.0210 | -0.0291 / -0.0172 | his left shin, her right thigh |

Margins are metres over 0.06. Shod her hip stands 4.2 to 4.4 cm higher at these frames (0.9394 against 0.8972 at
basic8 beat 10), which brings her legs 12 to 16 mm nearer his. To land on the ball here, her marks need about 1.4 to
2.9 cm more room from his left leg at these beats (the full-pitch shortfall shod), or the figures accept a flat back
step in heels.
