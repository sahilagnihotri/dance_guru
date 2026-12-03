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
