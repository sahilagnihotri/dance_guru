# traspie (DG-65, milonga traspie box and back takeover)

## 2026-12-03

- At start the working tree held the stalled steps-turns edits. Two authoring bugs were visible in the diff: on the box his left moved from -0.30 to -0.24 on the rebound, and on the back his rebound weight stayed on the right, so both dancers stood on the same named foot and his weight stayed 0.25 m behind, which pulled the couple 0.6 m apart and made the embrace hands miss.
- While I read it, a sibling fixed both lines in scripts/content/author_steps.py (15:43:40) and committed everything as 4280a51 "Add the milonga traspie box and back: quick, rebound in place, slow, in parallel system (DG-65)" at 15:44:02. Per the brief I left that work and verified it. I made no figure commit. Note: that commit puts both variants in one commit, not one per variant.
- Regenerating with the committed script rewrites every step file byte for byte (git status clean), so the other figures are untouched.
- Full suite on 4280a51: 161 tests in 21 suites passed, 0 skipped.
- Leg clearance: milonga.traspie.box 0.072 m at beat 2.95, milonga.traspie.back 0.072 m at beat 2.95, both leader left thigh to follower right thigh (the close).
- Falsified milongaTraspieRebounds: scratch edit with his box rebound left back at -0.24 and his back rebound weight on the right. The box case failed with "a foot moved on the rebound"; the back case failed with "out of parallel system" and "no rebound to the foot before" (3 issues). Restored the two lines, regenerated, tree clean, the suite passed.
- Open: the app shows the part weight of the quick as a full weight change (noted in both figures' teaching notes). Both figures await teacher review like all bundled steps.
