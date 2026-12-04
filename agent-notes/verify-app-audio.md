
## 2026-12-04 verify-app-audio: independent check of learn-loop (DG-101), song-retag (DG-106), beat-data (DG-92)

Ran at HEAD a84fc8e. Commits fa75281, 5de66a0, 508c177, f098e43, 9a14183 are all ancestors of HEAD and on origin/master (the song-retag report said 5de66a0 was local only; it has since been pushed).

Suite runs:
- App DanceGuruTests on device, slot held by verify-app-audio: 262 passed, 0 failed, 0 skipped (no skipped lines in the result bundle). The three new tests are among those that ran: wrappedRepeatStartsWhereThePreviousEnded (2 cases), partialLoopDoesNotCarry, retaggingASongMovesItIntoThatStylesPracticeList. No launch failure, so no DG-93 evidence.
- DanceGuruAudio full: 65 passed, 0 failed, 0 skipped. The dataset evaluation ran on the real data: 86 Tango wav files under DerivedData/ballroom-dataset/BallroomData/Tango, beat F 0.892, downbeat F 0.602, bar phase 58/86, offsets 58,5,18,4,1, the same as the worker reported.
- Kit LoopCarryTests: 3 passed, 0 failed, 0 skipped.

Falsification (each mutation restored, git status clean afterwards):
- DG-106: commented out `song.style = style` in MusicLibrary.setStyle. retaggingASongMovesItIntoThatStylesPracticeList failed at lines 237, 238, 239 (stored style, ballroom tango list, tango list), and the older changingTheStyleFindsTheBeatsAgain also failed. Restored: LearnSessionTests plus MusicLibraryTests 30 passed, 0 failed.
- DG-101 app: LearnSession.sequence pinned to atLoop 0. wrappedRepeatStartsWhereThePreviousEnded failed for both figures on the pelvis gap (< 0.01 m) and the yaw gap (< 1 deg). Restored, passes.
- DG-101 kit: placed(atLoop:) chained loop / 2 times instead of loop. nextRepeatStartsWhereTheLastEnded failed with 12 issues: back corte gap 0.844 m and 135 deg, open reverse turn 0.655 m and 90 deg at loops 0, 2, 4. Restored, 3 passed.
- DG-92: template set to 1, 0.8, 0.55, 0.55. theShippedTemplateHasTheMeasuredOrder, theShippedTemplateFindsBeatOneOnRealTango (172 < 240) and aNearFlatTemplateOfTheSameShapeDecidesTheSame (240 != 172) failed. Restored, 4 passed.

Beat-data checks:
- git ls-files lists 0 audio files (wav, mp3, flac, aif, m4a, ogg, au). DerivedData/ is gitignored.
- Licence notes are in agent-notes/beat-data.md and the fetch script header: no licence stated by mtg.upf.edu or CPJKU, mirdata lists CC BY-NC-SA 4.0, only derived per excerpt means committed.
- My rerun regenerated DerivedData/ballroom-dataset/tango-accents.generated.txt; its 86 rows are byte identical to the committed rows in BallroomTangoMeasuredAccents.swift, so the committed numbers do come from the real excerpts.
- Default run checks something real: the 4 accent tests run without the dataset and fail under a template mutation (above).
- Near flat template: REFUTED as a guard. With the shipped template replaced by 1, 0.9, 0.95, 0.9 the whole audio suite except the dataset report gives 64 passed, 0 failed, 0 skipped. No committed test fails on a near flat template. The worker states this is by design (only the centred shape decides the phase), and the dataset report shows the near flat template at 58/86 too, with offsets 58,5,17,5,1 against 58,5,18,4,1, so it does not decide identically on tracker beats. The template's depth is not pinned by any test.
- BallroomDatasetEvaluation.reportTangoDownbeats only asserts more than 50 excerpts; it reports figures, it pins no threshold.

Learn-loop review notes (read, not executed): setLoop resets repeats to 0 even when the loop stays the whole step, so a user re-setting the full loop mid session jumps the couple back to the figure's own frame. advance only adds 1 to repeats even when one call spans several loops. Neither is the loop point seam, which the tests pin.
