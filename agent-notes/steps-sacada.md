# steps-sacada: parada, sacada and sanguchito (DG-65)

Worker notes. Measurements come from `swift test --package-path Packages/DanceGuruKit` unless marked as the Python port.

## Parada with pasada (`tango.parada`, beginner, open)

Design: the leader stays on his left the whole figure and parks his free right 0.2 m back, out of her path.
She ochos around him: left forward to his left side (25 degrees, 0.40 m from his left foot), right forward
across to his right side (minus 45 degrees, 0.43 m), pivots clockwise to face his left and collects. His
right then rests with its ankle 0.2 m from her right ankle (toe at her foot). Her pasada is her left forward
past his foot to her home mark; then she closes her right with weight and he brings his right home.
Beats 2, 2, 1, 1, 2, 2 (5 counts).

Measured (swift test): minimum leg clearance 0.071 m at beat 7.10, leader right thigh to follower left
thigh (the pasada). Joined hands at least 0.104 m out beyond his left shoulder. Python port: pelvises 0.34
to 0.43 m apart, weighted feet at most 0.43 m apart (lean threshold 0.47).

What failed first:
* Copying the forward ocho entry (he steps back right, then left) and blocking with his right: the
  pasada crossed his extended right shin, 0.000 to 0.009 m, pelvises 0.64 to 0.73 m apart.
* Leader standing still with his right left at home: her right crossing in front of him brushed his right
  shin, 0.013 m. Parking his right 0.2 m back fixed it.
* His foot gap below 0.18 m (ankle to ankle) drops the pasada clearance under 0.06 (0.14 m gave 0.043 to
  0.050 m).

Falsified:
* His parada foot 0.08 m closer to hers (gap 0.12 m): LegClearanceTests fails, 0.039 m at beat 7.0.
* Follower starting with weight on her left: BundledStepsTests fails (weightedFootMoved, endShapeDiffers,
  allFiguresStartInTheSameShape).
* His right taken home during her pasada: SacadaFamilyTests paradaStopsHerRightFoot... fails (0.169 m).
* His chest turned 50 degrees left in M2 to M5: SacadaFamilyTests hold check fails (minus 0.16 m).
Each restored; regenerated JSON is byte identical to the good copy; full suite 156 passed.

Note on a transient failure: one full run showed HumanRigTests joinedHandsMeetPalmToPalm (0.0345 m) and
backArmsWrapRoundThePartner (tango.salida.cruzada) failing. The parada alone measures 0.104 m on the hold,
and the next runs passed with the parada present, so this was a sibling's salida cruzada mid edit.

### Parada angle revision (with the sacada commit)

Pointing her feet along each step (left at 120, right at 230) and pivoting 110 then minus 140 keeps her hips
within a quarter turn of her chest. The earlier angles broke HumanRetargetTests pelvisAndChestFaceTheRightWay
and mirrorKeepsLeftOnTheLeft once both figures were in the library. Clearance stays 0.071 m at beat 7.10;
hold 0.104 m.

## Sacada (`tango.sacada`, intermediate, open)

Design (forward ocho sacada, Fredosaurus "WR FCross & MR Sac WL"): he stays on his left with his right parked
at (0.08, minus 0.15). She changes weight onto her left at minus 20 degrees, 0.42 m from his left foot, then
steps her right forward across him to minus 70 degrees, 0.44 m. As her left trails, his right steps WITH
weight to 0.06 m short of where her left stood, while she pivots clockwise on her right to face his left
(angle 90) and collects. He rocks back onto his left and closes; she steps forward with her left to her home
mark and closes her right. Beats 2, 2, 2, 1, 1, 2, 2 (6 counts).

Measured (swift test): minimum leg clearance 0.079 m at beat 9.10, leader right thigh to follower left
thigh. Joined hands at least 0.086 m out. His right forearm comes to 0.962 of her chest ellipse at beat 3.10
(limit 1.0): tight, but outside.

What failed first:
* Leader chest square (torso 0): hold cramped, minus 0.09 to minus 0.005 m, and his right forearm through
  her chest. Turning his chest toward her (minus 55 to minus 75) fixed both.
* Her exit with her left foot facing him (180): clearance 0.028 m. Keeping it at 90 (along her line) gave 0.079.
* Her feet at the full step heading (about 228) with her chest at 75 or 110 during the pivot: hips and chest
  94.5 to 95.6 degrees apart, left hip on the right (HumanRetargetTests). Feet at 210 and chest at 110 pass.

Falsified (each restored; regenerated JSON byte identical; full suite 159 passed, 21 suites):
* His landing 0.2 m short of her foot: sacadaStepsIntoTheSpace... fails, reach 0.200 m.
* His sacada step without weight: same test fails, "the leader never steps onto his right".
* His chest square in M2 to M5: hold check fails, minus 0.156 m at beat 7.74.

Sibling note: milongaTraspieRebounds failed in full runs while steps-turns had untracked milonga traspie
files in progress. Not this worker's; full runs used `--skip milongaTraspieRebounds`, 0 other skips.
