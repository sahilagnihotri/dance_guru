# content2-r14 notes (round 14, 2026-12-08)

Task: research rulings T10 and T11 (agent-notes/research-r14.md) for tango.sanguchito, DG-138 own feet.

## 2026-12-08: start (HEAD c123ec1)

author_steps.py and author_steps_sacada.py reproduce every committed JSON byte for byte on a clean export of
HEAD (DerivedData/content2-r14-0, diff -r against git archive of Resources/steps: no differences).
Sanguchito own feet rows held on HEAD: leader 2, 3, 4; follower 0, 1, 6, 7 (OwnFeetClearanceTests.throughToday 67).
T11's row names read as 0 based movement indices: L2 is movement 2 (his out via), L3 movement 3 (his left closing,
collect false), L4 movement 4 (his back via), F6 movement 6 (her pasada, collect false; F5 also has collect false).

## 2026-12-08: T10 measured and gated (export content2-r14-2 = HEAD a8fe10b + DerivedData/content2-r14-t10.patch)

Floor plan probe (DerivedData/content2-r14-probe/gap.py, centrelines heel 0.05 to toe 0.20 as OwnFeetClearanceTests):
HEAD's F0 end has her feet at 0.000 (left (0.0, 0.30) at 270 on her right (-0.06, 0.35) at 225). Her right cannot
move (the shared start), so only its angle and her left's mark are free. Nearest left marks giving 0.08 between
centrelines: angles 225/270 kept, (0.075, 0.38); 225/225, (0.055, 0.35); 180/180, (0.02, 0.30); 0.09 (a foot box
apart): 225/270 (0.085, 0.385), 180/180 (0.03, 0.30). A heel V at 225/270 with the heels a box apart puts her left at
about (-0.011, 0.468), 0.17 m further from him. Moving the left also moves his left's close (I = L1 + 0.12 at 255):
its travel crosses CouplePoseSolverTests.freeFootComesInBeside's 0.2 trigger, and that movement has collect false.

Kit runs (export content2-r14-1, sanguchito only regenerated, T5 straight F1 re-solved each time with cand.py):
| candidate | F0/F1 own feet | other failures |
|---|---|---|
| L1 (0.03, 0.335), feet 225/225, l1 249.1, gap 0.053 | both clear | freeFootComesInBeside: his left close travel 0.227, closest 0.240 |
| L1 (0.03, 0.30), feet 180/180, l1 246.7, gap 0.090 | both clear | DG-171 fixture only (inherits her m0 right angle) |

Chosen: the second. Her right does not pivot on 0, her left lands 0.058 m from its start, both facing him, 0.09 m
apart (feet apart, weight between: the lexicon reading T10 prefers); then she pivots on her left 66.7 deg and steps
straight back (StraightStepTests 0.03 deg). Cues: F0 "Take your weight onto your left, your feet a little apart",
F1 "Pivot on your left and step back with your right, leave your left extended toward him".
DG-171 fixture: adding `step.movements[0].follower.right.angle = 225` restores it (moved true, onset 8.5e-05);
asked main for that line in CouplePoseSolverTests.swift.

Gate (clean export, kit slot held): 326 tests, 0 failures, 0 skipped. Own feet 65 held (67 before: follower 0 and
1 out). Sanguchito margin 0.075 m at beat 6.50 (unchanged), partner legs pass, open gaps m1 0.079, m2 0.052, m3 0.001
(still the DEFER(DG-179) known issue), m4 0.052, m5 0.052. App unit suite (test slot, xcodebuild bare): 329 tests,
exit 0; HumanFigureTests.sceneDrawsEachLessonsEmbrace passes (DG-186 fixed at 0f879c6, in this HEAD).
Falsified: HEAD's sanguchito JSON with the new held list fails follower 0 (0.033 m into, beat 1.32) and follower 1
(0.032 m into, beat 2.25); the T10 JSON passes. Fixture without the pin fails "the probe's follower 1 is moved aside".
Note: sanguchito follower 7 reads 0.017 m into on HEAD content too (the table records 0.010); not changed by T10.
