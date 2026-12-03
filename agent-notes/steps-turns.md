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
