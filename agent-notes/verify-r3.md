# verify-r3: independent check of round 3 (2026-12-04)

Checked HEAD 6d8318d. Commits in round 3 scope: d17ed99, 497bba6, f376e65, b2f660b, 44ba003, 6d8318d.
Every run was on a clean `git archive HEAD` export under DerivedData/verify-r3*, never the live tree.

## 1. Full kit suite, clean export of HEAD

`swift test --package-path DerivedData/verify-r3/Packages/DanceGuruKit --scratch-path DerivedData/spm-verify-r3`:
234 passed, 0 failed, 0 skipped, 10 known issues (all ballroomTangoHoldsItsLevel, the 2 cm target, DG-117). Exit 0.

## 2. Falsification (each mutation in its own export)

| Item | Mutation | Test(s) that failed |
|---|---|---|
| DG-118 (6d8318d) | CouplePoseSolver.swift and FootPath.swift back to 44ba003 | freeFootPassesTheCollectPointAtSpeed (437 slow of 440), footPathBrushesThroughTheCollectPoint (178 issues) |
| DG-118 content room, ochos (d17ed99) | tango.ochos.forward.json back to d17ed99^ | ClearanceMarginTests ochos.forward (0.059 m), LegClearanceTests.partnersLegsNeverMeet (0.059 under 0.06) |
| DG-118 content room, ORT via (d17ed99) | follower via 0.511 back to 0.421 | ClearanceMarginTests ORT (0.064 m) |
| DG-118 content room, sanguchito (d17ed99) | tango.sanguchito.json back to d17ed99^ | ClearanceMarginTests sanguchito (0.063 m) |
| DG-115 (497bba6) | five ballroom JSONs back to 497bba6^ | roomAlignmentNotesSayTheyAreCharted, 8 issues (5 charted, 3 sequence note) |
| DG-117 pin (f376e65) | ballroom footStarts 0.2 to 0.3 | ballroomTangoHoldsItsLevel, 9 pinned rows over (walks leader 0.126 against 0.108) |
| DG-117 pin, missing row guard | removed "pause leader" row | "ballroom.tango.pause leader has no pinned pelvis range" |
| DG-122c (44ba003) | grounding retreat off (`return full`), alone, filter PoseDetailFootTests | groundedFeetStayOnTheFloorAndClearThePartner, 0.026 m inside the promise at tango.cruzada |
| DG-122a/b (b2f660b) | comment only, nothing to falsify | checked by fetching sources, section 4 |

## 3. Measurements, HEAD against DG-118 reverted

- Collect point slow count: 437 of 440 before, 0 of 440 at HEAD. A dancer would see it: the free foot no
  longer halts beside the standing foot mid step.
- Ballroom pelvis range (DG-117): identical before and after DG-118 to the mm. Walks and promenade leader
  0.108 m (low 0.842), side.step follower 0.098, walks follower 0.097, promenade follower 0.094, ORT follower
  0.068, side.step leader 0.062, back.corte follower 0.060, rock.turn leader 0.059, ORT leader 0.019,
  back.corte leader 0.017, pause 0. Unchanged for a dancer: the walks still bob about 11 cm.
- Minimum leg clearance per figure: lowest tango.ocho.cortado 0.061 (unchanged). Biggest moves: tango.giro.right
  0.178 to 0.141, ballroom side.step 0.093 to 0.072, ORT 0.096 to 0.079, ochos.back 0.147 to 0.183. All stay
  at or above 0.06 and margins at or above 0.072. Not visible as contact.

## 4. Citations

Fetched 2026-12-04. Every quoted phrase is on its page:
- ATA overview: "a sharp head snap to promenade position". Present.
- tangogostop: "bring the trail foot to the lead foot", "the ball of the trail foot about even with the instep
  of the lead foot", "a sharp but slight rotation of the woman's head and upper body to the left". Present.
  "passes beside" absent, as DG-122a says. Nit: the "ball ... instep" sentence describes the promenade close,
  not the walk collect the comment pairs it with.
- harmony-semi.pdf (West and Caves): all three quotes present.
- harmony-cp.pdf (West and Caves): "to her left" and "does not (1) rotate her head" present.
- 7june.html: "Brush through on every step" present.

## 5. Generated JSON

The three author scripts from the export, written into an empty folder: 31 files, byte identical to the
committed JSON. The other 19 step files are not script generated (none touched in round 3).

## Issues

- Stale comments after DG-118 landed: author_steps_sacada.py says sanguchito "stays at 0.073 m ... with or
  without" the vias, and author_steps_ballroom.py says ORT "measures 0.096 m either way". At HEAD the vias are
  load bearing: without them 0.063 and 0.064, both under the 0.072 margin.
- Deferrals named by the builders (DG-117 heel release plus pelvis raise; DG-122b closed hold follower head;
  sanguchito bound) are not yet in TODO.md; the builders were told not to edit it. Main session owes that.
- The 44ba003 relaxation is not needed at HEAD: the old absolute 0.06 check would pass (worst 0.0600001).
  Harmless.
