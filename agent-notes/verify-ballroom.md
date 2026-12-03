# verify-ballroom notes

## 2026-12-04: adversarial check of ballroom-shape, turned-figures, ballroom-turns

### Gates I ran myself
- `swift test --package-path Packages/DanceGuruKit` on HEAD 5b2968a plus later sibling commits: 184 tests in 22 suites passed, 0 failed, 0 skipped.
- App unit suite under the slot (acquired, bare xcodebuild `-only-testing:DanceGuruTests`, released): `last-test-summary.sh DerivedData/main` reports 249 tests in 40 suites passed (xcresult 2026-12-04 00:27:55). No UI tests run.
- Regenerated the ballroom JSON from the committed `scripts/content/author_steps_ballroom.py` into a scratch dir: byte identical to the committed JSON, so no falsified state was committed.

### Falsifications I did (each restored from a backup, `git status` clean after)
1. `placing()` with `let turn = rotation` (net turn ignored): `turnedFigureHandsOverInTheTurnedFrame`, `turnedFiguresDanceInTheTurnedFrame` and the continuity checks FAILED. Restored, suite green.
2. ORT follower step 4 angle 360 to 315: `openReverseTurnTurnsThreeQuartersLeftIntoTheClosedFinish` FAILED on the follower angles. Restored.
3. Walks start, leader RF y -0.05 to 0.0: `closedFeetFollowTheTangoClose` FAILED ("the leader's right is 0.0 ahead"), and `everyFigureStartsInClosedPositionOffsetToTheRight` too. Restored.

### Engine probe (untracked test, run then deleted)
- Chain ORT, walks, back corte, ORT, rock turn through `SequenceGenerator.chain`: rotations 0, 270, 270, 405, 675. Worst foot or pelvis jump across a boundary 0.0007 m, no yaw jump over 2 degrees. Leader torso at the end of ORT is -90, the walks start at -90.
- 120 generated ballroom sequences (seeds 1 to 60, beginner and intermediate): 44 contain turned placements, worst boundary jump 0.0007 m.
- ORT with `ends_turned_by` removed: endShapeDiffers for both roles. Declared 180: fails. Declared -90 or 630: passes, since the check is modulo 360 (harmless for chaining, but the direction of a turn is not pinned).
- Only back corte and ORT JSON carry `ends_turned_by`; every other bundled file still validates.

### Dance check against de Boer (fetched today) and the research notes
- ORT: man 0, 90, 135, 135, 270, 270 and lady 180, 315, 315, 360, 450, 450 match de Boer's alignments (facing DC; backing DW; backing LOD; backing LOD; pointing DW; facing DW. Lady backing DC; pointing LOD; facing LOD; facing DC; backing DW). QQ S QQ S, 3/4 left. Correct.
- Back corte: ISTD version (backing LOD, LF back), 0, 45, 135, 135 = 3/8 left, step 2 RF exactly on the LF's line. Correct to ISTD; de Boer's version differs on step 1 and is documented.
- Rock turn: man -90 by step 3, back to 0 on step 6 (turn between 5 and 6), lady facing centre on step 2, backing DW on 6. Matches.
- Close: leader RF 0.05 behind, follower LF 0.05 in front, right feet between the partner's feet. Matches the wording; metres unsourced, as reported.

### Findings
- ORT step 1 is not in CBMP although both cues say "across your body": follower RF lands 0.118 m to her right of her LF line (straight back), leader LF 0.047 m short of his RF line. No test pins ORT CBMP, and DG-85d lists only the other figures.
- `Step.endsTurnedBy` doc comment says "135 for an open reverse turn of three eighths"; the ORT is 270, 135 is the back corte.
- Absolute alignment words in cues ("now facing diagonally to the wall") hold only in each figure's own frame. ORT's frame 0 is DC and the back corte's is backing LOD, while the others use DW, and the generator chains any figure after any other.
- Worker deferrals (DG-85b to DG-85d, DG-86b, rock turn closed finish, teacher checks, ends_turned_by multiple of 45, Learn loop snap back, device console check) are not yet in TODO.md with IDs.
- LearnView and FloorModeView: behaviour kept (tick gated by playing or placed, reset on play toggle, link stopped on disappear). The display link wiring itself has no unit test, and the warning's absence has not been seen on a device.
