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
