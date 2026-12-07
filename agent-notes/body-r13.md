# body-r13 notes

## 2026-12-07

### DG-175 probe (export only, nothing committed)

HEAD 0d350cb with HumanRetarget.shoulders returning skeletonShoulders: kit 306 tests, 5 fail, 92 known
issues (the same 5 as round 12: holdStaysOutBeyondHisShoulder parada and sacada, joinedHandsMeetPalmToPalm
0.023, embraceReachesFromTheGivenShoulders 0.052, backArmsWrapRoundThePartner, leanCarriesTheShouldersForward).
R9 reading measured on HEAD content, 1696 frames of couples(), P the middle of the two palm middles:
along the flat line from his left shoulder to her right one, Argentine t 0.0066 to 0.965 (ballroom walks
-0.024, five.step 0.03: the ballroom hold has its own sourced placement); at least 0.18 m to his left of the
line between the hip middles; shallowest 0.994 of a chest ellipse (her own, tango.sanguchito beat 4.97);
palms 0.071 to 0.096 m above her right shoulder. The parada frame at 0.023 beyond his shoulder passes every
part of the reading. A "between" measured along the hip middles instead is useless (-0.73 to 1.41: the hips
travel apart in a step). Reading sent to main for agreement with content-r13.

### DG-69 heels, kit side (R6)

- `HumanRig.shoeSole` 0.003 (latindanceshoes.com.au suede 2 to 3 mm; Very Fine 3 mm bottom sole), was 0.01
  unsourced. `HumanRig.leaderHeel` 0.025 (salsanueva 2 to 3 cm; Regina, Very Fine 2.5 cm).
- `HumanRig.kneeBend(heel:)`: Titchenal 2015 midstance, +1.06 deg at 3.8 cm, +3.92 at 8.3 cm, straight lines
  between, held past. Sandal 7.5 cm: 3.41 deg; court 6.4 cm: 2.71; his 2.5 cm: 0.70.
- `refit` bends each knee by it after the levelling (each hip down by its own leg's extra bend, iterated
  for the hips' spread). First tries bent before the levelling or with the spread fixed came 0.7 deg short:
  near straight legs move 0.5 deg for 0.2 mm of flat distance.
- Measured (heelsBendTheKneesBySource, 448 legs of tango.walk, ochos.forward, ballroom walks): bend within
  1.2e-5 deg of the source; hips down 0.4 to 7.0 mm; shod still at least 1.7 cm over barefoot.
- `HumanRig.legs`; my tests and CoupleView ground on `rig.legs` (rig.foot) instead of a bare FootShape;
  FeetMotionTests, PoseDetailFootTests, HumanRigTests read `standHeight` where they read `ankleHeight`. No
  change bare. FootAngleTests (not mine) and OwnFeetClearanceTests (solver-r13) still build a bare FootShape:
  they need the same change before anything wears shoes.
- Falsified: refit's bend forced to 0 in the export: heelsBendTheKneesBySource fails every leg (0.0 more
  against 3.41 and 0.70); restored, passes.
- Gates on a clean export of 0d350cb plus these files: kit 307 of 307, 0 failed, 0 skipped, 92 known
  issues; app DanceGuruTests 286 of 286 in 40 suites (slot body-r13).

### DG-69 shod probe (export only: her sandal 7.5 cm and his 2.5 cm heel as the default rigs, every test's legs on rig.legs, own feet volume pitched by the rest pitch)

Kit 307 tests, failing tests (two are the probe's own: heelsBendTheKneesBySource and refitStandsTheAnklesInTheShoes
assume bare default rigs):
- Content (positions must accommodate a taller follower; she stands about 4.7 cm higher at the hip):
  - LegClearanceTests.partnersLegsNeverMeet (floor 0.06): tango.giro.left 0.059 (beat 6.85, his left shin to her
    right thigh), tango.giro.right 0.050 (beat 6.75, his left thigh to her right thigh), tango.ocho.cortado 0.058
    (beat 4.05, left shins).
  - ClearanceMarginTests: exempt pins giro.right 0.0505 against 0.0662, ocho.cortado 0.0576 against 0.0612;
    under the 0.072 margin basic8 0.0609, giro.left 0.0586, salida.cruzada 0.0609, sanguchito 0.0710 (also
    figureKeepsRoomForTheFootPathChange sanguchito 0.071 at beat 6.5).
  - ballroomTangoHoldsItsLevel follower rows over their pins: five.step 0.079 (0.062), side.step 0.070 (0.060),
    rock.turn 0.069 (0.059), ORT 0.062 (0.042), promenade 0.043 (0.038), back.corte 0.029 (0.017). Her legs
    reach short of the bare floor plan's strides from a higher hip; per R6 her knees are not bent further to
    hide it, so the strides or her marks must suit her shod height (content), or the pins rise with a ruling.
- Body (grounding in heels, mine):
  - PoseDetailFootTests.backStepsLandOnTheBallThenLowerTheHeel: her back steps land nearly flat because the
    reach cap takes the heel release away: basic8 and salida.cruzada beat 10 at -0.56 deg, giro.left beats 2
    and 6 at -2.09 and -1.85 (need at least 5 heel up); ORT beat 0 asked -15, drawn 5.3 off flat.
  - groundedFeetStayOnTheFloorAndClearThePartner: a released ball slides 0.027 m (limit 0.002), side.step
    follower beat 11.05 right foot.
- Solver (own feet, solver-r13's routes; 2 to 4 mm): OwnFeetClearance new rows five.step F1 0.002, ocho.cortado
  F0 0.004, ochos.forward F0 0.004, sacada F1 0.003 into the standing foot.

### 2026-12-07 R5 / DG-96 outside partner frame (in the tree, waiting for a ruling)

HumanRetarget.closedPositionUpperBody turns only her chest (torsoYaw), ballroom tango, not the open embrace;
SequenceEmbrace blends it with the hold; the app calls it in CoupleScene.human after grounding. Two readings
of "upper bodies facing each other" measured on OutsideReverseTurnHoldTests' fixture (64 frames) and the
bundled ballroom figures (ballroomHoldIsTheBallroomFrame, 256 frames):
- (A) chests square (her yaw opposite his, turned right only): fixture turns up to 20.5 deg, 7 frames still
  miss reach by over 1 cm (9 with no turn), beats 3.30 to 4.06; bundled figures turn up to 23.5 deg (ORT 5.4,
  back.corte, rock.turn end), knuckles worst 0.059 past her spine (bound 0.06). Hold test passes.
- (B) her chest pointed at his middle with the 0.06 m floor plan side offset (unsourced): fixture all reach,
  turns up to 41 deg; bundled walks turn 45 deg because the solver keeps the hips' world offset fixed while
  both chests rotate. Hold test passes.
- Both leave for the bundling (known issue DG-96): his left hand under his shoulder 7 or 8 frames (beats 3.3
  to 4.2) and the joined palms over 0.22 m above her shoulder in 18 frames (up to 0.336): her shoulder drops up
  to 0.23 m below his as she steps outside.
- Recommended (A); the tree holds (A).

### 2026-12-07 R8 skirt, hem and waist

Skirt.hemBelowKnee 0.08 to 0.19 (Parla 70 cm on ANSUR II female means, 0.169 m, times 1.118). waistRadius 0.15
kept, now cited (861 mm, 0.153 scaled). hemRadius 0.30 and clearance stay unsourced. hemHangsLevelBelowTheKnees
now holds the hem 0.13 to 0.25 m below the knee (the sourced range scaled). Slit waits for main's ruling.

### 2026-12-07 R8 skirt landed (cb5852a), FootAngleTests on rig.legs (0cc4b4d)

- Slit per main's ruling (a): right side seam (Skirt.slitAngle pi), 0.375 m from the hem (Korfiati 35 to 40 cm,
  Tango With Love 14 in on the right side). Each ring in the slit opens over the run of directions round her
  right half where her right thigh or shin would push the cloth (within clearance at the ring radius), joined
  with the seam and never narrower than the ring above; the cloth over the opening gathers at its two edges.
  Every ring's first and last vertex sit on the seam, and that column is never drawn.
- Kit: tango.parada beat 4 (her right ankle 0.37 m ahead of the left) right thigh 0.486 bare below the slit top,
  left 0.050; library most 0.541 (tango.giro.right beat 6). Gate 0.25. Standing (tango.pause 0) 0 and 0, no ring
  open. Sewn shut (slit: false) 0.
- App: FigureRenderTests.slitShowsHerRightThighInAStride, parada beat 4 front view, band rows 0.70 to 0.85 and
  picture columns 0.5 to 1 (her right leg): slit dress covered 0.577 (so 42 percent bare), classic 0.999. Gates
  slit < 0.8, classic > 0.95. dressCoversWhatItsCutSays now asks every dress to cover her right thigh standing
  (slit 0.994).
- Falsified: opening forced nil, kit stride and app stride gates fail; opening forced open standing, kit standing
  and app dressCoversWhatItsCutSays fail. Hem 0.08 fails the new hem range (0.086 below the knee).
- Gates on HEAD dcc674e plus these files: kit 309 tests, 0 failed, 0 skipped; app 286 of 286 in 40 suites.
- For the screen check (DG-154): the stride render shows a thin light line down the closed part of the seam,
  probably the gathered faces' inside; the hem now falls near the ankle in deep knee bends (parada).
- Hem radius 0.30 and clearance 0.012 remain unsourced.
- FootAngleTests: bare default rigs give the same legs, so the change cannot be falsified until a rig is shod.

### Shod probe recipe (for anyone to rerun; current at 2026-12-07)

Only the two default rigs change, in one file: Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/HumanRig.swift,
`HumanRig.leader` gets `.wearing(heel: HumanRig.leaderHeel)` (2.5 cm) and `HumanRig.follower` gets
`.wearing(heel: HumanRig.sandalHeel)` (7.5 cm), each on the `HumanRig(...)` initialiser line. The same change as a
patch: DerivedData/body-r13-shod.patch (checked to apply to HEAD de9969c and to the DG-175 tree).

1. `git archive HEAD | tar -x -C DerivedData/<you>-shod`
2. `patch -p1 -d DerivedData/<you>-shod < DerivedData/body-r13-shod.patch`
3. Run the kit there. Ignore heelsBendTheKneesBySource and refitStandsTheAnklesInTheShoes: they assume bare
   default rigs. Every other test grounds on rig.legs now (FootAngleTests 0cc4b4d, OwnFeetClearanceTests 4100e40).
