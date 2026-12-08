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
