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

## 2026-12-08: T11 measured on top of T10 (export content2-r14-3, env toggles in its generator copy)

Probe: DerivedData/content2-r14-3/.../Steps/ProbeC2.swift (export only), OwnFeetClearanceTests.worstDrawn for every
sanguchito row under 0.01 and ClearanceMarginTests.minimum, one line. T10 baseline: leader 2 -0.023 (beat 4.33),
leader 3 -0.023 (5.98), leader 4 -0.042 (6.74), follower 6 -0.034 (9.54), follower 7 -0.017 (10.74); legs 0.0746.

| change | own feet | legs (gate 0.072 margin, 0.06 rule) | other |
|---|---|---|---|
| all four T11 items at once | leader 2, follower 6 clear | 0.012 at 9.65 (her right collecting over his left foot) | FeetMotion collect turning (L3), pitch snap |
| L2 via removed | leader 2 clears | 0.065 at 4.70 | none |
| L2 via (0.06, 0.12) or (0.16, 0.08) | leader 2 stays -0.022 | 0.075 | the via route goes through the collect point; his right turning toward 105 clips his left |
| L2 via removed, his right's mark at 40 deg round her foot | leader 2 clears | 0.0720 (at the margin) | |
| L2 via removed, mark at 35 deg (was 45) | leader 2 clears | 0.0789 | full kit otherwise green |
| + L4 via removed | leader 4 stays -0.041 | 0.071 | |
| + L4 via (0.09, -0.06) | leader 4 stays -0.041 | 0.0789 | |
| + his right at 30 then 0 after the back step | leader 4 stays -0.036, new leader 7 -0.021 | 0.049 | fails the 0.06 rule |
| + his right at 60 at the sandwich (was 105) | leader 3 clears (+0.005) | 0.0789 | 321 other tests green |
| + L3 collect on (with 60) | leader 3 -0.034 | 0.0506 at 5.70, his left shin to her left shin | fails the 0.06 rule |

Floor plan at the sandwich (T10 marks, his mark at 35): his right at 105 lies across his own left (centreline gap
0.000, 0.013 to her left); 90: 0.000; 75: 0.021; 60: 0.051 (0.103 to her left); 45: 0.077. So leader 3 is a static
overlap of his own feet, not a route: the collect cannot fix it, the angle does.
Leader 4: at the collect point beside his standing left, his right's yaw is between its start and end angles and its
toe points across his left foot; no via or end angle tried clears it inside the legs gate. Held.
F6: her right collecting beside her own left lands on his left foot (it lies between her feet by design), legs 0.012.
Collect false is right there; held.

## 2026-12-08: T11 gated (export content2-r14-4 = HEAD 370bdfa + t10 + t10-fixture + t11 patches)

Patches ready to land, in DerivedData: content2-r14-t10.patch (generator, sanguchito JSON, own feet rows),
content2-r14-t10-fixture.patch (CouplePoseSolverTests, DG-171 fixture pins her m0 right at 225; waiting on main),
content2-r14-t11.patch (on top of T10).
T11 as landed in the patch: SANDWICH_OUT_VIA None, SAND_OUT_DIR 35 (his right's mark round her left, was 45),
SAND_HR 60 (his right at the sandwich, was 105); collect false kept on L3 and F5/F6; SANDWICH_VIA kept.
Kit (kit slot held): 318 tests with the eight noisy known issue tests skipped, then those eight alone: 326 in all,
0 failures, 0 skipped. Own feet 63 held (leader 2 and 3 out). Legs 0.0789 at beat 4.75 (probe), over the 0.072 margin.
App unit suite (test slot): 329 tests, exit 0.
Falsified: T10's sanguchito JSON with the T11 held list fails leader 2 (0.023 m into, beat 4.32) and leader 3
(0.023 m into, beat 5.98); T11's JSON passes.
Held, with numbers above: leader 4 (0.041 to 0.042 m into in every try) and follower 6 (collect on gives legs 0.012).

## 2026-12-08: T10 landed (main approved the fixture line)

Gate: clean export of HEAD 208aa3c (includes giro2-r14's bd49b7e) plus t10 and t10-fixture patches
(DerivedData/content2-r14-5), kit slot held: 327 tests, 0 failures, 0 skipped, 121 known issues. Own feet 62 held
(giro2-r14 took out giro.left follower 0, 1, 3; T10 takes out sanguchito follower 0, 1).
Fixture falsified with the move aside switched off (asideMove = .zero in CouplePoseSolver.swift, export only):
fails "the probe's follower 1 is moved aside" (moved false); with the solver restored it passes.
Partner legs, grounded as PoseDetailFootTests measures them (probe ProbeC2Ground, per 0.05 beat, unrounded):
HEAD 0.06000025 at beat 6.15 (his right shin to her left shin), flat 0.07524633 at 6.50. T10 0.06000135 at beat
6.10, flat 0.07525002 at 6.50. So T10 does not open it; the grounding pitches his foot until the legs sit at 0.06.
Sandwich (movement 3, his feet against her left): HEAD his left 0.1201 m from her ankle (0.013 along, 0.119 to her
right side), his right 0.1287 (0.052 along, 0.118 to her left side); T10 his left 0.1201 (0.017, 0.119), his right
0.1287 (0.048, 0.120). His feet sit either side of her foot in both.

## 2026-12-08: T11 landed (main approved L2 and L3; L4 and F6 held)

Final values: SANDWICH_OUT_VIA None, SAND_OUT_DIR 31 (his right's mark round her left, was 45), SAND_HR 50 (his
right at the sandwich, was 105); collect false kept on L3, F5, F6; SANDWICH_VIA kept.
Why 31 and 50 (main asked for real room over the 0.06 rule, ideally 0.072, on the grounded legs, probe
ProbeC2Ground in the export, per 0.05 beat, unrounded):
| mark, his right | grounded min (beat) | flat min | own feet leader 2, 3 | joined hands push frames |
|---|---|---|---|---|
| 45, 105 (T10) | 0.06000135 (6.10) | 0.07525 | -0.023, -0.023 | 1 |
| 35, 60 | 0.06847561 (6.50) | 0.07889 | clear, clear | 1 |
| 32, 55 | 0.07126903 (6.50) | 0.08237 | clear, clear | 1 |
| 31, 50 | 0.07259563 (6.50) | 0.08337 | +0.002, clear | 1 |
| 30, 60 | 0.07211633 (6.50) | 0.08439 | clear, +0.001 | |
| 30, 50 | 0.07323042 (6.50) | 0.08439 | +0.003, clear | 0: HumanRigTests.joinedHandsStayOutOfTheChestsFromGivenShoulders fails "checks nothing" |
| 30, 45 | 0.07404539 (6.50) | 0.08439 | +0.002, clear | |
31/50 is the most room that keeps that test's case. Its own feet rows clear thinly (leader 2 by 0.002).
Sandwich at movement 3, his feet against her left (her ankle (0.03, 0.30), her foot at 246.7), distance, along her
foot, to her right side: T10 his left 0.1201 (0.017, +0.119), his right 0.1287 (0.048, -0.120); T11 his left 0.1201
(0.017, +0.119), his right 0.1283 (0.075, -0.104) at 50 deg. HEAD before T10: left 0.1201 (0.013, +0.119), right
0.1287 (0.052, -0.118). Both his feet stay either side of her foot, against it (SacadaFamilyTests' 0.13).
Gate: clean export of HEAD c77e3ee (giro2-r14's vals.turn) plus DerivedData/content2-r14-t11b.patch, kit slot held:
327 tests, 0 failures, 0 skipped, 110 known issues; own feet 53 held. HEAD then moved to 10a47d6 with docs only
(Fixed.md, TODO.md, tasks.md). On 63a027f the same patch gave 327, 0, 0, 117 known; the 4 fewer than T10's 121 are
the 2 own feet rows and 2 sanguchito chest overlap frames (8 frames, worst -0.0082 at 5.80, to 6 frames, worst
-0.0058 at 5.85; still the DEFER(DG-179) known issue). Margin 0.083 at beat 4.75. App unit suite: 329, exit 0.
Falsified: T10's sanguchito JSON with the T11 held list fails leader 2 (0.023 m into, beat 4.32) and leader 3
(0.023 m into, beat 5.98).
Held for main to file: leader 4 (his back step, 0.041 to 0.042 m into in every try: no via 0.041 with legs 0.071;
via (0.09, -0.06) 0.041; his right at 30 then 0 gives 0.036, a new leader 7 row at 0.021 and legs 0.049) and
follower 6 (her pasada; collect on puts her right on his left foot, legs 0.012).
