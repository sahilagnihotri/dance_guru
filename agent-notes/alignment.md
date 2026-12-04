
## 2026-12-04 alignment (DG-103)

Choice: relative cues, not alignment constrained chaining.

Room alignments of the bundled ballroom figures, start to end, read from scripts/content/author_steps_ballroom.py (angles from DW, counterclockwise): walks DW to DW, closed promenade DW to DW, rock turn DW to DW, side step DW to LOD (DW of the new LOD only at a corner, de Boer side_step.html), back corte backing LOD to DW, open reverse turn DC to DW, pause any. No figure ends at DC or backing LOD, so constraining the chain would have let the back corte and the open reverse turn appear only as the first figure of a sequence, and the side step (ending LOD off a corner) could be followed by nothing that starts DW. The app draws no room (grep for line of dance, wall, alignment in App and the kit sources found nothing), so the only place the room shows is the cue text. Relative cues fix that with no generator change.

Changed cues (leader): walks RF "now facing the line of dance" to "finishing the curve to the left"; promenade step "travelling along the line of dance" to "travelling forward and to your left" (the script places that step along fw(45) from the DW facing, which is forward and to the leader's left); open reverse turn step 5 "now facing diagonally to the wall" to "completing three quarters of a turn to the left" (ends_turned_by 270); back corte step 3 the same to "completing three eighths of a turn to the left" (ends_turned_by 135). The back corte and the open reverse turn gained a note that in a practice sequence the figure starts where the one before ended. Only cue and note text changed in the JSON, no positions.

Test: SequenceGeneratorTests.ballroomCuesHoldAfterAnyPredecessor generates 200 ballroom sequences (advanced, seeds 0 to 199), fails on any cue containing line of dance, wall, centre, center or diagonal, and requires every ballroom figure to be placed after another figure at least once.
Falsified: before the cue change it failed, naming the four cues above (promenade, back corte, walks twice, open reverse turn). With the coverage guard mutated (i > 999) it failed listing all 7 ballroom figures as never chained. Restored: passed.
Kit suite after the change: 203 tests, 0 failures, 0 skipped (xunit, DerivedData/spm-alignment/xunit-swift-testing.xml).
