# giro-r14 notes (round 14, 2026-12-08)

DG-138, rulings T1 to T4 (agent-notes/research-r14.md) for her feet in tango.giro.left, tango.giro.right,
tango.media.luna and vals.turn.

## Probe (measured before any edit)

Probe: a Python script in the session scratchpad (giro/probe.py) that imports the generator. Each step line runs from
the collect point (standing ankle plus collectGap 0.08 m on the free foot's side) to the landing mark. The heading is
solved so the mark lies one collect gap to the free side and ahead (forward) or behind (back), or square to the side
(side). It is wound toward the turn (nearest to the last heading plus 90 times the turn's sign).

Hand check (T2, unit square, gap 0, feet on the corners (0,1), (-1,0), (0,-1), (1,0)): world headings 135, 315, 495,
495. Reproduced.

With gap 0 the probe gives content-r13's numbers exactly (giro.left -56.7, 183.4, 176.6, 3.4; vals.turn 96, -36,
-54, 144, 126; media luna 106, -24, -36), so it measures the same geometry. With the sourced gap 0.08, pivots per
travelling step:
- giro.left: -67.7 (entry), +194.4, +187.7, -7.6; after the entry they sum to +374.4. The close pivots +53.3 to face him.
- giro.right: -53.3, -194.4, +14.4, +7.7.
- media.luna: +124.7, -42.2, -54.6 going; then +54.6, +42.2 coming back; the close pivots -124.7. F3 ("back with
  your right") lands on the mark the right already stands on (both are the hold turned 120), so it is a weight change
  without travel. This is pre-existing.
- vals.turn: +125.5, -64.9, -83.5, +173.5, +154.9, -64.9, -83.5, +173.5.
Signs match T3 everywhere. The magnitudes are near T3's round figures for the giro and further off for vals.turn
(155 and 173 against 135; -65 and -83 against -45) and the media luna (-42 and -55 against -30). The collect gap adds
11 to 30 deg.

Start and end sides: read in the START frame (before the pivot, as collect then pivot and besideRoute read it),
every start is on the free foot's own side or in line beyond the toe or heel. Read in the end frame, every end is on
its own side, one collect gap out. Two T2 sub-claims do not hold as written. Read in the END frame, a back step's
start lies across (the left foot 0.586 m to her right after the 180 deg pivot). And side step starts lie in line
behind the heel or ahead of the toe, not only behind.

Chest to feet split with the chest square to his chest (180 + phi, the generator's hold convention), after straight
steps: giro.left F0 157.7, F1 and F3 53.3, F2 -44.3; giro.right F1 67.7, F3 -134.3; media luna F0 -64.7, F2 +152.1,
F5 -124.7; vals.turn forward steps 157.9, back -80.5, side 29.4. Under the T4 clamp of 45 + 60 = 105, her chest turns
off square by giro.left F0 52.7, vals.turn F2 and F6 52.9, media luna F2 47.1, giro.right F3 29.3, media luna F5 19.7.
Every other row needs no clamp. (My first message to main measured toward his axis from her centre instead: 104.4,
113.3, 126.3. Corrected.)

## Export 1 (DerivedData/giro-r14-1): HEAD plus giro pair and media luna JSON, plus the new test

316 tests, 82 failures, 0 skipped.
- Own feet: 10 held rows come clear (giro.left F0, F1, F3; giro.right F2, F3; media.luna F0, F1, F2, F4, F5). Still
  held: giro.left F2, giro.right F1 and F4, media.luna F6.
- New GiroStraightStepTests: the three re-authored figures pass. vals.turn on its HEAD JSON fails with 10 issues,
  which previews the falsification.
- Blockers, none fixable by content (the marks are HEAD's):
  - partnersLegsNeverMeet giro.left 0.010 m at beat 4.15. Probe (ProbeGiroR14 in the export): static at the end of
    F1, beats 3.9 to 4.2. Her pelvis follows her feet to -53.3 while her chest is near 0, so her left hip sits about
    0.07 m nearer him and her left thigh passes his right shin. Needs the T4 pelvis turn toward the chest (body-r14).
  - partnersLegsNeverMeet media.luna 0.006 m at 2.30 (F2): the beside route turns the still-extended free left with
    the -54.6 pivot, so it sweeps over his feet. Her free foot passes (-0.063, 0.02), on his standing foot, at 2.50.
    Needs collect before pivot (R1 order) in the solver (solver-r14).
  - HumanRetarget pelvisAndChestFaceTheRightWay 28 and mirrorKeepsLeftOnTheLeft 28: the pelvis passes 90 from the
    chest during the +194 pivots. Body clamp.
  - HumanRigTests.handsRestOnThePartnersBack giro.right beats 6.97 to 7.23. Body arms.
  - FeetMotionTests.freeFootPassesTheCollectPointAtSpeed media.luna m0 follower 0.254. Solver.
Nothing landed: JSON waits on body-r14's clamp and solver-r14's collect order.

## Main's rulings (2026-12-08)

- Pivots: the measured ones with collectGap 0.08 stand, not T3's round figures. Measured against T3: giro.left
  -67.7, +194.4, +187.7, -7.6 (T3 entry -45 to -57, then +180, +180, 0, 0); giro.right mirrored -53.3, -194.4, +14.4,
  +7.7; vals.turn per cycle +154.9 back, -64.9 side, -83.5 forward, +173.5 side (T3 135, 135, -45, -45, entry +125.5);
  media luna +124.7, -42.2, -54.6 and back +54.6, +42.2 (T3 150, 150, -30, -30). Unsourced: the vals.turn and media
  luna counter pivots (Fredosaurus gives those steps no pivot), and every pivot amount in degrees (main's geometry).
- Frames: the start is judged in the start frame, before the pivot (collect then pivot, as besideRoute reads it).
  T2's "read in the end frame" was wrong for back steps. Main corrects research-r14.md.
- Chest target 180 + phi clamped to 105 from the feet is accepted. Off square: giro.left F0 52.7, media luna F2 47.1
  (also vals.turn F2 and F6 52.9). Sourced as allowed: Fredosaurus "chest facing the leader as much as possible",
  Octavio and Ines "you do not need to face each other all the time".
- Media luna F3 (the right's "back" step lands on its own mark, no travel) is a pre-existing authoring question for
  DG-4. The chart stays as it is without a source.
- Landing: nothing partial. Each figure lands when its export is green on HEAD plus the body (clamp-r14, T4 clamp)
  and solver (solver-r14, collect before pivot) commits it needs. Patch handed to both: DerivedData/giro-r14.patch
  (JSON for the four figures plus GiroStraightStepTests; applies to HEAD) and DerivedData/giro-r14-generator.diff
  (author_steps.py, against the working copy that holds content-r14's hunks).

Still held after straight steps (causes NOT yet measured; the probe puts both marks on the free foot's own side,
start (-0.586, 0) in the start frame, end one collect gap out behind or ahead, so why besideRoute refuses them is open):
- giro.left F2 and giro.right F1: the back steps after the +-188 to 194 deg pivots.
- giro.right F4 and media luna F6: the closes, with the exit pivot to face him (+53 and -125) on the standing right.
Next: measure the refusal reason per row on the export, after solver-r14's collect order lands.

## Generator commit 6c9f8d4 (inert)

straight_steps, step_heading and chest_toward are in author_steps.py, with a straight= flag on giro() and media_luna(),
all off. All 26 figures regenerate byte-identical to HEAD. With the four flags on, the output is byte-identical to the
probed JSON. This frees the file for content-r14. Each landing commit flips one flag and regenerates.

## Export 2 (DerivedData/giro-r14-2): HEAD plus all four figures, plus the test (kit slot 2)

316 tests, 100 failures, 0 skipped.
- vals.turn own feet: 7 of 8 held rows clear (F0, F1, F2, F3, F5, F6, F7); F4 is still held. Across the four figures:
  17 rows cleared, 5 still held (giro.left F2, giro.right F1 and F4, media.luna F6, vals.turn F4), none added.
- GiroStraightStepTests passes on all four figures. Falsified: on export 1, where vals.turn was HEAD's JSON, the same
  test failed with 10 issues on vals.turn only.
- vals.turn new blockers: partnersLegsNeverMeet 0.052 m at beat 12.70, his right shin to her left shin, in F6 (forward
  left after the -83.5 pivot, beats 12 to 15). This is the same pattern as media luna F2 (a forward step after a side
  step with a large counter pivot), so likely the solver's pivot before collect (not probed yet). Margin 0.0520.
  HumanRetarget hips/chest invariants: 10 plus 10 more (vals beats 5.2 to 5.8 and 13.9 to 15.1).

vals.turn F6 probed (export 2, ProbeGiroR14, beats 11.9 to 13.3): her free left foot turns with the standing foot's
-83.5 pivot (both yaws 60.6 down to -9.0 over beats 12.0 to 13.0). It arcs from floor (0.103, -0.332) through
(-0.013, -0.094) at 12.70, past his right and left shins (legs 0.052 at 12.65 to 12.70), instead of going to the collect
point beside her standing right at (0.29, 0). Same mechanism as media luna F2: the pivot runs before the collect.
Solver (solver-r14).

## clamp-r14's T4 clamp on my JSON, and the giro.left F1 clash (2026-12-08)

clamp-r14 (not committed; export DerivedData/clamp-r14-4 on my export 1 content): past a 60 deg pelvis to chest twist
the pelvis turns toward the chest by the excess, at most 45 from the mean foot yaw, then the chest comes back to within
60. Worst splits after it: giro.left 58.8, giro.right -59.0, media.luna -58.8. Failures 82 to 25: both HumanRetarget
invariants cleared (56) and hands 2 to 1 (giro.right 6.97 left). The giro.left legs move only 0.010 to 0.013, because
the F1 end pose's split is 53, under the 60 cap. clamp-r14 tried "always turn the pelvis toward the chest up to 45":
giro.left 0.0615, but ochos.forward 0.041, sanguchito 0.052 and 39 failures. Rejected.

T16 opening probe (export 2, ProbeGiroOpen, giro() radius = HOLD_RADIUS + d, straight steps, HEAD body), worst legs:
- giro.left: d 0 0.0099 at 4.15; 0.01 0.0158; 0.02 0.0215; 0.03 0.0275; 0.04 0.0320 at 7.25; 0.05 0.0358; 0.06 0.0388.
  Opening by T16's 0.025 to 0.05 does not clear it, and past 0.04 the worst moves to the close at 7.25.
- giro.right: d 0 0.0675 (above its 0.0662 exempt pin), rising to 0.0927 at 0.06. It needs no opening.
So giro.left F1's end pose, her left leg trailing 0.586 m out across his right shin with her hips at the side step's
heading, has no content fix inside T1 to T3 and T16. It needs a ruling (main).

## Main's ruling (a): giro.left held, DEFER(DG-181)

giro.right lands on its own once clamp-r14's clamp is in and its hands row passes. giro.left keeps HEAD's JSON with
its straight flag off, held as DG-181: legs 0.010 with HEAD body, 0.013 with the T4 clamp; T16 opening 0.016 to 0.039
for d 0.01 to 0.06; the literal 45 toward the chest gives 0.0615 but breaks 39 tests. The open lead is a sourced rule
for a trailing side-step leg. media luna and vals.turn land when solver-r14's collect-before-pivot is in.
solver-r14 landed T6 (7014303), so in-line marks beyond the toe or heel now count as the moving foot's own side;
recheck the held rows on the next export.

## Export 3 (DerivedData/giro-r14-3): HEAD 2a964cc (T6, floor slides, throughToday 70) plus giro.right only

319 tests, 12 failures, 0 skipped. Own feet: giro.right F2 and F3 clear (the two "not recorded" rows); F1 and F4 stay
held even with T6. Partner legs pass. Left: HumanRetarget hips/chest 8 (beats 6.97 and 7.23, the F3 landing and the
close; clamp-r14's clamp clears these) and handsRestOnThePartnersBack 2 (6.97, 7.23; with the clamp only 6.97 was
left). giro.right lands when clamp-r14's commit is in and that hands row passes.

## clamp-r14's clamp on all four figures, and the giro.right hands row (2026-12-08)

clamp-r14 (export DerivedData/clamp-r14-6, HEAD d9ea97f, my four figures plus its clamp): 320 tests, 23 failures,
0 skipped. All 76 HumanRetarget issues clear; GiroStraightStepTests passes. Left: 17 own feet rows clearing (not
recorded), legs giro.left 0.013 (DG-181), media.luna 0.006 and vals.turn 0.052 (solver), the same three under
ClearanceMargin, hands giro.right 6.97, and the media.luna collect point. Its rule: the chest stays within 60 of the
pelvis, and only past a 60 twist does the pelvis turn toward the chest, by at most 45 from the mean foot yaw. My
authored torso (at most 105 from the feet) agrees, so no re-author is needed.
Note from clamp-r14: `git apply` inside DerivedData skips every path silently (it is a repo subdirectory). Apply
DerivedData/giro-r14.patch in an export with `patch -p1`. My --check ran at the repo root, so it was valid there.

giro.right hands row (export DerivedData/giro-r14-4 = clamp-r14-6 copy, F3 torso varied, handsRestOnThePartnersBack):
- F3 chest 105 from the feet (29.3 off square, as authored): 1 frame fails, beat 6.97.
- F3 chest 90 from the feet (44.3 off square): 3 frames fail, beats 6.71, 6.97, 7.23.
A chest nearer the feet makes it worse, and nearer square than 105 the clamp does not allow. So no content fix exists
inside the rulings; it needs an arm rule (body) or a ruling.

## giro.right hands row on HEAD with the T4 clamp (9a96831), export DerivedData/giro-r14-5

handsRestOnThePartnersBack, her left hand forward of his chest (limit 0.035), with the F3 landing torso varied. The
hand is on his back (-0.064) through beat 6.45 every time; only beats 6.71 to 7.23 move:
- F3 chest 105 from the feet (as authored, -150.7): 6.71 0.012, 6.97 0.048 (fails, body torso -145.8), 7.23 0.014.
- F3 chest authored square (-180; the clamp holds it at -150.7 at 6.97): 6.71 -0.049, 6.97 0.0352 (fails by 0.2 mm),
  7.23 0.003.
- F3 chest 90 from the feet (earlier, on clamp-r14-6): 3 frames fail.
No chest angle the clamp allows clears it, so it goes to body-r14 (the arm target for her back hand when her chest is
turned off him).

## Ready for landing (2026-12-08)

Main's ruling (a): clamp-r14 writes the arm rule for her back hand when her chest is off him; giro.right waits for it.
No known issue on a hand gate. Row removals for OwnFeetClearanceTests.throughToday are prepared as patches against
2a964cc. They go in only with each figure's JSON, because without it the rows would become real failures:
DerivedData/giro-r14-ownfeet-giro.right.patch (F2, F3), -media.luna.patch (F0, F1, F2, F4, F5) and -vals.turn.patch
(F0, F1, F2, F3, F5, F6, F7). Each landing also extends the round 14 sentence in the list's doc comment. Before
removing a row, recheck it on the landing export under the floor slide measure (d6039f5): giro.right F2 and F3 were
rechecked on 2a964cc; media luna and vals.turn rows were last measured before d6039f5.

clamp-r14 on the giro.right hands row (6.97): a reach limit, not an arm rule. At 6.95 her left shoulder is 0.509 m in
front of his chest's middle plane and 0.15 m to his right. Her arm reaches 0.474 at the drawing limit and 0.489
straight, so a hand at 0.035 or less in front of him is out of reach; on his flank the best is about 0.044. The
lever is how far in front of him her body stands at the F3 landing: about 1.5 cm nearer (shoulder 0.495, or under
0.48 at the drawing limit). Not run. Her F3 landing mark is her right's hold mark, fixed by T1 and GiroAxisTests,
so this needs main's ruling.

## giro.right radius try (main: toward Yang's 0.15 to 0.30, T17), export DerivedData/giro-r14-6

HEAD df51c0d + giro.right straight steps at giro() radius r (eased: the first step walks in, the last walks out), the
new test and the two row removals. The F3 landing is the last travelling step, back on the hold mark, so it does
not move with r. Only the F2 mark comes nearer.
- r 0.33 (full kit): 320 tests, 6 failures, 0 skipped. Hands 6.97 still fails; partnersLegsNeverMeet 0.020 at 6.20
  (his left shin to her right thigh); exempt pin 0.0202 against 0.0662; GiroAxisTests 3 rows 0.025 inside the hold.
- r 0.32 (hands and legs tests): hands 6.97 fails; legs 0.044 at 6.15.
- r 0.30 (hands and legs tests): hands 6.97 fails; legs 0.031 at 6.15.
None clears, so giro.right is held with giro.left under DEFER(DG-181), and nothing lands for either. The hands row
at the HEAD radius: 6.97 0.048 forward of his chest as authored, 0.0352 authored square, 3 frames at 90 from the
feet; clamp-r14's reach limit is her shoulder 0.458 to 0.509 m in front of him from 6.60 to 7.30, against a reach
of 0.474.

## solver-r14: collect before pivot does not clear media luna or vals.turn (2026-12-08)

solver-r14 (export DerivedData/solver-r14-g = HEAD f9f63cc + my patch, diff DerivedData/solver-r14-collectpivot.diff,
its notes d56f0f4). The free foot reaches the collect point first, rests there through the pivot, then steps out.
Legs: media.luna 0.006 to 0.008 (beat 2.35), vals.turn 0.052 to 0.008 (12.75), giro.left 0.014, plus continuity and
pelvis breaks. So the clash is where her collect point and shin sit against his legs, which the T1 marks fix, not the
sweep while extended. Not landed. My end marks lie exactly 0.080 beside the standing line (the collect gap, by
construction), outside T6's band of under 0.08, so T6 adds nothing; the 17 clears come from the one-side rule. Held,
not routed: giro.left F2, giro.right F1 and F4, media.luna F6, vals.turn F4.
So none of the four figures can land under the current rulings. Main asked to rule: hold all four under DG-181
(proposed) or a sourced change to the marks.

## Design note for the next design round: what geometry would let the straight steps land. DEFER(DG-181)

State kept: the helper is in author_steps.py at 6c9f8d4, flags off. The patches stay in DerivedData: giro-r14.patch
(JSON for the four figures plus GiroStraightStepTests; apply with `patch -p1` in an export), giro-r14-generator.diff,
and giro-r14-ownfeet-{giro.right,media.luna,vals.turn}.patch (14 rows). GiroStraightStepTests lands only with its
content. Straight steps alone clear 17 own feet rows; they are blocked by partner legs and one hand gate.

Floor plan positions at each blocked beat (metres, plan x right and y forward of the start hold; his axis, the
standing left, at (-0.06, 0); computed from the straight-step JSON):

1. giro.left, end of F1 (side step), beats 3.9 to 4.2, legs 0.010 (0.013 with the T4 clamp). Her right stands
   at (-0.06, -0.35) behind him, and her left trails on its F0 mark (-0.41, 0.12), 0.586 m away. Her feet head 306.7,
   so her left hip (plan, 0.09 off the pelvis) sits at (-0.114, -0.278), against (-0.150, -0.350) with HEAD's 360
   heading. Her hip to foot line passes his right ankle (-0.18, 0) at 0.113 m in plan (0.143 with HEAD's hips), and the
   thigh meets his right shin. Needed: about 5 cm more at the thigh. In plan that is her left hip back to about
   HEAD's place, or the trailing foot off his right side. Opening the circle (T16) gives only 0.016 to 0.039 for d
   0.01 to 0.06.
2. giro.right, F3 landing, beat 6.97, hands gate. Her chest is turned 29 to 34 deg off square (T4 clamp). Her left
   shoulder stands 0.458 to 0.509 m in front of his chest plane from 6.60 to 7.30; her reach is 0.474 at the 0.97
   drawing limit (clamp-r14). Needed: her shoulder about 3 cm nearer his chest plane at that landing, or her chest
   nearer square there. The landing is her right's own hold mark, so neither the eased radius (0.33, 0.32, 0.30:
   legs 0.020, 0.044, 0.031) nor the chest (square gives 0.0352 against 0.035) reaches it.
3. media.luna F2 (forward left), beats 2.0 to 2.6, legs 0.006 (0.008 with collect before pivot). Her standing
   right is at (-0.363, -0.175) and his feet at the hold turned 120 to 180. The collect point after the -54.6 pivot is
   (-0.292, -0.138), 0.178 m from his right ankle and 0.270 from his left. Before the pivot it is (-0.353, -0.096),
   about 0.31 from both. The clash is her left shin against his right shin at the collect. Needed: about 5 cm more
   shin room. As an estimate, not run: the collect after the pivot about 0.23 m or more from his right ankle.
4. vals.turn F6 (forward left), beats 12.0 to 13.0, legs 0.052 (0.008 with collect before pivot). Her standing
   right is at (0.290, 0.000) and his torso 270 to 315. The collect point after the -83.5 pivot is (0.216, 0.031),
   0.224 m from his right ankle; before the pivot it is (0.251, -0.070), about 0.32 from both. Needed: about 1 cm
   with the swept path today, about 5 cm with a collected pivot (estimate, not run).

Sourced rules that collide here:
- T1 (Fredosaurus square, TangoBreath corners, MIT equidistant; GiroAxisTests): her marks stay on the hold circle at
  0.355, and every travelling step lands a foot 180 deg round him. In the media luna and vals.turn forward steps
  this puts her standing foot at the side of his right foot when she collects.
- T2 and R1 (collect beside the standing ankle, collectGap 0.08 from ANSUR, then a straight step): the collect point
  lies 0.08 on the free side, here the side toward his feet in all three leg cases.
- T3 pivots of -54.6 (media luna) and -83.5 (vals) turn that side further toward him; they follow from T1 and T2.
- T4 (chest within 60 of the pelvis, pelvis at most 45 toward the chest, Myers): caps the chest at 105 from the
  feet. That leaves giro.right's chest off square, which costs the hand its reach.
- T17 (Yang, radius 0.15 to 0.30): points inward, which makes all of the above tighter. That is why HOLD_RADIUS
  0.355 stands.
- Hard gates: partner legs 0.06 and the 0.072 margin (an unsourced floor, R9), and the hands-on-his-back 0.035.
Leads for the next round, each needing a source before any edit:
- (i) A larger circle only during the media luna and vals forward steps. T16's opening is sourced only for the
  giros, and measured on giro.left it does not clear.
- (ii) A smaller collect gap during the pivot (heels together, Tanguito, FWF "ankles close"). Fewer than 0.08 m
  between centrelines moves the collect point away from him by up to about 0.04, which is short of the 5 cm alone.
- (iii) Her collect on the side away from him for those steps (a counter-rotated collect). Needs a technique source.
- (iv) For giro.left F1, a sourced rule for a trailing side-step leg (hip not turned to the feet before the next
  pivot).
- (v) For giro.right, her hand on his flank when her chest is turned off him (main has ruled out loosening the gate
  for this round).

## giro.right landed: 28a5d46 (after clamp-r14's back hand rule a7c45c1)

Export DerivedData/giro-r14-7 (HEAD 076955a + giro.right straight steps + GiroStraightStepTests for giro.right + two
rows out of throughToday): kit 322 tests, 0 failures, 0 skipped, 88 known issues (HEAD 90); own feet 564 movements,
68 held (was 70). App unit suite (DanceGuruTests on the iPhone simulator, test slot, bare xcodebuild): exit 0.
Falsified: with HEAD's giro.right JSON in the same export, GiroStraightStepTests fails with 5 issues (side steps not
square, back and forward steps 0.35 across). The two removed rows come back as real failures (giro.right follower 3
0.034 into the standing foot at 6.55). Run: 75 issues, 68 of them known. Restored, green.
Commit made through a temporary index (GIT_INDEX_FILE), because content-r14 holds unstaged hunks in author_steps.py.
Only my hunk went in (straight=True on giro.right, DEFER(DG-181) comment on giro.left); content-r14 was told to take it
into its working copy before its own commit.
Still held under DG-181: giro.left (legs 0.010), media.luna (0.006), vals.turn (0.052). Design note above.
