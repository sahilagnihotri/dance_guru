# content-r9: content rulings (2026-12-04)

---- 2026-12-04 ----

## DG-117 walks follower stride (one commit)

Probe (scratch, not committed: max ankle to ankle split per movement, solver poses, 101 samples) on HEAD 9ed2f84:
walks movement 1 (the RF walk) leader 0.300 m (0.265 at landing), follower 0.380 m. The RF walk turned the hold
about the couple's centre (`walk_to`/`about_centre`), which took 0.035 m off his stride and put 0.08 m on hers.

Fix in `scripts/content/author_steps_ballroom.py`: the RF walk places each partner's moving foot WALK (0.30 m) ankle
to ankle from their standing foot on their own track in the new facing (`stride_to`). Her left then lands exactly at
the start's (OX, D) offset from his right, so the hold has not turned (pair_a stays the start frame) and the paired
feet stay 0.326 m apart as before. The hold's eighth is taken on link step 2 as before. A first try kept pair_a 22.5
and failed `cbmpStepsLandOnOrAcrossTheStandingFootsLine` (her link 1 right 0.091 m short of her left's line); with
pair_a 0 it passes.

After: RF walk split leader 0.300, follower 0.300. Drawn pelvis range (`ballroomTangoHoldsItsLevel`, larger of
mannequin and human): walks follower 0.085 to 0.041 m (mannequin 0.035, human 0.041), the leader's own 0.042. No
other row changed. Pin repinned 0.085 to 0.041 (lower only).

New test `BallroomFigureTests.backwardWalkStrideMatchesTheForwardWalk`. Falsified in DerivedData/content-r9-probe:
with HEAD's walks JSON it fails (walk 2 leader 0.265, follower 0.380) and the level pin fails at 0.085 against
0.041; restored, both pass. Full kit suite on the probe tree: 258 tests (257 plus the scratch probe), 0 failed,
0 skipped.

## DG-143 clearance margin exemptions (one commit)

Measured (ClearanceMarginTests.minimum, refit, every 0.05 beat) on the tree after 14ea6f8: rock.turn 0.0649 m
(beat 1.50, leader left shin to follower left shin), ocho.cortado 0.0612 (beat 2.45), baldosa 0.0880, basic8 0.0731,
salida.cruzada 0.0731. So of the five figures in the ruling only rock.turn and ocho.cortado are still under the
0.072 m margin; the other three already clear it.

Per the ruling (keep exempt, do not move marks), `ClearanceMarginTests.exempt` records the two with the sourced
reason (Hilton: knees and thighs touching; Wikipedia close embrace: right foot between the partner's feet) and pins
each at its measured gap less 3 mm, never under the 0.06 m rule. New `everyFigureClearsTheMarginOrIsExempt` checks
every bundled figure, so baldosa, basic8 and salida.cruzada are held to the margin.

Falsified in the probe tree: exempt list cut to rock.turn pinned at 0.070, both new tests fail (rock.turn 0.0649
against 0.070; "tango.ocho.cortado 0.0612" under the margin with no ruling); restored, 4 of 4 pass.

## DG-83 tango traspie re-timed (one commit)

Per the ruling (agent-notes/research-argentine.md): 1 walk R (2 beats), 2 Q L (1), & Q R (1), 3 S L (2), 4 walk R
(2), 5 close L with weight (2), 6 hold (2). Six counts, ends on the leader's left. Before: 2, 0.5, 0.5, 1, 2, 2
(four counts, the triple inside count 2). Positions unchanged; the hold repeats the close's poses. Cues renumbered,
notes rewritten ("Choice made" now names double time across two counts and the hold that could be a walk).

Test `TangoFigureTests.tangoTraspieChangesWeightThreeTimesInTwoCounts` (renamed from ...InOneCount): beats, triple
on counts 2, and, 3, hold on 6, ends on his left, six counts. Falsified: with HEAD's JSON it fails (beats [2, 0.5,
0.5, 1, 2, 2]; the first run crashed on m[6], so the beats check is now a #require); restored, 6 of 6 pass. Full kit
suite on the probe tree: 259 tests, 0 failed, 0 skipped.

## DG-80 sanguchito leader cue (one commit)

Ruling: no change to his chest (stays 45), add "pause and let her step over your foot" to his pasada cue. Cue
"Invite her over your foot with your chest, your left stays" became "Pause and let her step over your foot, your
left stays", and the note "He turns his chest to his right and she steps forward..." became "He pauses, his chest
still, and lets her step forward...", since the ruling found no source for the chest turn. No pose changed (JSON diff
is the cue and the note only). New test `SacadaFamilyTests.sanguchitoLeaderPausesForThePasada`: falsified with
HEAD's JSON (cue and note checks fail), passes restored. DG-80 can close.

## DG-82 back traspie close note (one commit, notes only)

Low confidence ruling, so notes only: the "Choice made: the close at the end is the app's" note in
milonga.traspie.back now cites Tanguito's "After the rebound, collect and change your weight immediately" for the
close and says no source shows this back version closing, so a teacher should check it. No pose or timing changed
(JSON diff is that one note). No test added: a note text pin would only restate the string.

## DG-43 walk lesson (one commit, notes only)

The ruling is medium for the order (chest first, leg extends with the weight back, then the weight crosses) and low
for the timings and footwork. The order was already in the lesson's cues and poses (extend with the weight still
back, then the weight arrives). The timings (chest 0 to 0.25 beat, extension by beat 1, weight 1 to 1.8, follower
0.1 beat behind) and the feet (his weight on the balls, her back heel slightly up) have no field in a step: the chest
lead, a partial weight and a follower delay need pose fields and solver support, outside content. So the lesson
notes now cite the sources (Tanguito ?p=12717, Tango-L 2007-04/003548) for the order, give the timings as estimates
and the footwork, and say no source gives the 0.35 m length. Poses and cues unchanged.

The tango lessons were first written as JSON with no script, so a new `scripts/content/author_lesson_notes.py`
sets their notes (load, replace teaching_notes, dump with indent 2, which round trips these files byte for byte:
checked on tango.lesson.walk and tango.lesson.embrace.open before editing). StepTechniqueTests 30 of 30 with the
other suites in that filter.

## DG-44 open embrace note (one commit, notes only)

Low confidence ruling, so notes only. The open embrace lesson gets a fifth note: one teacher keeps one to two inches
between the chests and calls a 6 inch space not tango (Tango-L 2007-07/004443), so aim for a few centimetres and
never 15 cm; no source gives a lean angle. The 0.52 m spacing and the 10 degree lean are unchanged. Not done: the
ruling's condition (keep the spacing only if the drawn chest surface gap is 0.03 to 0.10 m) needs a chest surface
measurement on the rig, which no test has; and the torso arrow change is app code. Both reported as deferrals.
The first four notes are unchanged (checked equal before writing), so openLessonNoteNamesTheReachLimit still holds.

## DG-40 (b) milonga baldosa (one commit)

New figure milonga.baldosa (beginner): tango.baldosa's six marks, one step per beat (six beats, three 2/4 bars),
built in author_steps.py from baldosa() so the two cannot drift. Cues say "Beat N"; notes say the marks are the
tango box's because no source gives milonga box lengths. Leg clearance passes the 0.072 m margin
(everyFigureClearsTheMarginOrIsExempt). Own feet: it holds the same three crosses as tango.baldosa (leader 2, 3, 4:
0.001, 0.002, 0.000 m), so OwnFeetClearanceTests.throughToday GREW by three, 127 to 130, recorded as DG-138 crosses.
REPORTED: the list grows by these three; they clear when the tango baldosa's do.

Test `TangoFigureTests.milongaBaldosaIsTheTangoBoxOneStepPerBeat`: fails with the JSON removed ("missing step
milonga.baldosa"), passes with it. Full kit suite on the probe tree: 261 tests, 0 failed, 0 skipped.

## DG-40 (d) vals box re-timed (one commit)

vals.box was hand written JSON (0849e99) with no script; it is now `vals_box()` in author_steps.py with the same
marks (start and all six poses checked equal to HEAD's JSON). Timing per the ruling, "one, three, one": beats
2, 1, 3, 2, 1, 3 (forward on beat 1, side on 3, close on the next 1), four bars, was 1 beat each in two bars. Cues
name the beat; notes say this is one of the rhythms teachers use.

Test `StepTechniqueTests.valsBoxIsForwardSideCloseBackSideClose` now checks the beats, the beat of the bar each step
lands on (1, 3, 1, 1, 3, 1) and four counts. Falsified with HEAD's JSON (beats all 1, durationCounts 2: three
failures), passes restored. Full kit suite on the probe tree: 261, 0 failed, 0 skipped.

(e) milonga.traspie.side already closes (side, close with weight, side), which is what the ruling asks; no change.
(a) resolucion: no separate figure, per the ruling. (f) start rule kept.

## DG-40 (c) vals back ochos (one commit)

New figure vals.ochos.back (intermediate, open embrace): `ochos(back=True, style="vals", beats=3)`, the tango back
ochos' marks and pivots with one pivot and step on beat 1 of each bar, three beats each, four bars. Back ochos were
chosen as the plainer ocho; the ruling names "vals ocho" without saying which. Leg clearance passes the margin.
Own feet: the same three follower crosses as tango.ochos.back (0, 1, 2: all 0.000 m), so throughToday GREW by three
more, 130 to 133. REPORTED.

Test `TangoFigureTests.valsBackOchosStepOnBeatOneOfEachBar`: fails with the JSON absent ("missing step
vals.ochos.back"), passes with it. Full kit suite on the probe tree: 262, 0 failed, 0 skipped.

## DG-123 advanced ballroom figures: not done, measured and deferred

Charts fetched from de Boer (2026-12-04):
- Five Step (Gold), http://dance.djurredeboer.nl/standard/tango/five_step.html. Man: 1 LF fwd in CBMP, commence to
  turn L, facing DW, Q, HF; 2 RF to side and slightly back, 1/4 between 1 and 2, backing DW against LOD, Q, BH;
  3 LF back in CBMP, OP, Q, BH; 4 RF back and slightly rightward, Q, BH; 5 place LF to side in PP without weight,
  body turn to R, facing DW of new LOD, S (count 56). Lady mirrors: 1 RF back in CBMP; 2 LF side and slightly fwd;
  3 RF fwd in CBMP (OP); 4 LF fwd and slightly leftward; 5 RF to side in PP without weight, 1/4 R, body turns less.
- Outside Swivel (Silver), http://dance.djurredeboer.nl/standard/tango/outside_swivel.html. Starts in outside
  partner position backing DC against LOD (after a rock turn or open reverse turn); man 1 LF back in CBMP, RF held
  in front (S), 2 RF fwd and across in CBMP into PP (Q), 3 LF to side without weight (Q); lady swivels 3/8 R on her
  RF between 1 and 2 and 3/8 L between 2 and 3. Steps 2 and 3 are the promenade link's.

Why not one commit: neither figure starts and ends in the library's closed hold shape with a weight change on every
step. The five step ends in PP with the leader's left placed without weight, so as a bundled figure it needs the
closed promenade appended (as walks plus link does) and the open reverse turn's steps 1 and 2 (`_ort_steps_1_2`)
for its start; the outside swivel needs an outside partner start (it follows the rock turn or open reverse turn) and
a 3/8 follower swivel with the free foot held, which the Couple class has no move for. Each needs new geometry in
author_steps_ballroom.py checked against the 0.06 m rule, the 0.072 m margin, hand reach and own feet, plus
chaining rules in BallroomChaining (Sequence, outside my paths) and an advanced level row in levelsMatchTheSyllabus.
Deferred: recommend the five step plus closed promenade first, since every step of it reuses placements the library
already has (ORT 1 and 2, link step 2 into PP, closed promenade).

## Final suite

Clean export of HEAD 66b1c06 (git archive): DanceGuruKit 262 tests in 34 suites, 0 failed, 0 skipped, 143 known
issues. Up from 137 by exactly the six own feet crosses added to throughToday (milonga.baldosa leader 2 to 4,
vals.ochos.back follower 0 to 2).
