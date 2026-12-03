# ballroom worker, DG-66 ballroom tango as its own dance

## Log (append only)

### 2026-12-03

Commits: 2b2b1d7 (plumbing and pause filler), c065365 walks, 0322249 promenade, e96e05d side step, b88f848 rock turn, 364a352 back corte with BallroomFigureTests and DancePickerTests.

Plumbing: `Dance.ballroom`, `Style.ballroomTango` ("ballroom.tango", steps folder `steps/ballroom`), 4/4 at 124 to 132 quicks a minute (31 to 33 bars, typical 128). `RhythmPattern.ballroomTango` with the same prior, BeatTracker downbeat template 1, 0.55, 0.8, 0.55, RhythmSynth staccato clicks (decay 0.005 s against 0.018 s for Argentine tango). Picker gets a Ballroom section; menu items carry `style.<rawValue>` ids because both dances offer a "Tango". Music and library rows show `DanceChoice.name`, so "Ballroom tango" and "Tango" stay distinct.

Hold: the follower stands 0.32 m in front and 0.06 m to the leader's right (each foot against the leader's opposite foot). Promenade feet PP_L (0.14, 0.34), PP_R (0.26, 0.33). These numbers were tuned until leg clearance passed; they are not taken from a source.

Leg clearance (bar 0.06 m, not changed): back.corte 0.064, pause 0.200, promenade 0.069, rock.turn 0.062, side.step 0.062, walks 0.065. Hand reach (bar 3 cm, not changed): no ballroom figure is the worst miss in any embrace kind; open follower left worst 0.000 m at ballroom.tango.rock.turn.

Tests at the end: DanceGuruKit 171 tests in 22 suites passed, 0 skipped. DanceGuruAudio 58 in 11 suites, 0 skipped. App unit target 225 tests in 37 suites passed. build-for-testing (with UI tests) succeeds. UI tests not run, as agreed.
The plumbing commit on its own was also checked: kit 164 tests in 21 suites passed, app 225 with one failure in the DancePickerTests levels assertion, because the intermediate level only exists once the back corte is bundled. That test therefore went in with the back corte.

Falsifications (each failed, was restored, then passed):
- BallroomFigureTests: JSON mutations (corte level beginner, promenade angle 90 to 180, rock turn -90 to -45, walks start offset, pause 4 beats) failed 6 of 7 tests; leader weight on movement 1 of the corte set to left failed the weight test.
- StyleNamesTests and BundledStepsTests: ballroomTango.dance set to .tango, tempo 120...132, stepsFolder set to rawValue failed every new test and fileNameMatches.
- Per dance start shape: pause start moved 0.02 m failed allFiguresStartInTheSameShape.
- BeatEvaluationTests patternMetadata: prior 120...132 failed it.
- RhythmSynthTests: ballroom decay set to the ring value failed ballroomTangoIsStaccato (tail 0.299).
- DancePickerTests: itemID built from the display name and name() returning the bare display name failed 4 expectations.
- PracticeTimelineTests: ballroom mapped to the tango pattern failed eachStyleUsesItsOwnRhythm.

Gaps (simplifications of the syllabus, for the main session to give TODO IDs):
- 1/8 alignment turns are dropped; every figure is danced square to the line of dance.
- The back corte's 3/8 corner turn is dropped, so it is danced straight.
- The link is joined to the closed promenade, because it ends in promenade position; the walks figure carries link and promenade too, as walks cannot end in a valid shape alone.
- Rock turn turn placement and the follower's pivots are simplified; the promenade's follower turn is split 135 then 90 degrees.
- CBMP is mostly not encoded as a crossing foot placement.
- The pause is a filler for the sequence generator, not a syllabus figure.
- Open reverse turn not authored: its net 3/4 turn conflicts with the rule that a figure ends in its start shape.
- Ballroom uses the `close` embrace; a proper ballroom frame belongs to DG-72.
- Step lengths are estimates. BeatTracker template for ballroom is untuned on real music.
- BeatEvaluationTests was edited outside the owned list, only to add the new pattern to patternMetadata.
- A stray untracked scripts/content/__pycache__ was removed.
