# clamp-r14 notes (round 14, 2026-12-08)

DG-138 body side, ruling T4 (agent-notes/research-r14.md): chest to pelvis dissociation clamp.

## Where the pelvis comes from

Her pelvis yaw is not in HumanRetarget or PoseDetail: CouplePoseSolver.solved derives it (hipYaw, the mean of the
moving foot and the standing foot's yaw, line about 383) and places the hips across it. HumanRetarget.solve only
reads the hip line back. So the clamp goes in at the solver, as `Dissociation.limited(hips:chest:)` (new file
Motion/Dissociation.swift) called where hipYaw is made, before the hips and the "hips back under a leaning chest"
offset are placed.

## HEAD measurement (DerivedData/clamp-r14-1 before the clamp, probe ProbeClampR14, 128 samples per step)

Worst flat pelvis to chest yaw split, follower: tango.sacada -85.8 (beat 4.16), tango.sanguchito -79.9 (9.04),
tango.parada -76.9 (4.02); ochos.back, ochos.forward, ocho.cortado, vals.ochos.back 45.0; ballroom promenade 40.5,
walks 40.0, five step 37.2, open reverse 35.0; giro.right 32.2, giro.left 21.3, media.luna 20.4, vals.turn 12.2.
Every other follower figure 0 to 31. Leader: tango.sacada -74.8, sanguchito -42.2, ballroom five step -35.5.
So on HEAD three follower figures pass 60. (content-r13's 134 for the media luna was a probe of straight step
content, not HEAD.)

## Reading of the ruling

Implemented: below a 60 deg twist nothing changes (the ochos' 45 stays as the feet give it). Past 60 the pelvis
turns toward the chest by the excess, at most 45 (unsourced amount), then the chest comes back to within 60 of the
pelvis (Myers 2008). Both limits rounded over 10 deg (unsourced tuning) so no yaw rate jumps (DG-41); the rounding
never lets a limit be passed. The 45 is measured from where the feet put the pelvis, which is the existing
derivation; T4's text says "from the standing foot", and giro-r14's 45 + 60 = 105 arithmetic reads it the same.

## Clamp on HEAD (DerivedData/clamp-r14-1, HEAD 764ceda plus the clamp and the new test)

Kit: 317 tests, 0 failures, 0 skipped, 93 known issues (HEAD alone: 316, 0, 0, 93). Own feet 73 held, unchanged.
Worst follower pelvis to chest after: sacada -57.5, sanguchito -57.5, parada -57.5 (the soft cap); every other
follower figure as on HEAD (ochos 45 kept). Leader sacada -74.8 to -57.5 (the clamp is in the solver, both roles).
New test HumanRetargetTests.chestTurnsAtMostSixtyFromThePelvis (literal 60, Myers 2008). Falsified: with
Dissociation.chestFromPelvis = 180 it fails, 85.78 deg at tango.sacada beat 4.157; restored, passes. The 90 deg
invariant test is unchanged and passes.

## On giro-r14's content (giro-r14-1 JSON: giro.left, giro.right, media.luna, plus GiroStraightStepTests)

Baseline, current HEAD plus that content, no clamp (DerivedData/clamp-r14-2): 317 tests, 82 failures, 0 skipped,
the same 82 giro-r14 reported. With the clamp (clamp-r14-4): 318 tests, 25 failures, 0 skipped.
Cleared: pelvisAndChestFaceTheRightWay 28, mirrorKeepsLeftOnTheLeft 28, handsRestOnThePartnersBack 2 to 1.
Left: partnersLegsNeverMeet giro.left 0.013 at 4.15 (was 0.010) and media.luna 0.006 at 2.30 (solver collect
order); ClearanceMargin 1 (the same two); handsRestOnThePartnersBack giro.right 6.97; freeFootPassesTheCollectPoint
media.luna m0 0.254; OwnFeet 10 "known issue not recorded" (held rows that now clear, the content's gain);
GiroStraightStepTests vals.turn 10 (HEAD JSON, content's preview).
Worst follower split with the clamp: giro.left 58.8, giro.right -59.0, media.luna -58.8.

giro.left F1 legs are not a T4 case: the split there is 53, under the cap, so the clamp leaves the pelvis alone.
Variant tried and rejected (clamp-r14-5): the pelvis always turns up to 45 toward the chest. giro.left legs come to
0.0615 (under the 0.072 margin still), but ochos.forward legs fall to 0.041 and sanguchito to 0.052, the ochos lose
their 45 deg dissociation, and the ballroom level, pelvis rate and pitch tests break: 39 failures.

## Rerun on HEAD d9ea97f and on giro-r14.patch (all four figures)

HEAD d9ea97f plus the clamp (DerivedData/clamp-r14-7): 318 tests, 0 failures, 0 skipped, 93 known issues.
HEAD plus giro-r14.patch plus the clamp (clamp-r14-6; giro-r14 reports 100 failures on giro-r14-2 without it):
320 tests, 23 failures, 0 skipped. Every HumanRetarget failure (38 plus 38) clears and GiroStraightStepTests
passes. Left: OwnFeet 17 "known issue not recorded" (held rows now clear), partnersLegsNeverMeet giro.left 0.013,
media.luna 0.006, vals.turn 0.052 (12.70), ClearanceMargin 1 (same three), handsRestOnThePartnersBack giro.right
6.97, freeFootPassesTheCollectPointAtSpeed media.luna (4 pivots).
Note for exports: `git apply` run inside DerivedData (a subdirectory of the repo) skips every path silently; use
`patch -p1` there.

## Landed: 9a96831

Verified on a clean export of HEAD b4ab281 plus the three files (DerivedData/clamp-r14-8): 319 tests, 0 failures,
0 skipped, 90 known issues. giro-r14 confirms its authored torso (capped 105 from the feet) agrees, no re-author.
handsRestOnThePartnersBack giro.right 6.97 is not the clamp's: the split there is under 60, so the clamp leaves it;
it is the arms (body-r14) or her torso there (giro-r14).

## Main's rulings and the app gate

Main agrees (2026-12-08): the 45 is measured from where the feet put the pelvis (T4's "standing foot" was shorthand);
both roles is fine (Myers measured people); the 10 deg rounding is unsourced and main notes it in TODO. Recorded in
the Dissociation.swift header comment.
App unit suite (DanceGuruTests) on HEAD c35849d, which includes 9a96831 (slot clamp-r14, export clamp-r14-app,
derived data xcb-clamp-r14): xcodebuild exit 0, no test failure printed under -quiet. Two "SwiftCompile ...
failed with exit code 0 but produced no further output" lines (MusicUITestFolderTests, MusicUnlistedTests) appeared
but the build went on and tests ran (85 s). xcresulttool cannot run in the sandbox (xcrun cache in /var/folders),
so I have no per test count.

## giro.right alone on HEAD 704a36b (giro-r14-3 JSON, DerivedData/clamp-r14-9)

319 tests, 3 failures, 0 skipped: handsRestOnThePartnersBack giro.right 6.97 (7.23 clears), and own feet giro.right
2 and 3 no longer recorded (rows clear). Every hips and chest failure clears. Probe at beat 6.98: feet -45.7 and
-45.7, pelvis -87.8 (turned 42 toward the chest), chest -146.2 (33.8 off square to his 0.1), split -58.4. The
clamp acts there; its rounding puts the chest about 4.5 deg further off square than giro-r14's hard 105 authoring
(29.3). The row failed at 29.3 without the clamp too, so the hand is the arms' (body-r14) or a ruling, not the clamp.

## Item 2: her back hand when her chest is off square (giro.right beat 6.97), measured, no fix landed

Export DerivedData/clamp-r14-10 (HEAD 51232d7 plus giro-r14.patch via patch -p1), probe ProbeBackHand, his frame
from his chest middle (HumanRigTests.chestMiddle, unleaned), "front" = along his facing (the test's behindLeader):
- 6.60 to 7.30: her left shoulder sits 0.458 to 0.509 m in front of his chest middle plane, 0.15 to 0.19 m to his
  right, 1.29 to 1.37 m up; her arm reaches 0.489 straight, 0.474 at the 0.97 drawing limit. Her hand reaches
  his side seam at 6.60 and 7.30 (front 0.000); between them onBack runs out of reach and the hand comes off his back
  toward her shoulder, front up to 0.048 at 6.95 (limit 0.035). The held target is the final one (slideRound does
  not move it).
- Geometry: with her shoulder 0.509 in front, any point 0.035 or less in front is at least 0.474 away, already the
  whole 0.97 reach, before any sideways or height offset. On his flank surface (0.24 to his right, 0.09 from her
  shoulder sideways) the least front is about 0.044. A full straight arm (0.489) gives at best about 0.035 on the
  surface. So no hand target rule can pass the 0.035 gate there; only her shoulder coming nearer (body position,
  or a shoulder girdle reach that the rig does not model) or a longer reach can.
- Tried in the export: a give that slides the hand off his back sideways at constant depth instead of toward her
  shoulder (HumanRetarget.offTheBack). It never applies here (her shoulder is deeper than the reach), so nothing
  changed. Not kept.
- Her chest yaw is not the lever: giro-r14 measured 0.0352 with her chest authored square, so the hand misses even
  facing him; the shoulder's depth comes from where her body stands at the F3 landing.

## Item 2 landed: a7c45c1, her back hand stays on his side

Main asked for an arm rule after all. Rule (HumanRetarget.onTheSide, her left hand in the close embrace only, via
onBack roundTheSide: true): when his back is out of reach at the 0.97 drawing limit, her arm straightens to 0.995
of its length and the hand slides on round his side up to 120 deg and up or down by up to 0.15 m (0.01 m steps),
keeping the place nearest round his back, before the old give (toward her shoulder) applies. Amounts unsourced.
- HEAD 6139118 plus the rule and test (DerivedData/clamp-r14-12): 320 tests, 0 failures, 0 skipped, 90 known
  issues. Between that run and the commit only notes landed (724c510), HumanRig.swift unchanged.
- HEAD df51c0d plus the rule plus giro-r14-5's giro.right JSON (clamp-r14-11): 320 tests, 2 failures, 0 skipped;
  handsRestOnThePartnersBack passes; the 2 are own feet giro.right 2 and 3 no longer recorded (content's).
  Probe: worst front 0.020 at 6.95 to 7.05, the hand at about 95 deg on his flank, 0.486 of 0.489 reach.
- Test BackHandTests.backHandStaysOnHisSideWhenHerShoulderIsInFront: her shoulder 0.48, 0.496, 0.505 m in front
  of his chest (tango.walk beat 0 leader), hand under 0.035 in front, within reach, on his body. Falsified: rule
  off, fails at 0.042 (shoulder 0.505); the 0.48 and 0.496 rows pass either way on this leader pose. Restored,
  passes.
- Correction to my earlier note: "no hand target rule can pass" held only at the 0.97 drawing limit; straightening
  the arm to 0.995 and lowering the hand to her shoulder height brings it in.

## Item 3: ocho.cortado hands row (close, T13), measured, no fix possible in the arm targets

Export DerivedData/clamp-r14-13 (HEAD 8abffad plus DerivedData/content-r14-open.patch via patch -p1), probe
ProbeBackHand over beats 1.60 to 2.44, his frame from his chest middle:
- Both leans 0. Her chest -180, his -13 to -15. Her left shoulder sits only 0.336 to 0.341 m in front of his chest,
  but 0.123 to 0.158 m to his LEFT (in the giro.right case she was 0.5 m in front, 0.165 to his right). 1.39 m up.
- onTheSide does fire (her arm 0.486 of 0.489) and puts the hand on his right flank at front 0.026 to 0.055, over
  0.035 from about 1.66 to 2.38. It searches only his right side (the blade's side, never across his spine, the
  DG-96 rule), because her hand's place in the close embrace is his right shoulder blade.
- Geometry with the leader rig's chest (half width 0.2205, half depth 0.1444, 0.0169 forward), at her shoulder's
  height, worst frame: every point of his right side at or behind 0.035 in front is at least 0.506 m from her
  shoulder (88 deg: 0.523; 92 deg: 0.515; 96 deg: 0.506 at front 0.037), more than her straight arm (0.489). So no
  arm target on his right side passes the gate, even fully straight. His left flank is in easy reach (0.33 to 0.39)
  but her left hand on his left side is not a close embrace hold.
- Cause: where her body stands. With the open embrace marks kept (HEAD's), labelled close, her chest is square to
  the room while his turns 15 deg, and her left shoulder comes round to his left of centre, so her left arm has to
  cross in front of him to reach his right side. It is content (marks or the label), not the arm rule.
