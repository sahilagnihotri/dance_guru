
## 2026-12-04 verify-kit: independent check of the ballroom follow ups in DanceGuruKit

Ran at HEAD a84fc8e. All mutations were made in an isolated copy (git archive of HEAD into the session scratchpad), never in the shared tree. The copy was restored from HEAD afterwards and diffed clean against the tree.

### Suite runs
- DanceGuruKit full, shared tree, scratch DerivedData/spm-verify-kit, a84fc8e: 203 passed, 0 failed, 0 skipped.
- Isolated copy restored to HEAD, filter over BallroomFigureTests, StepValidatorTests, via and collect tests, ballroomCuesHold, LegClearance, BundledSteps: 59 passed, 0 failed, 0 skipped.
- Pre change copy at 9a14183 (before DG-97), LegClearance and HumanRig: 27 passed, 0 failed, 0 skipped.
- Regenerating the ballroom JSON from scripts/content/author_steps_ballroom.py at HEAD gives files byte for byte the same as the committed ones (diff -r empty). Seven figures, open reverse turn outside not written (DEFER(DG-96) in main()).

### Falsification (each mutation, the test, the failure seen)
- DG-87: CLOSE_BACK 0.065 to 0.05, regenerated. closedFeetFollowTheTangoClose failed with 28 issues, e.g. "ballroom.tango.pause start: the leader's right is -0.05 ahead of their left".
- DG-99 CBMP: SIDE_STEP_CROSS 0.04 to -0.09. cbmpStepsLandOnOrAcrossTheStandingFootsLine failed with 4 issues: side.step movement 0 leader 0.049 m short, follower 0.131 m short; movement 2 leader 0.049, follower 0.129.
- DG-97: WALK_CURVE (22.5, 45) to (0, 0). walksCurveAnEighthLeft... failed 3 issues (leader faces all 0, walk 1 0.12 m to the side).
- DG-98 and DG-99 net turn: side step angles 15, 30, 45 to 0 and rock_turn base 45 to 0. sideStepTurnsAnEighthLeft... failed (faces [0,0,0]), everyFigureDeclaresTheTurnItMakes failed 6 issues (turns 0.0, not 45.0), and bundledStepsHaveNoIssues failed with turnDiffersFromDanced(declared 45, danced 0). That last one also shows DG-102's check firing on real content.
- DG-100: rock turn step 6 side 0.28 to 0.10. rockTurnClosedFinishIsASideStepAndAVisibleClose failed 4 issues (step 6 lands 0.10 m, close travels 0.040 m) in both figures.
- DG-102: turnDiffersFromDanced threshold set to 1e9. 7 StepValidator tests failed: wholeTurnsDeclaredAsNoTurnAreAccepted, threeQuarterTurnDirectionIsChecked, declaredTurnEndsInStartShapeTurned, wronglyDeclaredTurnFails, undeclaredTurnStillFails and others.
- DG-96 via points: FootPath ignores via (for v in via where false). footPathPassesItsViaPointsInOrder failed 5 issues (nearest 0.124, 0.117, 0.200, 0.150, rondo 0.283 m). solverFootFollowsAuthoredViaPoints failed: bent 0.1126 m against 0.01. footPathWithoutViaPointsIsTheTwoStrokes still passed, as it should.
- DG-103: promenade cue back to "travelling along the line of dance". ballroomCuesHoldAfterAnyPredecessor failed naming that cue in walks and promenade.
- All restored: the 59 test filtered run above passed.

### Leg clearance and hand reach, HEAD against 9a14183
- Ballroom minima at HEAD: back.corte 0.075, ORT 0.062, pause 0.216, promenade 0.061, rock.turn 0.062, side.step 0.062, walks 0.074 m. At 9a14183: same except walks 0.061 and side.step 0.062 at a different beat. No regression; walks improved. Every style's minimum is still at or above 0.060 m.
- Hand reach: worst miss 0.021 m (tango.ochos.back), over 3 cm in 0 of 1600 frames for every arm, at both commits. Joined palms at most 0.022 m apart at both. Joined hands pulled in below 0.2 m out: 185 of 1600 frames at HEAD, 174 at 9a14183 (no threshold on it).
- Via points: no bundled step JSON uses "via" or "collect" (grep), so the engine change moves no shipped figure yet. The solver test measures 0.0004 m to the via point against 0.1126 m without it, and fails when via is ignored.

### Hold D, re-measured on HEAD geometry
- D 0.28: back.corte 0.059, ORT 0.053, promenade 0.031, rock.turn 0.044, side.step 0.045, walks 0.040 m. Six figures fail.
- D 0.31: promenade 0.053, rock.turn 0.058, side.step 0.057 fail.
- So D 0.32 is the smallest that passes, as the script says. The script comment's "D 0.28 brings ... 0.027 m (rock turn)" is stale: on HEAD it is 0.044 m. The conclusion stands.

### Sources opened
- Garza tango.html: "Feet are flat, with right foot 2-3 inches back, so toe of right foot is level with middle of left foot." Quote matches.
- Hilton tango.html: "The right foot is placed a few inches back so that the right toe is level with the left instep"; "their knees and thighs are touching, or at least very close"; "somewhat of a wider base because the weight is between the feet." Match.
- Finch advancedtango.html: "ball of the right foot is at the instep of the left foot". No number. Match.
- Wikipedia Promenade position: hips "in contact at the point of the V", other side "slightly open". Match.
- Blackford: "no big steps". Match.
- de Boer walk_LF, progressive_link, closed_promenade, side_step, rock_turn and Dance Central rock_turn, progressive_link: CBMP steps as the test lists them. Rock turn step 5 is "RF back" in de Boer and "RF back in CBMP" in Dance Central, so leaving it unpinned is honest. Side step "Ended Facing DW of new LOD, At a corner" is under Following Figures with Rock Turn, as DG-98 says. de Boer gives progressive link step 1 "Facing DW" while Dance Central says walks curve so the link ends with the man's feet on LOD. The code follows Dance Central for link step 1.

### Findings
- DG-87 derivation mislabel: the script comment and distance-research say "Toe of the right level with the middle of the left ... (ball of foot at 0.741, mid foot at 0.5) is 0.071 m". That computes ball to mid foot (Finch's wording), not toe to mid foot. Taken literally, Garza's toe level with the middle of the left is 0.5 of a foot, 0.147 m on a 0.293 m foot, which contradicts his own 2 to 3 inches. Hilton's toe to instep is also more than 0.065 m. CLOSE_BACK 0.065 m still sits inside Garza's explicit inches and Finch's ball to instep, so the value is defensible, but the sources disagree with each other and a teacher check is still the honest status.
- DG-87 commit attribution: the item cites a1419d6, which set CLOSE_BACK to 0.05. The raise to 0.065 is 939520a.
- Generated ballroom sequences (temporary probe, 200 seeds x 3 levels, not committed): every chain is continuous (existing test), 48 beats each, centre span at most 3.18 m, cumulative rotation up to 1080 degrees. Pause is the most common transition (pause > pause 918 of about 3400 transitions; rock.turn > pause 413 of 414, side.step > pause 436 of 450, walks > pause 377 of 379). For example beginner seed 0: side.step, pause, side.step, pause, rock.turn, pause, pause. Legal, but a phrase is often a quarter stillness. Back corte and open reverse turn follow figures that in a room would not lead into them (e.g. open.reverse.turn > open.reverse.turn 54 times); DG-103 made cues relative on purpose so this is not wrong in the app, but it is not a syllabus chain.
- Intermediate and advanced produce identical sequences for the same seed (no advanced ballroom content), as expected.
