# hand2-r14 notes (round 14, 2026-12-08)

DG-183, ruling U2 (agent-notes/research-r14.md): a sourced replacement for a7c45c1's hand slide round his side in
tango.giro.right F3.

## 2026-12-08 measurements (export DerivedData/hand2-r14-1, HEAD e7cf47c, probe ProbeBackHand, beats 6.60 to 7.30)

His frame from his chest middle, unleaned, "front" as handsRestOnThePartnersBack measures it. Gate 0.035.

| variant | worst front | at | her left shoulder front | arm |
|---|---|---|---|---|
| HEAD, slide on (a7c45c1) | 0.0329 | 6.900 | 0.508 | 0.994 of reach (straight) |
| HEAD, slide off | 0.0482 | 6.950 | 0.508 | 0.970 (drawing limit) |
| cap 90 only, torso as authored (-150.677), slide off | 0.0666 | 6.950 | 0.527 | 0.970 |
| (a) F3 torso -180 (square) and cap 90, slide off | -0.0231 | 7.000 | 0.436 to 0.441 | 0.956 to 0.970 |
| (a), slide on | -0.0231 | 7.000 | same | same (the slide never fires) |

- (a) needs BOTH halves: the runtime cap at 90 alone makes it worse (her chest stays 29 off square as authored while
  the pelvis no longer turns toward it, so her left shoulder swings 0.02 further in front). Re-authoring the F3 torso
  square alone is undone by the 60 clamp (giro-r14's earlier 0.0352 "chest square" figure is that case).
- With (a) her chest comes to -175.5 to -177.5 at 6.9 to 7.3 (2.5 to 4.5 off square; the clamp rounding), her
  left shoulder 0.07 m nearer him, and the hand rests on his side of back at front -0.023 to -0.064 with the arm
  at or under the 0.97 drawing limit. No straight arm, so the "chicken arm" question does not arise.
- Worst chest to pelvis split in giro.right with (a): 88.47 deg at beat 6.99, inside the 90 invariant.
- (b) Novitz, hand behind his right upper arm under the shoulder, measured as a point 0.3 of his upper arm down
  from his shoulder, an arm radius plus a hand behind it (also "under" it): on HEAD it is 1.05 to 1.15 of her
  arm's reach (unreachable); with (a) it is 0.95 to 0.996 of her reach, over the 0.97 drawing limit at 6.9 to
  7.05. So (b) is harder to reach than the back target it would replace, and (a)+(b) is worse than (a) alone.
  Not pursued.

## Full kit on (a) without the slide (hand2-r14-1)

Wiring in the export: Step.chestFromPelvis (JSON "chest_from_pelvis", optional, nil = 60), the solver passes the
placed step's cap to Dissociation.limited; tango.giro.right gets "chest_from_pelvis": 90 and its F3 torso -180;
held() calls onBack without roundTheSide.
323 tests (322 plus the probe), 1 failure, 0 skipped: HumanRetargetTests.chestTurnsAtMostSixtyFromThePelvis,
88.47 at giro.right 6.99, which is the intended change (it must read the step's cap). handsRestOnThePartnersBack,
the 90 invariant, BackHandTests and every other gate pass.

## Landing candidate (export DerivedData/hand2-r14-2, HEAD 50fe2dc, patch DerivedData/hand2-r14.patch)

- Step.chestFromPelvis (optional JSON "chest_from_pelvis", nil = Dissociation.chestFromPelvis 60). The solver's
  posed() passes the placed step's cap to solved() and Dissociation.limited.
- author_steps.py: GIRO_CHEST = 90 with the Fredosaurus and Yang citations; chest_toward and straight_steps take
  the cap; the straight-step giro (only tango.giro.right) writes "chest_from_pelvis": 90. Regenerating changes
  only tango.giro.right.json: the key, and F3 follower torso -150.677 to -180.0. Every other JSON is identical.
- HumanRig.swift: a7c45c1's hunk reversed (roundTheSide, onTheSide, sideReach/sideWidest/sideDrop, and the
  limit/widest/angle plumbing in the private onBack).
- BackHandTests: replaced by giroSquareChestKeepsHerHandOnHisBack (giro.right, 128 beats: the step declares 90, her
  hand under 0.035 in front, her arm at most 0.97 of its reach, so no straightened arm).
- HumanRetargetTests.chestTurnsAtMostSixtyFromThePelvis: each step against its own cap (60, giro 90); only a
  ".giro." step may declare a cap, at most 90.

Kit: 322 tests, 0 failures, 0 skipped.
Falsified (filtered runs of the three tests):
1. HEAD giro JSON plus the solver taking 90 for every step: the giro test fails (0.0666), handsRestOnThePartnersBack
   fails (giro.right 6.97), the cap test fails (87.5 against 60 at giro.right 7.31).
2. HEAD giro JSON only: the giro test fails at 0.0474 (6.99), handsRestOnThePartnersBack fails.
3. HEAD giro JSON with a7c45c1's slide back: the giro test fails on the arm, 0.995 of reach (hand 0.0329).
Restored: all three pass, BACK-HAND worst -0.0231 at 6.99, arm at most 0.970.

## Landed (this commit's parent is 60437c3; code verified on f187a1c, only notes and TODO changed between)

Export DerivedData/hand2-r14-3 (f187a1c plus DerivedData/hand2-r14.patch, regenerated against 50fe2dc so it
carries only my hunks; the first patch was cut against a moved HEAD and would have reverted content-r14's DG-179
lines in author_steps.py and body-r14's HumanRetargetTests lines, caught before use). Regenerating every JSON from
the patched author_steps.py matches the tree byte for byte.
- Kit: 325 tests, 0 failures, 0 skipped, 135 known issues. HEAD f187a1c alone: 325, 0, 0, 135.
- App unit suite (DanceGuruTests, 329 tests): 1 failure, HumanFigureTests.sceneDrawsEachLessonsEmbrace
  ("simd_distance(hand, closeTarget) > 0.05", one of the three embrace cases). Pre-existing: the same failure on a
  pristine f187a1c export (DerivedData/hand2-r14-head, xcb-hand2-r14-head). Not this change.

## 2026-12-08 HumanFigureTests.sceneDrawsEachLessonsEmbrace (app), bisected and fixed

The app suite was run as HumanFigureTests only, through test-slot.sh, on exports of each commit:
- 18eb961^ passes, 18eb961 (T15) passes, 2451f51 (T14) passes.
- b74a1c6^ passes, and b74a1c6 (DG-179 content: the open lesson stands upright at the open distance) FAILS. The
  breaking commit is b74a1c6.

Instrumented on HEAD (LESSON-HANDS print), open lesson, beat 3:
- Both hands are drawn on their open targets, 1.3e-7 m from them. So the app does not misplace them.
- Her left hand is 0.177 m from the close target.
- His right hand is 0.029 m from the close target. At the upright open distance, his close embrace target lies within
  0.03 of the T15 rib side target. The kit shows the same, 0.0098 m.
- In the close lesson the two close computations differ by 0.034 m for his hand, because only one of them is given
  the figure's shoulders. That is noise of the same size.

Verdict: the test encoded the old geometry, and the app is right.

Fix:
- The "clearly away from the close target" check (still 0.05) now reads her left hand only, the hand that tells the
  embraces apart.
- His hand is still held to within 0.02 of its open target.

Falsified: with the scene sabotaged to always draw the close embrace (CoupleView), HumanFigureTests fails, on both
the 0.02 target check and her 0.05 check. Restored, it passes.
- Note: `-only-testing:DanceGuruTests/HumanFigureTests/sceneDrawsEachLessonsEmbrace` runs 0 tests, so filter by
  suite.

App suite, HEAD 2b392b0 plus the fix: xcodebuild exit 0, 329 tests (xcresult testsCount), no failures.
