# giro2-r14 notes (round 14, 2026-12-08)

DG-181: land tango.giro.left, tango.media.luna and vals.turn with straight steps (T2 to T4) using rulings U1, U3 and U4
(agent-notes/research-r14.md, round 14 leads research). Design note: end of agent-notes/giro-r14.md.

## Probe setup (export DerivedData/giro2-r14-1, HEAD e7cf47c)

HEAD's generator regenerates every bundled step byte-identical. The export's generator takes env knobs (his free right
foot offset in his frame per kind of her step, and a side-landing turn toward him), writes variants to
DerivedData/giro2-variants/<name>/, and a probe test (Probe/ProbeGiro2Variants.swift) reads them from disk and prints
partner legs (refit, every 0.05 beat, as ClearanceMarginTests.minimum) and every own feet row that fails
(OwnFeetClearanceTests.worstDrawn, both roles). Baseline with straight steps on the three figures reproduces giro-r14:
giro.left 0.0127 at 4.15, media.luna 0.0057 at 2.30, vals.turn 0.0520 at 12.70.

## Measured: his free right foot (U3, U4), offset (right, forward) from his standing left in his frame

Legs (worst, beat, pair); new own feet rows in brackets (L = leader).
- Beside (0.08, 0), all steps: giro.left 0.0275 at 7.30; media 0.0066 at 2.35; vals 0.0430 at 3.70.
- (0.08, -0.08) all: giro.left 0.0336 at 4.25; media 0.0083 [L3 to L5 0.021]; vals 0.0644 at 3.85.
- (0.08, -0.12) all: giro.left 0.0282 at 4.30; media 0.0129 at 2.55 [L3 to L5]; vals 0.0644.
- (0.04, -0.12) all: giro.left 0.0795, but leader rows L0 to L4 (his right foot overlaps his left); media 0.0129.
- (0.0, -0.16) all: giro.left 0.1027, leader rows on every movement. Not usable.
- Forward-step beats only, (0.08, -0.12) or (0.08, -0.08): vals 0.0497 / 0.0503, giro.left 0.0127, media 0.0049.
  His foot is still travelling when her leg crosses in front of him, so the forward-only form does not work.
- Side-step landings only, (0.08, -0.12): vals 0.0644 at 3.85, no new rows; giro.left 0.0240 at 4.40.
- Side only (0.08, -0.16) or wider: giro.left 0.063 to 0.065 at 6.35, but leader L2 0.008 to 0.020 (his foot
  crosses behind his standing heel going back to the hold place).
vals.turn: from any offset 0.08 across and 0.08 to 0.16 behind, the worst moves to beat 3.85, HIS STANDING LEFT shin to
her left shin, 0.0644. His free foot cannot change that. Over 0.06, under the 0.072 margin.
media.luna: from any behind offset the worst is 0.0129 at 2.55, his standing left shin to her left shin. Held.

## Measured: U1 hips toward him at giro.left side landings (her feet turned from the step line toward him)

- Both side landings (F1, F3), 45: 0.0534 at 6.50 (thigh to thigh at F3). 30: 0.0532 at 4.15. 60 (to square): 0.0256.
- F1 only, 35 to 45, his foot at the hold: 0.0183 at 7.20 (the close). So the hips alone clear F1 but not the close.
- F1 only 45 plus his foot (0.08, -0.12) at side landings: 0.0639 at 6.35, his right thigh to her right thigh, no new
  own feet rows. The 6.35 value is flat over his foot: (0.07,-0.14) 0.0645, (0.08,-0.14) 0.0644, (0.09,-0.12) 0.0639,
  (0.10,-0.12) 0.0638, plus back or forward beats 0.0634 to 0.0639; F1 turn 40 or 50 the same 0.0639.
Chosen: HIS_COLLECT (0.08 across, 0.12 behind) at her side-step landings for giro.left and vals.turn, and
SIDE_FACE 45 at giro.left F1 only. Both under 0.072: main asked for a DG-143 exemption ruling.

## Full kit, export DerivedData/giro2-r14-2 (HEAD 50fe2dc + giro.left and vals.turn, his foot (0.08, 0.12 behind))

322 tests, 1 failure, 78 known issues, 0 skipped. Own feet 564 movements, 58 held (was 70: giro.left follower 0, 1, 3
and vals.turn follower 0 to 3, 5 to 7 removed; none added, no leader row). CLEARANCE-EXEMPT giro.left 0.0639 at 6.35,
vals.turn 0.0644 at 3.85. The failure: FeetMotionTests.freeFootPassesTheCollectPointAtSpeed, 7 "collected pivots"
not resting (debug print in the export):
- leader giro.left m1 to m3: ratio 0.17 to 0.18, widest 0.144 (his foot at (0.08, 0.12) is 0.144 from his ankle,
  over CouplePoseSolver.collectedWithin 0.125). Fix in content: (0.07, 0.10), 0.122 from the ankle.
- follower vals.turn m0 (ratio 0.158, widest 0.164), m3 and m7 (0.196, 0.381), giro.left m1 (0.220, 0.586): her
  straight step collects, pivots and then steps out, and the test wants the free foot within 0.125 for the whole
  movement. Classifier issue (collectedThroughPivot takes her straight steps as collected pivots), asked main.
His foot within 0.125 of his ankle, probe: (0.07, 0.10): vals 0.0644, giro.left (pelvis key) 0.0629;
(0.08, 0.09): giro.left 0.0593 (fails 0.06); (0.08, 0.08): giro.left 0.0550.

## Main's rulings (2026-12-08)

vals.turn exemption granted, pin at the measured value minus about 0.0005, citing U4 and DG-181. giro.left: not
by turning her feet (that undoes T2); do U1 as a pelvis target toward him, at most 45 from the standing foot, scoped
to the side landing. media.luna held: legs 0.0129 at 2.55, his standing left shin to her left shin, under any
behind offset of his free foot (straight steps alone 0.0057 at 2.30, his right shin). DEFER(DG-181)

## Pelvis key prototype (scratch export DerivedData/giro2-r14-1; Swift not landed)

DancerPose.hips (optional, degrees the pelvis turns from the feet toward the chest at that pose, whatever the twist),
eased with the weight shift between poses, passed to Dissociation.limited as a floor under the capped turn
(soft max). giro.left, feet on the step line, hips 45 at F1:
- his foot at the hold: 0.0183 at 7.20 (the close);
- his foot (0.08, 0.12) at side landings: 0.0639 at 6.35; (0.07, 0.10): 0.0629 at 6.35; (0.08, 0.09): 0.0593 at 7.30;
- hips at F1 and F2 or F1 and F3: 0.0634 at 6.40.
Own feet unchanged from straight steps (follower 2 still held, 0.026).

## vals.turn alone, export DerivedData/giro2-r14-3 (HEAD f30e601 line, his foot (0.07, 0.10), pin 0.0644)

Kit: 325 tests, 1 failure, 128 known issues, 0 skipped. Own feet 61 held (HEAD 68; vals.turn follower 0 to 3 and 5 to
7 out, none added, no leader row). CLEARANCE-EXEMPT vals.turn 0.0644 at 3.85. The failure is
FeetMotionTests.freeFootPassesTheCollectPointAtSpeed, vals.turn follower m0, m3, m7 (leader rows pass at 0.122).
Main allowed the test edit: "widest" over the pivot window only (frames where the standing foot turns more than
0.01 deg a frame). With it m0 passes, m3 and m7 still fail. Frame trace of vals.turn m3 follower (100 frames):
the +173.5 pivot runs over frames 1 to 30 (pivotEnds 0.3); her free foot is 0.164 m from the standing ankle at frame
1, 0.140 at 15, 0.126 at 19, 0.080 at 31, 0.072 at 35, then steps out to 0.381. So about 120 deg of the pivot turn
with the foot not yet collected: a real fault, which the test catches by its own words. latePivot (solver) returns
nil here. Asked main whether to prototype a late pivot for these or hand it to the solver. vals.turn not landed.

## giro.left with the pelvis key, export DerivedData/giro2-r14-4 (HEAD e6ebd5f, after hand2-r14's f18e1b3)

DancerPose.pelvisTowardChest (optional, per pose, JSON pelvis_toward_chest): the pelvis turns from where the feet put
it toward the chest by that much whatever the twist, at most Dissociation.pelvisTowardChest (45), eased with the
weight shift between poses (CouplePoseSolver.solved passes it to Dissociation.limited as `toward`). Only
tango.giro.left follower 1 sets it (45). Her chest there is square on him (hand2-r14's GIRO_CHEST 90 cap), her feet
on the step line at 306.7, and the solved pelvis at -10.9: 42.5 toward him (the soft caps round 2.5 off the 45).
His free right at (0.07, 0.10) at her side-step landings.
Kit: 327 tests, 0 failures, 131 known issues, 0 skipped. Own feet 64 held (HEAD 67: giro.left follower 0, 1, 3 out,
none added, no leader row). Legs and the exemption: giro.left 0.0629 at 6.35, his right thigh to her right thigh,
pinned 0.0629 (main's ruling). The FeetMotion collected pivot test passes on HEAD's version for giro.left (pivoting
11; her m1 is not taken as a collected pivot with this content), so the pivot window edit goes with vals.turn.
Falsified (export DerivedData/giro2-r14-5):
- pelvis key switched off in the solver (toward 0): herHipsFaceHim... fails (pelvis 0.0 from the feet), partner
  legs fail (giro.left 0.031 at 4.30), the exemption pin fails (0.0305). Restored: pass.
- HEAD's giro.left JSON: herFeetFollowTheStepLine fails 5 issues (steps 0.23 across, side steps 0.47 off square),
  the hips test fails (key nil), own feet: exactly the 3 removed rows fail as real issues (follower 0 0.024, 1 0.027,
  3 0.028). Restored: pass.

## giro.left landed: bd49b7e

Gate export DerivedData/giro2-r14-4 (kit 327 tests, 0 failures, 131 known, 0 skipped; own feet 64 held, HEAD 67).
App unit suite on a fresh HEAD 370bdfa export plus the same files (DerivedData/giro2-r14-7): exit 0. (On the older
e6ebd5f export the app suite failed HumanFigureTests.sceneDrawsEachLessonsEmbrace, fixed on master by 3621c00.)
Committed through a temporary index because content2-r14 holds T10 hunks in OwnFeetClearanceTests.swift; my hunk
(3 rows out, a DG-181 comment above giro.left follower 2) was also applied to the working file.

## vals.turn: CouplePoseSolver.collectedPivot (main: prototype the late pivot; solver-r14 released)

StyleAction.pivotStarts (default 0). CouplePoseSolver.collectedPivot samples the movement 101 times with today's
timing; when the free foot rides the pivot collected (collectedThroughPivot, as the test classifies it) but is
outside collectedWithin while the standing foot turns, the pivot starts at the first sample inside 0.120 and ends
while still inside and early enough for pivotsWhileTheFootCarriesTheWeight (90 percent by t 0.42: end at most
start + (0.42 - start) / 0.82). Kept per movement. Probe over the whole library: only vals.turn m3 and m7 follower
change (starts 0.21, ends 0.45). FeetMotionTests: "widest" over the pivot window (frames where the standing foot
turns more than 0.01 deg), main's ruling. vals.turn declares chest_from_pelvis 90 (giro(straight=True) sets it), so
HumanRetargetTests.chestTurnsAtMostSixtyFromThePelvis admits vals.turn with the giros (it is the molinete to vals).
Export DerivedData/giro2-r14-6 (e6ebd5f base, giro.left and vals): kit 328 tests, 0 failures, 124 known, 0 skipped;
own feet 57 held. Legs vals.turn 0.0644 at 3.85 (pinned 0.0644), pelvis rate, grounding and level tests pass.
Falsified (export DerivedData/giro2-r14-9):
- collectedPivot off: windowed test fails vals m3 and m7 follower (foot outside the ankle while turning). On: pass.
- HEAD's unwindowed test with collectedPivot on: fails vals m0, m3, m7 (widest 0.164 to 0.381, the step out after
  the pivot). Windowed: pass.
- HEAD vals JSON: herFeetFollowTheStepLine fails on every vals step; own feet: exactly the 7 removed rows fail.
- HEAD HumanRetargetTests with the new vals: "vals.turn declares a chest to pelvis cap of 90".

## vals.turn landed: ddd8ad2

Gate export DerivedData/giro2-r14-10 (HEAD bfe37db, after content2-r14's 63a027f): kit 327 tests, 0 failures, 114
known issues, 0 skipped; own feet 55 held (HEAD 62); FEET-PIVOT late 0; collected pivots 14, none failing. App unit
suite on DerivedData/giro2-r14-8 (HEAD 208aa3c plus the same files): exit 0.
Still held under DG-181: tango.media.luna. With straight steps and his free foot collected behind him at any
offset tried, the worst is his STANDING left shin to her left shin, 0.0129 m at beat 2.55 (straight steps alone
0.0057 at 2.30, his right shin). His free foot cannot move it and the marks are T1's; no lever in the rulings.

## 2026-12-08: the 90 chest cap, measured on giro.left and vals.turn

Main's ruling: an explicit giro family list replaces the ".giro." guard, and a figure takes the 90 only where it
is measured to help. Measured on the same HEAD (c77e3ee) with the cap (export 11) and without it (export 12):

| figure | legs, 90 / 60 | her back hand worst, 90 / 60 | her arm at most, of reach, 90 / 60 |
|---|---|---|---|
| tango.giro.left | 0.0629 / 0.0629 | -0.0640 / -0.0640 m | 0.945 / 0.887 |
| vals.turn | 0.0644 / 0.0644 | -0.0640 / -0.0640 m | 0.907 / 0.883 |

The cap changes nothing on the legs or the hand, and straightens her arm, so both keep the 60 (giro(square_chest=False)).
Only giro.right takes it (its hand is 0.0364 m in front without it, over the 0.035 gate). giro.left's hips key still
works at 60: GIRO-HIPS F1 pelvis -10.9, chest 0, herHipsFaceHim passes.

Tests: HumanRetargetTests.giroFamily (giro.left, giro.right, media.luna, vals.turn), citing Fredosaurus giro and
Yang. BackHandTests now runs over all four family figures and pins giro.right's 90; media.luna, uncapped, is
-0.0640 m, arm 0.852.

Falsified (export 14, from export 13's tests): ochos.forward declaring 90 fails "tango.ochos.forward declares a
chest to pelvis cap of 90.0"; giro.right without its key fails both the 90 pin and the hand gate (0.0364 m).

Gate export 13 (HEAD c77e3ee): kit 327 tests, 0 failures, 114 known issues, 0 skipped; own feet 55 held. App unit
suite on export 13: exit 0.

Gate export 15 (HEAD 93474e7, after content2-r14's T11): kit 327 tests, 0 failures, 110 known issues, 0 skipped; own
feet 53 held.
