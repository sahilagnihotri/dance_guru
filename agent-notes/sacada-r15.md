# sacada-r15 notes (round 15, 2026-12-08)

Queue: DG-179 chest overlaps (sacada m2, sanguchito m3), DG-187 sanguchito exit, DG-185 ocho family T5 rows.
Owned: scripts/content/author_steps_sacada.py, open_embrace.py, tango.parada/sacada/sanguchito JSON, their rows in
OwnFeetClearance, OpenEmbraceDistance, StraightStep, SacadaFamily, ClearanceMargin tests.

## 2026-12-08: start (HEAD 767594c)

author_steps_sacada.py reproduces tango.parada, tango.sacada and tango.sanguchito byte for byte (cmp on a scratch
generation). Probe: DerivedData/sacada-r15-probe/ProbeS15.swift (export only; chest gap per 0.05 beat as
OpenEmbraceDistanceTests.gap, flat and grounded legs, own feet rows under 0.01 by worstDrawn), reading JSON from a
STEPS dir so candidates need no rebuild. Candidate generator: DerivedData/sacada-r15-probe/gen.py (env overrides).

## 2026-12-08: research (sources read)

Exact quotes read from the raw page text (downloaded HTML, tags stripped):
- Tanguito class notes 29 Apr 2015, https://tanguito.co.uk/blog/tango-class-video-notes-29042015/
  - Beginners, followers: "After the leader sandwiches your foot, don't move until you feel he's "calling you forward".
    Then, make sure you sandwich his foot too, before going over. Your heels and knees should be together, weight
    should be on the left leg. When going over his foot, first point your foot, and lift your leg keeping your knee
    away from him (for modesty, style and safety!). When stepping, make sure you step close to him."
  - Beginners, leaders: "At the sandwich, try and close your heels to create a nice-looking, tidy sandwich."
  - Intermediates, leaders: "At the sandwich, when you go back with your right leg, try and step a bit in a diagonal /
    back direction to lead the follower to sandwich you with her left leg, hence doing a back cross."
  - Intermediates, followers: "Try and back cross as tidily as possible, with his foot in between yours."
- tangostudent, https://tangostudent.blogspot.com/2018/05/back-sacadas-for-leaders-and-followers.html
  - "The Leader's embrace opens." "Leader creates space with the embrace so the Follower can remain on axis as she
    rotates." "The Follower's left arm slides around the Leader's back so she enables closeness as the Leader does his
    sacada." "Leader can "cheat to win" by stepping diagonally (do back cross step instead of back open step) when he
    sacadas" (back sacadas, not our forward ocho sacada).
Read through WebFetch (a small model extraction; fredosaurus.com refuses a plain download, mod_security), so to be
checked before they are cited as exact:
- https://fredosaurus.com/tango/sacada/: "The W should make as large a Front Cross as the lead allows. It looks
  better and leaves room for the leader's foot." "MR should be pulled back enough to leave room for WL to come thru."
  "The foot of the leg receiving the sacada must be in the process of leaving the floor so that it has no weight on it."
- https://fredosaurus.com/tango/pasada/: "Most frequently the follower steps over the leader's foot to be in front of
  the leader." "The follower's pasada step should be around the leader, not directly forward."
- https://fredosaurus.com/?p=28: "MRin Parada WLout > ML Sanguchito WL > MR BCross > WR Pasada." (also returned by a
  separate search summary).
- https://fredosaurus.com/?p=137: "The follower's right is led to a stepover/pasada."
- Parada: no page read gives her chest or a dissociation amount (fredosaurus parada, p=28). Sacada exit: no pivot
  amount on any page read ("If the sacada is on the follower's outside, a front boleo typically follows.").

## 2026-12-08: DG-179 chest overlaps measured and cleared

Probe on HEAD (export sacada-r15-0): sacada settles m2 -0.020, open part least -0.027 at 5.50 (beats 5.05 to 6.45
overlap); sanguchito m3 settles 0.001, frames 5.70 to 5.95 at -0.006. Outside the tested open parts (recorded, not in
scope): sanguchito m0 settles -0.043 (her chest at 190 in the close hold, 0.30 to 3.10) and m6 -0.069 (her pasada,
9.45 to 11.95, while the embrace closes); the close hold itself reads -0.005 everywhere.

Sacada levers (settled m2, least over beats 2 to 8):
| change | m2 | least | note |
|---|---|---|---|
| her chest 70 or 80 (toward him) | -0.030, -0.029 | | worse: her chest ellipse sits 0.0566 ahead of her hips |
| his chest -95/-90 | 0.003 | -0.009 | |
| his chest -105/-100 | 0.011 | -0.005 | |
| + her chest 130 | 0.024 | 0.007 | her chest off him, rejected |
| her R2 radius 0.45 or 0.48 | no change | | open_embrace resets her weighted foot to OPEN_APART |
| his landing 0.095 short (was 0.06) | -0.038 | | worse |
| her cross at 0.50 apart (apart {1: 0.50}) alone | -0.008 | -0.012 | m1 0.143 |
| 0.50 + his chest -90, -95, -100, -105 | 0.009, 0.015, 0.020, 0.023 | 0.004, 0.008, 0.012, 0.015 | |
| 0.52 | | | the lean starts at 0.503: m1 reads 0.076 |
His chest -95 kept on movement 3 put his right hand 0.053 in front of her back at 6.97
(openFiguresHoldTheOpenEmbrace 0.035); -70 there passes. Chosen: cross 0.50, chest -100 then -70, SACADA_A5 re-solved
48.5 to 51.2 (StraightStepTests: 48.5 reads 2.68 deg off on the new marks).

Sanguchito levers (settled m3, least over beats 4 to 9):
| change | m3 | least | note |
|---|---|---|---|
| his chest 55 to 70 in the sandwich | 0.005 to 0.006 | 0.0015 to 0.0033 | saturates |
| her back step 0.46 from his left (m1) | 0.020 | | his hand 0.037 in front of her back at 4.06 (fails, as content-r14 found) |
| 0.45 | 0.014 | 0.011 | same hand failure, 0.0369 |
| his left at 260, 265, 270, 280 deg round her ankle (255 before), chest 60 | 0.015, 0.026, 0.035, 0.052 | 0.012, 0.022, 0.022, 0.022 | 270 adds own feet follower 5 (0.009 into); 280 more |
| 265, chest 45 kept | 0.021 | 0.0145 | grounded legs 0.0809 (0.0726 before); own feet follower 5 clears (0.001 before) |
Chosen: SAND_IN (265, 0.12), chest unchanged; SAND_LA6 re-solved 292 to 302 for the moved pasada mark.

Test: OpenEmbraceDistanceTests contact poses take T12's contact floor (gap at least 0, "floor 0 at contact beats")
instead of withKnownIssue on the band, and the frame check holds every frame. Falsified: HEAD's sacada and sanguchito
JSON with the new test fails (sacada m2 -0.0204 at a contact pose; sacada frames 5.05 to 6.45 down to -0.027; sanguchito
frames 5.70 to 5.95 down to -0.0058); the new JSON passes.
Gate (clean export of HEAD bb664df plus DerivedData/sacada-r15-dg179.patch, kit slot held): 327 tests, 0 failures,
0 skipped, 73 known issues; own feet 53 held. App unit suite (test slot): 329 tests, exit 0.
Settled after: sacada m0 0.111, m1 0.143, m2 0.020, m3 0.147, m4 0.144, least 0.0121 at 5.50; sanguchito m1 0.079,
m2 0.072, m3 0.021, m4 0.054, m5 0.054, least 0.0145 at 5.80.

## 2026-12-08 DG-187 sanguchito exit: held, two rulings needed

Probe ProbeS15, own feet rows under 0.01 m (negative is into the standing foot), legs flat and grounded, chest gap as she steps over (m6).

| Candidate | Change | Own feet rows | Legs flat / grounded | m6 chest |
|---|---|---|---|---|
| HEAD | | L2 +0.002, L4 -0.041, F6 -0.034, F7 -0.017 | 0.0834 / 0.0809 | -0.041 |
| E5/E7 | his right 0 at the sandwich, -20 landing back | F6 -0.034, F7 -0.017 | 0.0834 / 0.0607 | -0.041 |
| E1, E4, E6 | his right 10 to 20, landing 0 to 10 | L4 +0.003 to +0.008, others stay | grounded 0.0600 | -0.041 |
| D1 | her pasada with a collect | F6 +0.009 | 0.0088 (fails) | |
| D2, D3 | pasada vias | F6 -0.020, -0.013 | 0.0834 | |
| H1 to H6 | her left 265 to 275, right closed crossed behind it, pasada straight forward from there | F5 -0.024 at 270 | | -0.025 to +0.015 |
| K3 (proposed) | his right 0 / -20; her left 280, right closed 0.11 back and 0.075 to the left of it, pasada 0.30 straight forward | F7 -0.035 only (L2, L4, F6 clear) | 0.0834 / 0.0607 | +0.043 |
| N1 to N6 | her left steps forward and the pasada runs on her collect line (T5) | F7 -0.017 | 0.012 to 0.038 (fail) | -0.12 to -0.14 |

K3 clears leader 2, leader 4 and follower 6, and the m6 chest overlap. Follower 7 (her pivot to face him) deepens from 0.017 to 0.035 m and stays held; four landing variants for her left did not move it (M0 to M3). The full kit on a clean 873c3e9 export with K3 ran 327 tests with 2 failures:

1. StraightStepTests tango.sanguchito follower 6: 39.2 deg off straight from the collect point. In K3 the pasada starts from her crossed right, not from the collect point.
2. SacadaFamilyTests sanguchitoSandwichesHerFootThenHersSandwichHis: "her right never closes beside his left foot", which wants her right within 0.18 m of his left ankle. In K3 it is 0.207 m away, beside his toes. Moving it nearer clips her own left heel (follower 5).

Why T5 and the clearances conflict here: her standing left stands on his foot, 0.12 m along it, so the collect point 0.08 m from her ankle always lies on or beside his foot, near his shin. Any pasada that runs through the collect point crosses his foot there, and the legs come to 0.012 to 0.038 m (D1, N1 to N6), under the 0.06 m gate. Fredosaurus pasada (WebFetch, quote not yet checked): "The follower's pasada step should be around the leader, not directly forward."

Rulings asked of main:
- (a) take tango.sanguchito follower 6 out of the T5 rows, since the pasada starts from a crossed close and not from a pivot;
- (b) let "beside his left foot" in SacadaFamilyTests mean within 0.21 m of his ankle, or measure from his foot rather than his ankle.

The patch is kept at DerivedData/sacada-r15-dg187-k3.patch (generator, JSON, throughToday). Nothing of it is in the tree.

## 2026-12-08 DG-187 landed (K3 with a bowed pasada)

Main's rulings, applied in this commit:
- (a) tango.sanguchito follower 6 leaves StraightStepTests. Her pasada starts from her own sandwich of his foot. Tanguito ?p=19881: "Then, make sure you sandwich his foot too, before going over".
- (b) SacadaFamilyTests measures "beside his foot" from his foot centreline, heel to toe (CouplePoseSolver.footBack, footAhead), still under 0.18. K3 is 0.095 m from it. From his ankle it is 0.207 m, which failed.

Pasada bow: fredosaurus.com/tango/pasada/ "The follower's pasada step should be around the leader, not directly forward." Two WebFetch reads returned the same text, curly apostrophe included. I measured bows of 0.03, 0.05 and 0.08 m away from his standing leg; every probe number matched the straight path. Landed at 0.05 (unsourced size).

Results against HEAD:

| Measure | HEAD | DG-187 |
|---|---|---|
| leader 4, his back step | 0.041 m into | clear |
| follower 6, pasada | 0.034 m into | clear |
| leader 2 | 0.002 m clear | clear, not under 0.01 |
| follower 7, her pivot (held) | 0.017 m into (pin 0.010) | 0.035 m into, pin updated |
| legs | 0.0834 flat, 0.0809 grounded | 0.0834 flat, 0.0607 grounded |
| DG-189 m6 chests | -0.069 at close, -0.041 settled | +0.043 settled |

Gate on a clean 24af0fb export plus the five paths:
- Kit: 329 tests, 0 failed, 0 skipped, 63 known.
- Own feet: 43 held, from 45.
- App unit suite: passed.

Falsified: with HEAD's sanguchito JSON in the gate export, OwnFeetClearanceTests fails on leader 4 (0.041) and follower 6 (0.034). StraightStepTests passes on HEAD's JSON, since follower 6 left its rows. The ankle-measured SacadaFamily check failed on the new JSON at 0.207, as seen in the first K3 kit run.

## 2026-12-08 DG-185 part 1: parada F4 (pasada) straight

Source: fredosaurus.com/?p=28, "Follower dissociates more and keeps chest toward the leader as much as possible". Main relayed it as verbatim (HTTP 200). I read it as "her chest as near him as T4's 105 from her feet allows".

For each row, the standing angle T5 needs (t5solve) and the chest that angle needs:

| Row | T5 standing | Chest needed | Result |
|---|---|---|---|
| parada F0 | right 46 (turn -134) | 151 (41 off him) | not tried, see below |
| parada F1 | left 268.3 | 163.3 | new own feet row follower 1, 0.035 m into, and FeetMotion freeFootPassesTheCollectPointAtSpeed fails (163 deg turn does not slow) |
| parada F4 | right 65.7 | 170.7 | landed: straight, own feet follower 4 cleared |
| sacada F1 | left 238.7 | 133.7 | blocked: foot_routes.py ROUTES lists sacada follower 1 for a beside route, which no longer exists, so the generator raises. Not my file; asked main |

Parada F0 as a back step needs standing right 268.6 (turn +88.6) with the chest left at 192.5. Feet would be 76 and 104 off her chest. fredosaurus.com/tango/parada/ says "This covers only the parada from the follower's back cross (eg back ocho)", but the figure would become a back-ocho parada with new cues. That is proposed to main, not done.

Landing gate on a clean 558356b export plus my four paths:
- Kit: 329 tests, 0 failed, 0 skipped, 62 known.
- Own feet: 42 held, from 43.
- App unit suite: passed.

Falsified: with HEAD's parada JSON, StraightStepTests parada 4 is -22.56 deg off, and OwnFeetClearanceTests parada follower 4 is 0.030 m into.

## 2026-12-08 DG-69 shod rows in my figures

Shod overlay: DerivedData/content-r13-probe/shod.patch (HumanRig and OwnFeet hunks applied; the FootAngleTests hunk rejected and was deleted, per the heels-r15 recipe).

Shod own feet failures on f47e9c3, my figures only:

| Row | Depth | Beat |
|---|---|---|
| sacada F1 | 0.006 m into | 2.62 |
| sacada F5 | 0.010 m into | 8.73 |
| parada F4 | 0.001 m into | 6.73, new with f47e9c3's straight pasada |

Fix: her free left passes one via point 0.10 m out beside her standing right ankle, instead of the solver's 0.08 m collect point (BESIDE_VIA). The 0.10 is unsourced.
- Shod: parada F4 and sacada F5 clear. Sacada F1 is still 0.006 m into; it is foot_routes.py's lane, and goes with the sacada F1 T5 work.
- Shod full kit: no failure in parada, sacada or sanguchito. The remaining failures are ORT legs 0.057, the five.step level, giro.right margin 0.0658 and cortado F0 0.004, none of them mine.
- Bare full kit on f47e9c3 plus this: 329 tests, 0 failed, 0 skipped, 62 known.
- App unit suite: passed. xcodebuild printed two empty "SwiftCompile failed with exit code 0" lines, then ran the tests, and the command exited 0.
- Falsified (shod): HEAD's JSON fails parada F4 at 0.001 and sacada F5 at 0.010, from the first shod run above. The bare kit has no test that sees it; only the shod overlay does.

## 2026-12-08 DG-185 part 2 and DG-69: sacada F1 straight, and clear in heels

Main granted the foot_routes.py edit. I removed the ROUTES entry for tango.sacada follower 1 (the beside lane) and left a comment in its place.

- F1, her right steps forward across him: standing left 238.7, was 210 (t5solve). Her chest is 133.7, was 125: 105 from her feet, "as much as possible" (?p=28).
- His hand: with his chest at -55 on F1, his right hand sat 0.047 to 0.051 m in front of her back at beats 3.87 to 4.26 (HumanRigTests, 0.035 allowed). At -65 it was 0.073. At -45 and -35 the hand stays on her back. I landed -45, the nearest to the old value.
- Shod: straight with no via, F1 was 0.013 m into her standing foot, against 0.006 by the old lane. A via 0.10 m out left 0.003; at 0.12 m it clears (BESIDE_VIA sacada1).

Bare gate on a clean 747045f export plus these files: kit 329 tests, 0 failed, 0 skipped, 62 known. Own feet held 42. The app unit suite passed. HEAD has since moved only in TODO.md and Fixed.md (f1908b2).

Shod own feet in my figures: none left. The shod full kit's remaining failures are ORT legs, the five.step level, giro.right margin and cortado F0, none of them mine.

Falsified: with HEAD's sacada JSON, StraightStepTests sacada 1 is 27.4 deg off.

Left in DG-185:
- parada F1 is held (main's ruling);
- parada F0 becomes a back-ocho parada (main's ruling), next.

## 2026-12-08 DG-185 parada F0 as a back-ocho parada: two candidates, neither landed

F0 is her left stepping back, straight from the collect point: her standing right turns to 268.6 (+88.6) and her chest stays at 192.5. The generator now takes this from PARADA_F0. The knob reproduces HEAD byte for byte; it is uncommitted in the tree.

- P1 keeps F1 as authored (230, 153). The bare kit fails own feet on parada follower 1, 0.019 m into at beat 2.69.
- P2 makes F1 a straight back cross: standing left 71.6, pivot 163, T5 rows F0 and F1. The parada follower 0 own feet row clears. FootPathTests.footRestsWhereItTurnsBack then fails on parada m1, slowest 0.055 of its fastest (under 0.015 is needed).
  - Why: the free right reverses at the collect point while her standing left pivots 163 degrees. The test puts the collect point at the start angle, where the turn is about 179.9. The solver's knot turns with the pivot, so the path never quite turns back and the FootPath turn-back floor never reaches full rest.
  - FootPath and the solver are not my paths.
- P3 makes F1 a straight forward step (standing left 268.3, chest 163.3, 105 off her feet).
  - Bare: kit 329 tests, 0 failed, 0 skipped, 61 known; held 41.
  - Shod: only the failures that are not mine (ORT legs, five.step level, giro.right margin, cortado F0).
  - But F1 is then a forward step, and the parada lands on it. That is a front-ocho parada again, so I do not read it as meeting the ruling.

Waiting on main: P3 as it stands, or P2 with a solver change (the collect knot rests through the pivot) from whoever owns FootPath.

## 2026-12-08 DG-185 parada P3 landed (main's ruling)

- F0: her left steps straight back. Her standing right is at 268.6 and her chest at 192.5.
- F1: her right steps straight forward across him into the parada. Her standing left is at 268.3 and her chest at 163.3.
- Source: fredosaurus parada page, "Pivot (eg in a front ocho) is a common place to Parada".
- Cues and teaching text now describe what is danced (listed in the commit).
- The own feet row parada follower 0 is gone; StraightStepTests gains rows parada 0 (back) and parada 1 (forward).

Gate on a clean HEAD export:
- bare kit 329 tests, 0 failed, 0 skipped, 61 known;
- own feet held 41;
- app unit suite passed.

Shod: same geometry as P3 in sacada-r15-s, which shows only the failures that are not mine.

Falsified with HEAD's parada JSON:
- F0 is 97.2 deg off straight and its landing foot is not along her hips;
- F1 is 36.7 deg off straight;
- own feet F0 is 0.034 m into.

Recorded as a lead, not worked: P2, the back cross into the parada. It fails FootPathTests.footRestsWhereItTurnsBack (0.055 against 0.015) because the solver's collect knot turns with a 163 deg pivot.

## 2026-12-08 Final summary, standing down

Round 15 landings:
- 4f1b5b3: DG-179.
- acf55db: DG-187, the sanguchito exit.
- f47e9c3: parada F4.
- 747045f: parada F4 and sacada F5, clear in heels.
- b0c0eba: sacada F1, straight and clear in heels; foot_routes sacada follower 1 entry removed.
- This commit: parada F0 and F1 straight (P3).

Own feet held rows went from 43 to 41.

Open:
- DG-189 sanguchito m0, chests -0.043 m in the close hold. There is no sourced lever and main ruled to leave it open.
- Parada P2's FootPath turn-back is a lead only.
- Parada F1 needs nothing more, since P3 straightened it.
