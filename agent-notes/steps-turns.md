# steps-turns (DG-65, new tango turns and traspies)

## Baseline

swift test before any change: 150 tests in 18 suites passed, 0 skipped.

## Giro to the right (tango.giro.right)

- `giro()` in `scripts/content/author_steps.py` takes `direction="left"|"right"`. Regenerating rewrites the 13 old files byte for byte.
- Eight steps of 45 degrees clockwise, cycle side, back, side, forward. The leader turns on his left foot.
- Minimum leg clearance 0.072 m at beat 1.10, leader right shin to follower left thigh (swift and the Python port agree). For comparison giro.left 0.074 m, basic8 0.062 m.
- GiroAxisTests now runs over both directions: chest turns monotonically in the turn's sense and ends 360 degrees on, her standing foot stays on the hold radius, each step turns 45 degrees with the right cycle words and feet, one step per count.
- Tests: 150 passed in 18 suites, 0 skipped.
- Falsified: generated giro.right with `direction="left"`. The run failed with 25 issues, all on the giro.right cases (chest direction, final chest angle, cycle words, 45 degree sign). Restored, the suite passed again.

## Media luna (tango.media.luna)

- Dance Central's there and back version, because the validator needs no net turn. She goes back L, side R, forward L to his left side (quick, quick, slow, the couple turned 180 degrees), then back R, side L, forward R home (quick each) and closes L without weight. Four counts. He pivots on his left foot as in the giro. Steps of 60 degrees are the app's choice; sources give no angle.
- `hold_turned(phi)` turns the whole start hold about his standing left foot.
- Minimum leg clearance 0.077 m at beat 5.35, leader right thigh to follower left thigh.
- New test file `TangoFigureTests.swift`, test `mediaLunaGoesHalfWayRoundToHisLeftAndBack`: her cue words and feet, QQS timing, his chest 60/120/180/120/60/0, her standing foot on the hold radius and in front of his chest.
- Tests: 152 passed in 20 suites, 0 skipped.
- Falsified: stopped the slow forward step at 150 degrees. Only the new test failed (chest sequence), 1 issue; the generic tests did not notice. Restored, all pass.

## Ocho milonguero (tango.ocho.milonguero)

- Entry and exit are the cross system walk's (side step right, his solo weight change; after the ochos his solo weight change, his left forward in front of her, close). Four lazy ochos, one per count; 8 counts in all.
- During the ochos he walks straight forward on his tracks (right 0.48, left 0.36); her feet zigzag 0.06 m either side of her centre line 0.42, so each back step lands crossed behind the standing foot. No pivot: torsos 0 and 180, her feet stay at 180.
- First draft put her centre line at 0.30, which left her first ocho directly behind her left foot, not crossed. The new test caught that on paper before it ran; the centre line now runs through her left foot's side step mark plus the crossing.
- Steps 0.25 m. A sweep with the Python port: 0.30 m steps with any crossing drop to 0.052 m or less (his left shin to her right shin as his left passes her trailing right); 0.25 m and below clear.
- Minimum leg clearance 0.060 m at beat 15.00, the final hold itself (the crosswalk and the hold measure the same).
- Test `ochoMilongueroCrossesHerFeetWithoutPivoting`: cross system during the ochos, her right foot at least 0.1 m to the leader's right of her left (crossed), her centre on one line, no chest or foot turn, 8 counts.
- Tests: 153 passed in 20 suites, 0 skipped.
- Falsified: `cross=-0.06` (her feet straight back, uncrossed). The new test failed 4 times, once per ocho; restored, all pass.

## Salida cruzada (tango.salida.cruzada)

- The basic eight with counts 3 and 4 in cross system. Counts 1 and 2 as in the basic eight, his solo weight change on the and of count 2 (side step 1 beat, change 1 beat, Howcast "one, two, change weight, three"), counts 3 and 4 on the same feet with his left outside her right, count 5 he closes without weight while she crosses, counts 6 to 8 are the basic eight's. 16 beats, 8 counts, beginner.
- First draft kept the basic eight's tracks (his side step to 0.42, her count 4 right on the basic eight's diagonal). It cleared legs only by 0.061 m, and two rig tests failed: the leader's right forearm went into her chest ellipse at beat 6.19 and the joined hands came to 0.035 m beyond his left shoulder (limit 0.06). Their weight feet were 0.30 m apart sideways.
- Fix: the crosswalk's tracks mirrored onto the open side. His left 0.12 m outside her right, his right in line with her right, her left 0.12 m to her left of her right, his side step 0.42 m to land on the outside track. Rig tests pass (joined hands 0.065 m out) and minimum leg clearance is 0.069 m at beat 11.95, leader left shin to follower left shin (in the basic eight tail).
- Test `salidaCruzadaWalksCountsThreeAndFourInCrossSystem`: cross system only on counts 3 to 5, his change is his alone (her pose unchanged), start beats, his left at least 0.1 m outside her right on counts 3 and 4, he matches the basic eight from count 5 and she from count 6, 8 counts.
- Tests: 156 passed in 21 suites, 0 skipped (the count includes the sibling's new sacada suite).
- Falsified: his left walks at 0.40, 0.04 m outside her right instead of 0.12. The new test failed on counts 3 and 4 (2 issues) and LegClearanceTests failed too; restored, all pass.
- While falsifying, the sibling's untracked SacadaFamilyTests.swift did not compile for a while, so one run built nothing; I told steps-sacada and re-ran once it compiled.

## Baldosa (tango.baldosa)

- Dance Central's six step box: his right back, left side, right forward outside her right, left forward into her track, right side, left close with weight; she mirrors. One step per count, 12 beats, 6 counts, beginner, parallel system throughout. Counts 1 to 3 are the basic eight's coordinates. The box ends one step (0.35 m) down the line of dance, which the validator allows.
- On count 4 his left lands at x -0.42, on the line her right travels back on. Prototype sweep: moving it 0.06 m toward her (-0.36) drops leg clearance to 0.053 m; moving his count 3 right in to -0.48 drops it to 0.052 m.
- Minimum leg clearance 0.067 m at beat 6.00, leader right thigh to follower right thigh.
- Test `baldosaIsASixStepBoxWithoutTheCross`: six movements on even beats, parallel system, his weight foot and cue word per count (back, side, forward, forward, side, close), counts 1 to 3 equal the basic eight, his count 3 right at least 0.1 m outside her right, his count 4 left within 0.03 m of her right's track, her feet never cross, 6 counts.
- Tests: 157 passed in 21 suites, 0 skipped.
- Falsified: his count 4 left at -0.54 (outside, as in the eight). Only the new test failed, 1 issue on the in-her-track check; restored, all pass.

## Tango traspie (tango.traspie)

- Not in the research file, which covers only milonga traspies. A web search found the Tejas Tango glossary ("Cross foot; triple step", a syncopated walking step) and "weight changes of three steps in two beats" for milonga con traspie, but no count sheet for the tango walk. So this is the milonga traspie en linea (research 3b version B: step, back foot marks in place, front foot marks in place) in the tango walk. The notes say so and ask for a teacher check.
- Count 1 slow R forward; count 2 the triple: L forward (half beat), weight back to R in place (half beat), weight forward to L in place (one beat); count 3 slow R forward; count 4 close L with weight. She mirrors backward. 8 beats, 4 counts, intermediate. Steps 0.25 m.
- Minimum leg clearance 0.072 m at beat 6.95, leader left thigh to follower right thigh.
- Test `tangoTraspieChangesWeightThreeTimesInOneCount`: beats [2, 0.5, 0.5, 1, 2, 2], every movement a weight change for both and in parallel system, the triple inside count 2, no foot moves in its second and third parts, its first step travels, 4 counts.
- Tests: 158 passed in 21 suites, 0 skipped.
- Falsified: his right steps 0.15 m forward on the triple's second quick. The new test failed (2 issues), and the validator and leg clearance tests failed too; restored, all pass.
