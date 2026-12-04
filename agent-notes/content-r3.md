# content-r3 worker notes

## 2026-12-04: room for DG-118 (free foot through the collect point at speed)

The DG-118 trial (agent-notes/feet.md, one centripetal Catmull Rom curve start, collect, via, mark) was applied
to a throwaway `git archive` copy only (rank1 FootPath, CouplePoseSolver and its tests over HEAD 2716850). No
solver change is committed. Every figure was measured with a probe test that samples each bundled step on its
own every 0.05 beat after HumanRetarget.refit, the way LegClearanceTests does, in both the clean copy (current
solver) and the trial copy. The trial copy reproduces feet.md's numbers exactly.

Minimum leg clearance, metres (beat, bones):

| figure | current solver before | current after | trial before | trial after |
|---|---|---|---|---|
| tango.ochos.forward | 0.0606 (4.00) | 0.0759 (4.00, his right shin to her right shin) | 0.0595 (4.25) | 0.0753 (4.20) |
| tango.sanguchito | 0.0732 (10.60) | 0.0732 (10.60, his left thigh to her right thigh) | 0.0629 (6.65) | 0.0761 (6.55) |
| ballroom.tango.open.reverse.turn | 0.0957 (5.90) | 0.0957 (5.90) | 0.0636 (5.60) | 0.0790 (5.45) |

Other figures did not change; their trial values: side.step 0.0721, rock.turn 0.0650, baldosa 0.0658,
basic8 0.0660, salida.cruzada 0.0706, ocho.cortado 0.0608 (the same under both solvers).

### What changed and where each number comes from

* ochos.forward (author_steps.py, OCHOS_FWD_LEFT and OCHOS_FWD_RIGHT): her first two forward steps across him
  land 0.02 m shorter, (-0.10, 0.05) to (-0.10, 0.07) and (0.10, -0.25) to (0.10, -0.23). Clearance adjustment,
  unsourced: no source read gives a forward ocho step length (Tanguito only says, for the sacada, "Take a large
  step in your forward ocho"). Sweep, current / trial: (-0.10, 0.07) with (0.10, -0.22) 0.0773 / 0.0773;
  (-0.10, 0.09) with (0.10, -0.21) 0.0927 / 0.0919; keeping her left at y 0.05 leaves beat 2.00 (her left
  against his left) as the floor at 0.0611. Widening x to 0.14 instead raised the current minimum but took the
  trial to 0.0592 at beat 3.5 (her right foot's curve and knee sweep in the pivot), so the change is in y.
  I chose the smallest change that gives about 0.015 m.
* sanguchito (author_steps_sacada.py, SANDWICH_VIA and SANDWICH_OUT_VIA): two leader via points, both
  clearance adjustments (sources give where each foot lands, not its route). Cause of the trial floor: his
  right's path from O to the collect point beside his left bowed toward her left foot (the chord passes 0.071 m
  from her foot). Movement 5 via (0.06 m right of his left foot, 0.10 m behind it): trial 0.0738 at 4.70.
  Adding movement 3 via at floor point (0.14, 0.18): trial 0.0761 at 6.55. Any point in x 0.10 to 0.22, y 0.10
  to 0.32 gave the same 0.0761. HL_TURN, SANDWICH_OUT and SANDWICH_BACK changes did not help (best 0.0637).
  The current solver stays at 0.0732: its floor is movement 8 at beat 10.60, and the sandwich itself sits at
  0.0746 to 0.0762 (beats 4.8 and 6.4) because SacadaFamilyTests keeps his foot within 0.13 m of hers. So the
  +0.01 m asked for holds only under the trial curve. DEFER: reported to the orchestrator.
* ORT (author_steps_ballroom.py, ORT5_VIA_FROM_LEFT): her right's step 5 via point moved from 0.19 to 0.28 m
  from her left, clearance adjustment (the chart gives "RF to side and slightly back", not the route). Sweep of
  50 points, x 0.15 to 0.31, y -0.10 to 0.10: the current solver gives 0.0957 for every x at y 0 or below;
  trial best 0.0790 at (0.28, 0.0), with (0.27, 0.0) 0.0786, (0.28, 0.015) 0.0786, (0.29, 0.0) 0.0778, so the
  choice is not on a knife edge. Positive y pulls the current solver down (0.0777 at (0.15, 0.10)).

### Test

ClearanceMarginTests.tight now includes tango.ochos.forward (rule + 0.012 m). Falsified on a clean copy: with
HEAD's ochos JSON it failed, "tango.ochos.forward: legs 0.061 m apart at beat 4.00 ... m.distance →
0.0606448238186445, Self.margined → 0.072"; with the new JSON restored it passed at 0.076 m.

### Suites

* Clean copy, HEAD 06bc476 plus my scripts, JSON and test: 233 passed, 0 failed, 0 skipped.
* Trial copy (trial solver, new JSON): 232 cases, 1 failure, FeetMotionTests.freeFootPassesTheCollectPointAtSpeed
  "Known issue was not recorded": HEAD marks that as a known issue and the trial solver fixes it, so it is the
  trial's own expected change. LegClearanceTests and ClearanceMarginTests passed there.
* The shared tree failed 1499 records in CouplePoseSolverTests.feetStayOnTheirMarksAtMovementEnd and others,
  from a sibling's uncommitted CouplePoseSolver.swift, not from content; hence the clean copy.

## 2026-12-04: DG-115 ballroom teaching notes name the charted alignment

The four notes agent-notes/sequence.md listed, plus one more the new test found: closed promenade, "step to the
side along the line of dance". Each now says the alignment is the charted one ("As charted it starts ...",
"charted from diagonal to wall ...", "charted along the line of dance", "As charted at a corner ..."). Walks,
promenade and side step gained SEQUENCE_NOTE ("In a practice sequence the figure starts wherever the one before
it ended, so follow the turn rather than the room."); back corte and ORT already had it. Only teaching_notes
changed in the five JSON files.

Test: T/Steps/BallroomNoteAlignmentTests.swift. Any ballroom teaching note with a room word (the list in
SequenceGeneratorTests.roomWords: line of dance, wall, centre, center, diagonal) must contain "charted", and its
figure must carry the sequence note; it also requires at least 4 room notes so it cannot pass on nothing.
Falsified on a clean copy of d17ed99: with the committed ballroom JSON it failed with 8 issues (5 notes without
"charted": back.corte, ORT, promenade, side.step, walks; 3 figures without the sequence note: promenade,
side.step, walks). With the new JSON it passed. Full kit suite on that copy: 234 passed, 0 failed, 0 skipped.
