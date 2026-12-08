# body-r14 notes (round 14, DG-179 body side)

## 2026-12-08 baseline and crude probe

Probe test (scratch, not committed): DerivedData/body-r14-*/.../Motion/ProbeR14Open.swift, chest gap is the closest
approach of the two chest ellipses (content-r13's measure), apart is the floor distance between the body paths that
`Embrace.leanRoom` reads.

HEAD 0f5129d (export body-r14-1, kit 316 with the probe, 0 failed, 0 skipped):
- parada gap 0.000 to 0.064, apart 0.339 to 0.430; sacada 0.000 to 0.056, 0.299 to 0.422; sanguchito 0.000 to
  0.021, 0.217 to 0.401; ocho.cortado 0.000 to 0.007, 0.350 to 0.385; ochos.forward 0.000 to 0.026, 0.350 to 0.403;
  ochos.back and vals.ochos.back 0.000 to 0.110, 0.350 to 0.463. Lean 0 in all. lesson.embrace.open gap 0.201,
  apart 0.520, lean 10.

Crude probe (export body-r14-2): every follower foot of the 7 open figures, start included, pushed 0.12 m radially
away from the leader's feet midpoint of the same movement. Gap min: parada 0.103, ocho.cortado 0.114,
ochos.forward 0.112, ochos.back 0.113, sacada 0.033, sanguchito 0.000 (her foot between his). Apart 0.40 to 0.58,
so leanRoom (0 below 0.47, full from 0.50) switches the 10 deg lean on and off inside each figure.
Kit: 316 tests, 927 failure records (most are content: sequence continuity from the pushed start, marks).
Body side failures:
- everyOtherStepStandsUpright: every open figure now leans part of the time (by design of the move).
- openEmbraceFollowerHandOnUpperArm: her hand at 1.0 to 1.06 of his upper arm, 17 frames, all in the synthetic
  `apart(0.07)` frames (0.19 m beyond the hold in total), ocho.cortado, ochos.back, ochos.forward.
- openEmbraceLeaderHandOnShoulderBlade: 7 figures' beat 0 `apart 0.07` frames, hand not behind her back and at her
  shoulder line (-0.003 m below).
- openFiguresHoldTheOpenEmbrace: his hand in front of her back seam 2 frames (ochos.back widest).
- joinedHandsMeetPalmToPalm: his hand in front of her at sanguchito beats 3.61 and 9.03.
- a hand jumps 0.057 m in 0.01 beat (the lean switching on).

Crude probe upright (export body-r14-3: the 0.12 push plus `Embrace.openLean` 0): the lean is what lets the arms
reach at the open distance. Without it: his hand not behind her back in all 32 lesson.embrace.open frames (at her
shoulder line), his hand in front of her back seam 30 frames and in front of her 30 frames (ochos.back), her
hand past his elbow 34 apart frames, palm off the arm 9, the hand leaves the back in 112 of 3136 frames. So
dropping the lean is not a body option unless the arm model changes too.

Leaned chest gap (probe rings: each rig's chest ellipse at 0.05, 0.15, 0.25 m below its shoulder line, moved by
`HumanRetarget.leaned`, closest 3D approach). The flat gap ignores the lean:
- lesson.embrace.open: flat 0.201, leaned 0.104 (inside R9's 0.10 to 0.15 at the chests already).
- 0.12 push (export body-r14-2): leaned min parada 0.083, sacada 0.039, sanguchito 0.022, ocho.cortado 0.068,
  ochos.forward 0.077, ochos.back 0.082. Lean rate up to 93 deg per beat (sacada beat 6.80), 47 parada, 74
  sanguchito: the 0.47 to 0.50 ramp sits inside the band.
Sent to content-r14 (fit the leaned gap) and main (ruling on which reading).

## 2026-12-08 T15 arms landed (18eb961), T14 lean landed (2451f51)

Sources used (all from round 14 research, documentation/research/2026-12-08-round14-research.json, plus ANSUR):
- Her hand: "the follower grasping the leader's upper arm slightly above elbow level" (FWF e-book p.166,
  https://e-book.fwf.ac.at/api/object/o:2020/download); "the follower's hand rests on the leader's right biceps
  instead of the shoulder blade" (https://tanguito.co.uk/blog/getting-the-frame-right-3/). T15 reads slightly
  above as 0.05 to 0.10 m; drawn at 0.075 (was 0.35 of the arm, a drawing value).
- His hand: "about 6 inches under their armpit", at the side of her rib cage
  (https://tangotopics.com/topics-dictionary/open-embrace/). Armpit below the shoulder line from ANSUR II female
  means, downloaded and computed here (https://tools.openlab.psu.edu/publicData/ANSUR_II_FEMALE_Public.csv, 1986
  rows): acromial height 1335.1 mm, axilla height 1239.0 mm, so 0.096 m; total (0.0961 + 0.1524) x 1.118 = 0.278 m
  below her shoulder line. Unsourced: the rig's shoulder line taken as the acromion.
- Lean: "each partner is over their own axis" (T14, Wikipedia Figures of Argentine tango). Also found: "The more
  erect you and your partner are when you are in your embrace, the closer your feet are together"
  (https://mailman.mit.edu/pipermail/tango-l/2007-July/004516.html): lean grows with foot distance, no number.
  The lesson's 10 deg stays an unsourced drawing value (main's ruling).

Design: his hand blends blade (-60 deg, 0.06 below, Fredosaurus scapula, drawing values) to rib side (-90 deg,
0.278 below) by `HumanRetarget.openness`, the eased flat chest gap over `openChestGap` 0.127 (content-r14's
target). `HumanRetarget.chestGap` is content-r13's flat ellipse measure, now in the kit.
Lean: `Embrace.leanFrom` 0.503 (0.35 hold + 0.15 band top + 0.003 overlap), `leanFull` 0.52 (the lesson).

Measured:
- HEAD + T15 (export body-r14-5): his hand at her ribs is out of reach in all 32 lesson frames (gap 0.201
  leaned); it rides up to 0.158 m below her shoulders, at the seam. Her hand on the drawn spot 2993 of 2993.
- Gate T15 on HEAD 0f5129d+: kit 315 passed, 0 failed, 0 skipped, 93 known.
- Gate T14 on HEAD c35849d: kit 319 passed, 0 failed, 0 skipped, 90 known.
- Content patch (05:51) + T15 + T14 (export body-r14-7): every open figure lean 0, lean rate 0; flat min gap 0 at
  the hold, open peaks parada 0.124, sacada 0.127, sanguchito 0.117, ocho.cortado 0.102, ochos.forward 0.105,
  ochos.back 0.141; leaned peaks 0.104 to 0.146. Kit 318 tests, 11 issue records in 3 tests: sanguchito his hand
  3.8 to 7.0 cm in front of her back plane at beats 3.61, 4.06, 8.13, 8.58, 9.03 (handsRestOnThePartnersBack,
  openFiguresHoldTheOpenEmbrace), and OwnFeetClearance ocho.cortado F1 0.019 (content or solver).
  Sanguchito cause (DerivedData/body-r14-sang.txt): her chest at -140 against his 10 to 16 (150 to 156 relative),
  gap 0.088 to 0.115, her left side seam 0.53 to 0.57 m from his right shoulder, his reach 0.479. Sent to
  content-r14 (T12 band floor 0.025 lets the sanguchito open less, or her chest face him more).
- Before T14 on the content patch: leans up to 8.9 deg in ochos.back (apart 0.494), 2.6 to 3.6 in the rest.

Falsified:
- T15 her hand: fraction back to 0.35: openEmbraceFollowerHandOnUpperArm fails (3 of 2993 frames above the
  elbow). Restored: passes.
- T15 his hand: openness forced 0: openEmbraceLeaderHandFromBladeToRibs fails in all 32 lesson frames (hand
  0.058 m behind her side seam). Restored: passes.
- T14 on HEAD: constants back to 0.47 / 0.50: leanRoomGrowsSmoothlyWithDistance fails (room at 0.50 m apart).
  On the content patch the old constants failed everyOtherStepStandsUpright in 200 records; the new ones pass.
- Not falsifiable on HEAD: the `apart()` filter (only frames with chests within 1 cm get the extra 0.07 m);
  on HEAD both versions pass, on the content patch the old one adds 0.197 m open frames (her hand past the
  elbow at parada and sanguchito, 1.03 to 1.10).

## 2026-12-08 app unit suite, DG-180, open items

- App unit suite on 2e50ecd (T15 and T14 in; slot body-r14, export body-r14-app with main-r12ui's xcodeproj,
  derived data xcb-body-r14): xcodebuild exit 0, no failure printed. Counts not read: xcresulttool cannot
  write its cache under the sandbox (/var/folders T), so pass and skip counts are unconfirmed.
- DG-180 shin tab: the cause look-r14 names is `Skirt.shinProfile` (calf radius 0.115 all round), in Skirt.swift,
  which look-r14 owns; HumanFigure.swift draws no shin capsule of its own. Not touched here; asked main who takes it.
- T4 dissociation clamp: landed by clamp-r14 (ec5c604), not done here.
- Waiting on content-r14: the sanguchito open part (his hand 3.8 to 7.0 cm in front of her back at 5 frames on
  their patch), and the lesson if it moves into the band (leanFull 0.52 and the lesson lean tests follow it).

## 2026-12-08 lean tests moved off the lesson (3133dd8), DG-180 shin (eba8a90)

Lean tests (3133dd8, HumanRigTests only):
- ocho.cortado out of the open figures superset (T13). The lesson lean tests now lean a synthetic couple: the
  open lesson with the follower moved to 0.53 m apart (`leaningCouple()`), full open lean in every frame, worst
  hand miss 0.0000 m, pelvises at least 0.565 m apart; shoulder 0.0637 m forward for a 10 deg lean.
- everyStepStandsUpright skips `leaningLesson`, which content-r14's landing empties once the lesson stands at
  0.48 m (their working tree already carries that line).
- New leanIsContinuousInEveryStep: every bundled step plus the leaning couple, both roles, 0.01 beat steps,
  bound 0.2 deg. On HEAD: worst 0.0 deg. On content's 06:29 patch: sanguchito 1.02 deg at beat 9.16 (its
  movement 4 still at 0.52 apart); with 0.47 / 0.50 lean constants 0.99 deg at beat 9.31. Content's move of the
  sanguchito to 0.44 clears it.
- Gates: HEAD export 320 tests, before the leaningLesson set 128 failures all the lesson's 10 deg lean (expected);
  with the set, HumanRigTests 34 passed, 1 known issue (DG-176). Content patch: 323 tests, 23 failures, all
  sanguchito rows content is fixing.

DG-180 shin tab (eba8a90; Skirt.swift released to me):
- Measured the bundled meshes in the bind pose (scratch probe in an export): her shin vertex extents from the
  bone, tenths 0.05 to 0.95: front 0.016 to 0.054 (0.021 to 0.023 at 0.25 to 0.45), back up to 0.112, side up to
  0.070. His: front 0.036 to 0.062, back up to 0.106, side up to 0.077. The round 0.115 stood 0.098 m (her) and
  0.076 m (him) proud of the mesh in front. Source: the bundled mesh, as for the thigh profiles; no ANSUR column
  was needed (the CSV has calf circumference, no calf depth).
- Rendered the classic dress and no dress from her side, tango.pause beat 0, on HEAD and with the fix
  (DerivedData/body-r14-renders, cmp-side.png and zoom3.png): the bare leg has no tab; HEAD's skirt has a hard
  dark notch at the front just below the knee; the fix leaves the front edge continuous, a soft shadow at the
  knee where the thigh capsule ends (round 0.08 at the knee). Final look stays Sahil's (DG-154).
- Fix: shin as a circle of `shinProfile` about a centre `shinBack` behind the bone, away from the toes
  (Legs.toes: app from ball joints, kit from foot yaw; nil keeps a round shin of radius plus offset).
- Test: HumanFigureTests.shinCapsulesFollowTheCalf (both roles): 0 shin vertices outside from 0.1 to 0.9, front
  at most 0.018 / 0.017 m proud from 0.1 to 0.6 (bound 0.02). Falsified with the old round profile: fails at
  0.098 / 0.076 proud. skirtCapsulesHoldHerLegs now checks the thighs only.
- Gates: kit on HEAD 11daf90 plus Skirt.swift 322 passed, 0 failed, 0 skipped. App unit suite on e7cf47c plus the
  three files: exit 0, 329 tests counted from the xcresult (no failures listed).
