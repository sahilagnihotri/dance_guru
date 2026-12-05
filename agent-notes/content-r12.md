# content-r12 notes

## content-r12 2026-12-05

Baseline: clean export of b2154da (DerivedData/content-r12-export), DanceGuruKit 273 tests, 0 failed, 0 skipped,
109 known issues.

Probe (not committed): DerivedData/content-r12-export/.../Steps/ProbeR12.swift measures every JSON in
DerivedData/content-r12-probe: validator issues, closest partner legs (as ClearanceMarginTests, every 0.05 beat
after refit, with the minimum per movement) and own feet gaps under 0.045 m (as OwnFeetClearanceTests).
DerivedData/content-r12-grid.py writes variants of a figure (ids suffixed .vN) for it.

### DG-84 ocho milonguero gap

Measured on the current rig (ProbeR12 over the bundled library): tango.ocho.milonguero 0.1004 m at beat 11.70,
leader right shin to follower right shin; the closed hold (tango.pause) 0.2077 m. The 0.060 m of DG-84 was the old
rig's closed hold floor. ClearanceMarginTests.everyFigureClearsTheMarginOrIsExempt already holds the figure over
0.072 m, so nothing to change. Closed by main with no change (665be34).
Other minima from the same run: ocho.cortado 0.0609 (exempt), rock.turn 0.0649 (exempt), basic8 and
salida.cruzada 0.0736, sanguchito 0.0757, ochos.forward 0.0769, five.step 0.0783, open.reverse.turn 0.0788.

### DG-163 chain rules and weights

de Boer's preceding and following lists, fetched 2026-12-05 with curl from
http://dance.djurredeboer.nl/standard/tango/ (open_reverse_turn, closed_promenade, rock_turn, corte, walk_LF,
progressive_link, side_step, five_step, outside_swivel .html). Library figures map to charted figures as: walks =
LF walk ... closed promenade; promenade = progressive link ... closed promenade; side.step = side step ... rock
turn; rock.turn = LF walk ... rock turn; back.corte; open.reverse.turn; five.step = five step ... closed promenade.
Every pair of library figures is listed in one order or the other EXCEPT the open reverse turn after the rock
turn, the back corte or itself: it commences facing DC and its preceders are "RF Walk; Closed Promenade" at
PreBronze (Silver adds Promenade Link, Outside Swivel, Four Step Change, Brush Tap). Sent to main as a
BallroomChaining change (Sequence is not my path): openReverseAfter = walks, promenade, five.step.
Weights: pause 0.03, no immediate repeat, and level x4 have no source (none found in de Boer, Dance Central or
the ISTD summaries in ballroom-research.md); walks then promenade x12 rests on "usually followed by closed
promenade" ([A][I]), the 12 itself is unsourced.

Outside swivel preceders in de Boer: commenced backing DC against LOD, "Rock Turn; Open Reverse Turn" (PreBronze),
and the rock turn's and ORT's following lists give the Outside Swivel only "Using an Open Finish" (rock turn note 2:
"dance step 7 fwd in CBMP, OP, without body turn, moving DW", lady "back in CBMP"). Five step: "Following Step 2:
Outside Swivel". Outside swivel note 4: "All turn may be omitted after achieving PP to end in PP ready to move
DW", followed (ended in PP) by the Closed Promenade.

### DG-40 steps left out

Stale. Every listed step exists or was ruled on by research in round 9 (agent-notes/research-argentine.md line 40,
agent-notes/content-r9.md): tango.giro.right (d153279), tango.parada and tango.sacada (96ebec8 and earlier),
tango.baldosa, milonga.baldosa (69df40f), tango.media.luna (fca9964), tango.salida.cruzada (f7f4351),
vals.ochos.back (8e39612, the "vals ocho"), vals.box re-timed (2e3180f), milonga.traspie.side already closes
(ruling e). Resolucion: basic eight counts 6 to 8 (the Fredosaurus and Tejas glossary summaries and the round
dance chart quoted in documentation/research/2026-12-03-tango-geometry-research.json: "Next 3 steps are the
resolution, or resolucion"), no separate figure, ruling (a). Leader left start rule kept, ruling (f): no source
asks for a figure starting on the other foot. Recommend closing DG-40; nothing to author.

### DG-163 outside swivel figure: authored, not bundled

`outside_swivel_figure()` in author_steps_ballroom.py (not in main()): LF walk, rock turn steps 1 to 6
(`rock_turn(..., finish=False)`), the open finish step 7, the outside swivel ending in PP (her slow on step 1 as
two one beat movements: RF forward, then LF closes without weight as she swivels 3/8 right), then the closed
promenade with the five step's routes. 22 beats, 16 movements, advanced (a Silver figure), net turn 0.
foot_routes lanes: rock turn's three plus follower 7, follower 8, leader 11.

Measured with ProbeR12 (export of b2154da), the OS_* values now in the script:
- Legs 0.0649 m at beat 1.50 (the LF walk, as the bundled rock.turn, which is DG-143 exempt at 0.0649);
  every swivel movement 0.117 m or more (per movement minima 0.065 0.065 0.093 0.095 0.146 0.139 0.066 0.117 0.119
  0.195 0.176 0.174 0.240 0.090 0.169 0.121). OS_TRACK 0.20 does not move the walk's 0.065.
- First tries: his RF forward and across to his right on swivel 2 put his RF through her standing RF (0.003 to
  0.004 m at beat 14.65); OS7_CROSS 0.06 and 0.12 with her RF 0.30 forward of her LF gave 0.001 to 0.017; her LF
  paired by PP_L from his RF made her step 0.6 m and her point 0.8 m, so her RF on swivel 1 is now placed in
  promenade from his LF (PP_R).
- A lane on leader 7 (open finish) clears his own feet but walks his RF into her right shin (0.012 m).
- Own feet still under 0.045: leader 7 0.002 (open finish RF across from behind his LF), follower 9 0.009 (LF
  closing while her RF swivels 135 degrees, no lane for a pivot over 22.5), follower 11 0.000 (her point, pivot 45),
  follower 14 0.000 (closed promenade step 3, the same cross as five.step follower 7 and promenade follower 4, which
  are throughToday rows).
Full kit suite with it bundled (export of b2154da, 274 tests, 18 failures): own feet 4 (above), legs margin (walk
0.0649, needs the DG-143 exemption extended), HumanRig joinedHandsMeetPalmToPalm (cramped), backArmsWrapRoundThePartner
(forearm through partner), embraceHandsReachTheirTargets (close 2, v 2, open 1 arms over 3 cm), SolverPelvisRateTests
0.333 m per beat (seed 6 leader beat 57.40), PoseDetailHeadTests turn out 45 at beat 12 (her torso still square
while he turns 1/8 on swivel 1), FeetMotionTests staccato leader 1 0.510 (the rock turn's step 1, allowed 0.52 only
for ballroom.tango.rock.turn in staccatoAllowed), level pins missing, rhythm and turn tables.
Needs from others before it can ship: rows or a ruling for own feet (DG-138), staccatoAllowed and the DG-143
exemption extended to the same walk and rock step (FeetMotionTests and ClearanceMarginTests), then the hands and
pelvis rate work on the swivel itself. DEFER(DG-163)

### DG-62 basic eight count 3, count 6, crosswalk

Measured (ProbeR12 on generated variants, export of b2154da, B8_OUT3 and B8_STRIDE6 new constants in
author_steps.py, defaults regenerate every JSON byte identical):
| count 3 outside | count 6 stride | basic8 legs (per movement 1 to 8) |
| 0.14 | 0.30 | 0.0736 (0.120 0.120 0.095 0.093 0.156 0.074 0.074 0.165) bundled |
| 0.14 | 0.35 | 0.0297 at beat 12.00 (count 6 and 7 0.031 0.030) |
| 0.12 | 0.30 | 0.0736 (count 3 and 4 0.080 0.077) |
| 0.12 | 0.35 | 0.0297 |
| 0.10 | 0.30 | 0.0646 |
tango.baldosa and milonga.baldosa share count 3 (TangoFigureTests pins counts 1 to 3 to the basic eight):
0.0767 and 0.0769 at 0.12 (0.0925, 0.0928 at 0.14; 0.0639 at 0.10). salida.cruzada is not affected (0.0736).
Chosen: count 3 one track (0.12 m), the sourced "one foot width" (ruling k in research-argentine.md). Count 6 stays
0.30 m: a full stride still brings the legs to 0.030 m. Count 4's left stays at -0.48 (the salida cruzada's count 5
mark, which TangoFigureTests matches to the basic eight), now on the line of his count 3 right instead of 0.02 inside;
straight it passes his right at 0.001 m (OwnFeetClearanceTests, failed on the full suite at 0e43604), so it takes
foot_routes' lane (inside, 0.08 m from his right ankle): own feet clear, legs unchanged 0.0736.
Test: Basic8ReboteTests count 3 now asks for one track within 5 mm (was 0.10 to 0.16). Falsified on a clean export
of 0e43604 with the new test and the old JSON: fails "count 3 lands 0.14 m outside her right foot, not one track"
(1 issue); passes with the new JSON.
Not changed: the end 0.24 m to the leader's left of the start. No source found that the basic eight returns to its
start line sideways, so there is nothing sourced to test; left open under DG-62.
Crosswalk: kept at two cross system steps. Source for the count: on the closed side "I usually only take a couple
steps when on outside closed" (Tango-L, David, 4 Mar 2008, quoted in
documentation/research/2026-12-03-tango-geometry-research.json); three would put his closing left on her left
foot mark (geometry, agent-notes/crosswalk.md). Recommend closing the crosswalk part of DG-62 on that source.

### DG-60 giro and vals turn, four steps

Research already in the repo: Paul Yang (close embrace, leaning posture): her steps trace "a circle around his foot,
with a radius of six inches to one foot", the molinete is "four steps: forward, side, backward, side", and "A common
mistake is stepping too far from the man's foot to avoid contact with his leg. Yet leg contact is not something to
fear" (documentation/research/2026-12-03-tango-geometry-research.json, giro radius). The textbook giro is 4 steps a
turn (Tango E14, Katrin and Jorge, Tanguito, Stepputat, Wartluft, tangobreath, same file).

Measured four step giros on the current rig (ProbeR12, generated with giro(steps_per_turn=4), export of b2154da):
| figure | radius | timing | legs |
| giro left | hold 0.355 | 4 4 4 2 2 | 0.0749 at 4.50 |
| giro left | 0.33 / 0.30 / 0.27 | 4 4 4 2 2 | 0.0600 / 0.0402 / 0.0197 |
| giro left | hold | 2 2 1 1 2 | 0.0734 at 5.15 |
| giro left | 0.37 | 2 2 1 1 2 | 0.0692 |
| giro right | hold | 4 4 4 2 2 / 2 2 1 1 2 | 0.0662 / 0.0669 at 5.75 |
| giro right | 0.33 / 0.34 / 0.37 | | 0.0703 / 0.0696 / 0.0647 |
| giro right | 0.30 / 0.27 | 4 4 4 2 2 | 0.0532 / 0.0395 |
| giro right | hold, far side room 0.03 | 2 2 1 1 2 | 0.0649 |
| vals turn | hold / 0.37 | 1 2 3 2 1 | 0.0692 / 0.0692 |
The old rig gave 0.054 m at best for four steps (agent-notes/giro.md). Now all three clear the 0.06 m rule at the
hold radius; the left giro also clears the 0.072 m margin, the right and the vals turn do not. The sourced radius
(0.15 to 0.30 m) still does not clear the rule.
Decision (research ruling): the tango giros take four steps per turn, the textbook count, at the hold radius; the
right giro is exempt from the render margin (not the rule) on Yang's "leg contact is not something to fear".
The vals turn keeps eight steps: with four (beats 1 2 3 2 1) the full suite failed once, SolverPelvisRateTests
.vals 0.0972 m per beat against its 0.03 bound, seed 7 follower beat 49.73 (vals.turn placed at 48, so 1.73 in:
her quick side step on beat 2). DEFER(DG-60) for the vals turn.
Own feet: the four step crosses are follower 0 to 3 (left) and 1 to 4 (right), already throughToday rows; rows
tango.giro.left follower 4 to 7 and tango.giro.right follower 5 to 8 no longer exist and must leave
OwnFeetClearanceTests (solver-r12's file; asked main). The gate ran with those 8 rows dropped in the export only.

### DG-111 rock turn step 5 CBMP: not attempted this round

Chart re-read (de Boer rock_turn.html, fetched 2026-12-05): man 3 "Transfer weight to RF, R side leading", 4 "LF
back, small step, turning shoulders strongly to R" (S, backing DC), 5 "RF back" (Q, commence to turn L); lady 3 "LF
back & slightly leftward, L side leading", 4 "RF fwd, small step, R side leading", 5 "LF fwd". de Boer gives no CBMP
on 5; only Dance Central does. Nothing in the chart fixes where step 4 lands relative to the right foot, so the
reshape (step 4 shorter, measured from his right rather than from where the rock leaves his left) is open and
touches the three bundled figures that share rock_turn plus the outside swivel draft. Left for a later round with
the round 2 grids (agent-notes/content.md) as the starting point. DEFER(DG-111)
DG-62 gate: clean export of 73e337d plus basic8, tango.baldosa, milonga.baldosa JSON and Basic8ReboteTests: 276
tests, 0 failed, 0 skipped, 105 known issues (0e43604 alone: 105 known).

### DG-96 open reverse turn, lady outside: still not bundled

Bundled on a clean export of b2154da with the current constants: 274 tests, 18 failures. Gone since round 4: the
travel cue (travelCuesMoveTheFootThatWay passes) and the CouplePoseSolverTests continuity jump. Still failing:
- OwnFeetClearanceTests, 9 movements: leader 0 to 4 (0.004, 0.000, 0.000, 0.001, 0.000), follower 0, 1, 2, 4
  (0.011, 0.000, 0.003, 0.000). Steps 1 and 2 are the lady in line version's, whose identical movements are 10
  throughToday rows (DG-138); asked main whether the outside version may hold the same rows. Not bundled meanwhile.
- ClearanceMarginTests: 0.0700 at beat 5.85 (step 5). Grid on OUT_FINISH_SHIFT and OUT5_VIA: (0, -0.04) gives
  0.0736 with either via (0.25 or 0.30 from her left); (0.04, 0) 0.0600; (-0.04, 0) 0.0658 to 0.0668. Not adopted
  yet, as the hands are measured at the finish too.
- HumanRigTests joinedHandsMeetPalmToPalm (cramped at his shoulder) and backArmsWrapRoundThePartner (forearm
  through her).
- SolverPelvisRateTests 0.252 m per beat and FeetMotionTests grounding pitch 5.43 degrees, both seed 2 follower beat
  60.34, which is 4.34 into the figure: her step 4, the LF that crosses 0.31 m sideways back into line while her
  feet turn from 315 to 360.
- Level pins and the rhythm table (registration, not defects).
DEFER(DG-96)
DG-60 gate: clean export of 532c336 plus the two giro JSON, GiroAxisTests, ClearanceMarginTests, and
OwnFeetClearanceTests with the 8 stale rows dropped (export only): 276 tests, 0 failed, 0 skipped, 97 known.
Falsified in the export: old eight step giro JSON with the new GiroAxisTests: 22 issues (8 travelling steps, 45
degree turns, counts 1 to 8, 16 counts); new JSON with the giro.right exemption removed: everyFigureClearsTheMargin
fails "tango.giro.right 0.0662" (ClearanceMarginTests' own minimum, pinned at that).

### DG-62 / DG-138: his feet crossed on count 3 of the basic eight and baldosas

solver-r12's finding, checked: with his count 2 left at x -0.42, his count 3 right at -0.48 landed 0.06 m to the
left of it, so a leader walking outside his partner crossed his feet. The sources (basic8-rebote.md round 5,
research-argentine.md ruling k) give the side step left on 2, then the right forward outside her right on 3, one
foot width out, and say he steps "a little further" than she does; none gives the width. So the fix is a wider
count 2, B8_LEFT2 in author_steps.py, shared by basic8, tango.baldosa and milonga.baldosa.
Measured (ProbeR12, export of 4e7b63c; HumanRig and pelvis from the filtered suite):
| B8_LEFT2 | feet apart on 3 | basic8 legs | baldosa legs | leader 2 own feet | other |
| -0.42 | -0.06 (crossed) | 0.0736 | 0.0767 | 0.000 held | |
| -0.52 | 0.04 | 0.0736 | 0.0935 to 0.0972 | clear | baldosa leader 3 0.001 straight |
| -0.55 | 0.07 | | | clear | his right forearm through her, milonga.baldosa beat 1.94 |
| -0.58 | 0.10 | 0.0736 | 0.0971 | clear | forearm as above; milonga pelvis 0.051 (bound 0.042) |
Baldosa count 4 (leader 3): his left now starts outside his right and crosses in front of it into her track
(Dance Central's "left forward into her track", so the cross is the chart's, not a defect). Straight it passes his
right at 0.001 m; the default lane fixes that but bends the milonga baldosa's pelvis rate 0.087 m per beat (seed
3 leader beat 7.14, figure placed at 4.0); two points, (0.0, -0.07) and (0.25, -0.05) in his right foot's frame,
clear both (filtered suite 70 tests, 0 failed).
Chosen: -0.52. Rows that clear: tango.basic8 leader 2, tango.baldosa leader 2, milonga.baldosa leader 2.
Test: Basic8ReboteTests count 2 bound changed from "less than one track" to "at most two tracks past her right
foot", and a new check that his count 3 right is at least 0.04 m right of his left.
End drift: the basic eight ends 0.65 m forward and 0.24 m to his left of its start (middle of his feet). No source
found for the sideways end, so Basic8ReboteTests now pins both at the measured values with a comment saying the
drift is unsourced.
Gate: clean export of 11e9f42 plus the three JSON, Basic8ReboteTests, and OwnFeetClearanceTests with the three
leader 2 rows dropped (export only): 281 tests, 0 failed, 0 skipped, 89 known. Falsified in the export: HEAD's
basic8 JSON fails "count 3: his right is -0.06 m to the right of his left, his feet cross"; the new JSON with
counts 7 and 8 moved 0.06 m right fails "the basic eight ends 0.18 m to his left" (and the validator's end shape).

### DG-96 round 2: hands and pelvis fixed, blocked on her steps 1 and 2

Bundled on clean exports of 3fc53b0 (with the three basic eight rows dropped). With the old constants and
OUT_FINISH_SHIFT (0, -0.04): 26 failures, now including 9 in body-r12's new ballroomHoldIsTheBallroomFrame (his
knuckles 0.17 to 0.20 m past her spine, his left hand below his shoulder, beats 3.6 to 4.1, her step 3 outside).
Fix found: pair her RF on 3 with his LF as the five step does (new OUT3_OP option): local(l3, 135, OX + OP, D),
torsos (115, 295). Grid (ProbeR12, legs min, then filtered suite):
| OUT3_OP | finish shift | legs | follower 2 own feet |
| 0.10 | (0, -0.04) | 0.0640 | 0.020 (new) |
| 0.10 | (0.08, -0.08) / (0.12, -0.08) | 0.0776 / 0.0850 | 0.020 |
| 0.06 | (0.08, -0.08) / (0.12, -0.08) | 0.0769 / 0.0844 | clear |
| 0.02 | (0.12, -0.08) | 0.0829 | 0.016 |
| 0.14, 0.18 | (0.12, -0.08) | 0.0851, 0.0856 | 0.000 at 0.14 |
OUT3_OP 0.06 with (0.12, -0.08), full suite: 281 tests, 13 failures. All hands, legs, margin, pelvis rate and
grounding pass. Left: own feet leader 0 to 5 and follower 0, 1, 3, 4 (0.004, 0.000, 0.000, 0.001, 0.000, 0.000;
0.011, 0.000, 0.000, 0.000), the same set of movements, standing feet and gaps (within 0.005) as the lady in line
rows; the pelvis level pins (measured follower 0.029, leader 0.025, human figure); the rhythm table.
With the figure registered in BallroomFigureTests (timing, turn, level, the chart test run for both ids, and a new
outside on 3 / in line on 4 check, kept in DerivedData/content-r12-BallroomFigureTests.ort-outside.swift) one more
fails: travelCuesMoveTheFootThatWay, her RF on 3 ("Right foot forward across your body") travels 0.250 m BACK.
Cause: after steps 1 and 2, shared with the lady in line version, her RF already stands beside him on his right
(0.25 m to his right, level with him), so any mark in front of him that the hold accepts is behind it. The lady in
line version has the same defect: her RF on 3, cued "Right foot forward in line with your partner", travels 0.255 m
back (from (0.12, 0.55) to (0.099, 0.211), her facing 315); the cue test skips it because its pattern needs a comma,
"across" or the end after "forward". Fixing either needs her steps 1 and 2 reshaped (her step 2 LF to carry her
round in front of him), which changes the bundled in line figure and its held rows. Not bundled. DEFER(DG-96)

### DG-163 outside swivel, round 2 (not bundled)

Bundled on a clean export of 3fc53b0: 281 tests, 17 failures. Margin 0.0649 at beat 1.50 is the LF walk into the
rock turn, the same movement and value as the exempt ballroom.tango.rock.turn (DG-143), so it needs that exemption
extended, not a content change. Her torso on swivel step 1 turned an eighth with his CBMP (new OS1_FTURN = -45)
clears PoseDetailHeadTests (turn out 45 at beat 12), handsRestOnThePartnersBack and ballroomHoldIsTheBallroomFrame
(HumanRig + head filter: 2 failures left, from 5). Still failing:
- backArmsWrapRoundThePartner: her left forearm in his chest at beat 14.19 (swivel step 2, PP), closest 0.442 of
  the ellipse; OS_FBODY 0 makes it 0.286, -40 moves it to beat 15.61 at 0.343. His right forearm 0.911 at 12.06.
- joinedHandsMeetPalmToPalm: hands 0.008 m out beyond his left shoulder (0.036 with OS_FBODY 0), needs 0.06.
- Own feet, not in any held row: leader 7 (0.002, open finish RF forward across), leader 8 (0.000, swivel LF back
  in CBMP), follower 9 (0.009, LF closes behind), 11 (0.000, point), 14 (0.000, closed promenade turn).
- Pelvis level range: follower 0.153 m and leader 0.099 m (human figure); every other ballroom row is 0.062 or less.
- SolverPelvisRateTests 0.333 m per beat (seed 5 leader beat 53.40); staccato m1 leader moving 0.510;
  FeetMotionTests 150 to 179 band, m8 leader turn 160.9 degrees not slowing; level pins and rhythm table.
None of these was shown to need an unsourced chart change; they are open, not blocked. DEFER(DG-163)

### DG-111 rock turn step 5 in CBMP: shape found, own feet block it

New RT4 and RT5 constants in rock_turn (defaults regenerate every JSON byte identical). Python grid over 1728
combinations of step 4 (back 0.06 to 0.18, her pairing frame -55 to -10, his left from his right or from where it
stood) and step 5 (his RF side -0.02 to 0.02 of his LF line, back 0.04 to 0.15, her pairing -50 to 10), checked on
the chart tests' own measures for walk_rock and side_step_rock (her step 2 landing, rock under 0.25, her step 6
under 0.6, his step 6 side and close at least 0.15). 816 pass with her LF on step 5 on or across her RF's line
(CBMP); 118 also keep her step 5 under 0.58 m and his step 5 over 0.25 m. Probed (legs, own feet), e.g.
RT4 (0.12, -25, from his right -0.10), RT5 (-0.02, 0.10, -30): legs unchanged (rock.turn 0.0649 at beat 1.50, step
5 0.108; side.step 0.0923), validator clean, but new own feet crosses: rock.turn leader 5 and 6 (0.000) and follower
5 (0.007) and 6 (0.000); side.step the same at 7 and 8. Every candidate adds 4 such rows per figure (best 0.000 to
0.027). foot_routes cannot route them (the standing foot turns more than 22.5 degrees or a mark is inside it). A CBMP
step puts the free foot on the standing foot's line, which is what OwnFeetClearanceTests flags, so closing DG-111
needs main's ruling on whether CBMP rows may be held. DEFER(DG-111)

### DG-40 resolucion

Not stale, as main pointed out: no figure is named resolucion. The only precise source in the repo is the round
dance chart in documentation/research/2026-12-03-tango-geometry-research.json: "Position 6: Next 3 steps are the
resolution, or resolucion. LF forward, in line, in CBMP Position 7: RF side Position 8: LF feet together", that
is basic eight counts 6 to 8 from her cross. As a figure of its own it starts with his weight on the right and her
feet crossed; StepValidator requires every figure to start with the leader on his left in the collected hold
(ruling f), so it cannot be written without a validator change (main's). Proposed to main: a declared start
shape, placed by the chaining only after a figure that ends in it. Until then it is tango.basic8 counts 6 to 8.
DEFER(DG-40)

Main's ruling (2026-12-05): DG-40 is closed, ruling (a). No standalone resolucion figure and no validator change;
the resolucion is tango.basic8 counts 6 to 8. The DEFER above is void.

### DG-168 travel cue test widened; in-line ORT cannot be reshaped by tuning

BallroomFigureTests.travelCuesMoveTheFootThatWay checks every "Left/Right foot forward/back" cue whatever follows
(the old pattern stopped at ",", " across" or the end). Three cue forms read as the syllabus gives them, approved
by main: "a little to the side" measured from the standing foot in the facing the foot lands in (rock turn lady
step 2, "RF fwd and slightly to side", lands 0.088 m forward and 0.067 m to the side of her LF); "with the turn"
in the facing after the step (ORT leader step 3 "backing LOD", 0.399 m straight back); "in promenade" along the
couple's line of travel, the centre of the four feet (walks 5, promenade 3, five step 6 run exactly along it).
Measuring every cue in the halfway facing instead failed side.step leader 2 and ORT follower 3. On HEAD content
the widened test fails only open.reverse.turn follower movement 2, her RF cued forward and travelling 0.255 m back.

Why the in-line ORT will not tune: her step 1 RF back goes along DC, which carries the RF 0.16 m along LOD (DC
turned 45 right); the couple then turns 3/8 about its centre, leaving her body about 0.31 m further back along LOD
than her RF. For step 3 "RF fwd" to travel 0.08 m forward the couple centre must move about 0.4 m along LOD over
steps 2 and 3 (0.7 times step 2's travel plus step 3's); HEAD moves 0.2 m. Python grids (DerivedData/
content-r12-ortin.py, about 300k layouts of STEP1_BACK, F2_OFFSET, L2_OFFSET, IN_LINE_AHEAD/FRAME, L4_FRAME/AHEAD,
BACK4 and the couple travel on 1 to 3) found about 1100 that pass every travel cue, the chart's step 2 (her LF to
her side and slightly forward in the LOD facing), reach under 0.6 m and centres 0.2 to 0.45 m. 124 probed with the
solver all bring the legs together on movements 1 to 4 (best 0.0075 m; HEAD 0.0788 m): her rounding in front of
him puts her legs through his. A redesign (more couple travel on 2 and 3, a routed step 2, steps 4 to 6 re-placed,
new own feet rows and level pins) is with main as option (a); option (b) holds the row as a known issue. DEFER(DG-168)

### DG-138 marks, round 12

Cleared (34f4be9, committed by main): walks link step 1 lands 0.06 m across his RF line (leader 2, follower 2);
back corte step 2 0.30 m back on the line with her paired in the 42 frame, and her close on 4 without the collect
point (leader 1). Sanguchito: her back step on 2 is 0.30 m, was 0.25 (follower 5).
Not cleared, measured on 2026-12-05 with ProbeR12, each a DEFER(DG-138) in the script:
- promenade 0 (link from closed feet): any crossing drags his LF through his RF toe; 0.32 m ahead on the line
  clears it but his pelvis moved 0.140 m (pin 0.042) and the link 2 move aside jerked.
- sanguchito follower 0: her LF 0.10 m beside her RF clears 1 and 2 but his RF goes 0.24 m wide of his ankle,
  her RF is moved aside on its mark, and the kit test process crashed (Index out of range, signal 5; JSON kept in
  DerivedData/content-r12-probe-crash). Reported to main.
- sanguchito leader 3: the sandwich puts his feet round hers by design.
- parada follower 4: her LF lands home across her RF toe; no angle helps; moving her ocho RF out and routing the
  way home brings her LF 0.003 to 0.026 m from his parada foot.
- ORT leader 0: waits for the DG-168 redesign.

### DG-117 shorter ballroom strides (WALK 0.27), measured, not landed

Every ballroom figure regenerated at WALK 0.27 on an export of 47294bc (FeetMotionTests.ballroomTangoHoldsItsLevel,
movements that would not route left straight): walks follower 0.043 to 0.029 m, walks leader 0.035 to 0.034 m;
every other ballroom row unchanged. foot_routes then cannot route walks leader 1 and follower 1 or rock.turn
leader 0, follower 0 and follower 1: at 0.27 the free foot starts toe to heel behind the standing foot (walks
leader 1: 0.019 m centreline to centreline, 0.046 needed), which OwnFeetClearanceTests flags whatever the route.
Clearing it needs wider walk tracks, a geometry change to every walk, not a route. Reported to main; stopped
there as main asked. DEFER(DG-117)

### DG-163 bundled in an export (47294bc), 13 failures

With the margin exemption extended to ballroom.tango.outside.swivel at 0.0649 (the rock turn's LF walk, beat 1.50)
the exemption holds. Still failing: the timing table (BallroomFigureTests, mine); the m8 leader turn band (160.9
degrees, 0.448, mine); own feet leader 7 and 8, follower 9, 11 and 14; level pins for both roles; staccatoAllowed
for m1 leader 0.510; HumanRig joinedHandsMeetPalmToPalm and backArmsWrapRoundThePartner; SolverPelvisRateTests
0.333 m per beat (seed 5 leader beat 53.40). The arms and the pelvis rate are not content. Left unbundled.
DEFER(DG-163)

### DG-168 single standing foot rule, tried

Every forward or back cue measured as where the foot lands from the standing foot, in the facing it lands in,
fails 10 cues on 47294bc content: ORT follower 2 (0.121 ahead, 0.214 side) and 3 (0.089, 0.132); rock.turn and
side.step step 5, his RF back landing 0.04 m forward of his LF and 0.12 to the side, her LF 0.053 ahead and 0.094
to the side (DG-111's short step 5); five.step follower 2 "Right foot forward, outside your partner" (0.089,
0.147); back.corte follower 1 "across your body" (0.168, 0.192); the three "in promenade" cues. Committed instead
the three readings main approved (47294bc), with the ORT as a known issue.

### DG-168 option (a) and DG-96, tried in exports of 47294bc, neither ships this round

In line redesign: with his step 2 side travel added to the grid (124k layouts), 469 pass reach, centres and
spacing; none passes all four of her foot cues with margin (best: her step 3 RF 0.03 m ahead, 0.07 to the side).
The 124 solver probes of cue passing layouts all brought the legs to 0.0075 m or less. With OX 0.06, D 0.32 and
the solver's leg capsules a lady truly in line in front of a man backing along her line has her legs through his.

Lady outside (open_reverse_outside bundled beside the in line ORT, draft tests from
DerivedData/content-r12-BallroomFigureTests.ort-outside.swift): 296 tests, 31 failures. Not content: HumanRig
ballroomHoldIsTheBallroomFrame 9 (his knuckles 0.17 to 0.20 m past her spine, beats 3.1 to 4.1, her outside step),
joinedHandsMeetPalmToPalm, backArmsWrapRoundThePartner; continuousAcrossStepBoundaries (follower jumps at beats
4.47, 4.55); SolverPelvisRateTests 0.288 m per beat; grounding pitch 5.3 and 5.5 degrees. Content or rows: own
feet leader 0 to 4, follower 0, 1, 3, 4; margin 0.0700; her step 5 RF travels 0.622 m (limit 0.6); m3 follower
stops at the collect point (0.217); her step 3 "outside your partner" cue reads 0.095 ahead, 0.250 to the side
(needs an outside partner reading in the travel test); level pins for both roles. Blocked on the hold arms
following her to his right side (body). Reported to main. DEFER(DG-96) DEFER(DG-168)

### DG-172 five step her step 3, fixed

De Boer five_step.html (fetched 2026-12-04, docstring of five_step): lady 3 "RF fwd in CBMP, OP". She was
paired 0.10 m outside the closed hold, landing 0.089 m ahead of her LF and 0.147 m to its right: a side step.
Now FIVE_F3 places it from her LF: (0.18 ahead, 0.08 right), FIVE_F4 0.03, her step 5 point collect off.
Grid via the probe (ahead 0.14 to 0.22, side 0.06 to 0.10, F4 0 to 0.06): F4 0 leaves her own feet through
each other on 3 and 4; side 0.10 brings legs to 0.050 to 0.074; (0.22, 0.06, F4 0.06) puts his right forearm
inside her chest ellipse at beat 3.48 (0.946, HumanRigTests.backArmsWrapRoundThePartner); without collect off on
4 her point turns straight back at the collect point (0.073). Not on her LF's line: a CBMP step on the line
needs 0.295 m to clear heel over toe, longer than his 0.30 back step allows her round him.

### DG-163 prepared, still unbundled

Swivel step 1 (m8) leader collect off: bundled in an export of adbde33 the 160.9 degree turn back no longer
fails freeFootPassesTheCollectPointAtSpeed, and own feet leader 8 clears too. Timing row and exemption are in the
outside_swivel_figure docstring. Still failing with it bundled (301 tests, 12 failures): timing table and margin
(both land with bundling), HumanRig backArmsWrapRoundThePartner and joinedHandsMeetPalmToPalm, SolverPelvisRate
0.333 m per beat, own feet leader 7, follower 9, 11, 14, staccato m1 leader 0.510, level pins. DEFER(DG-163)

### Sanguchito hand reach (app HumanFigureTests.skeletonLandsOnThePose, after 2ceb14a)

Her 0.30 m back step on 2 put her left hand 0.0323 m off its target at beat 4 (gate 0.01). Kit proxy, the hand
target's distance from her estimated left shoulder over her arm's reach: 0.852 at 419f9da, 0.919 at 2ceb14a.
Grid (back 0.28 / 0.30, back step turned 0 to 30 degrees toward him, her chest ft 215 / 230 / 245): turning
the step toward him lowers it (0.65 to 0.84) but puts her right through her left on 5 again and legs to 0.055 to
0.058 m. Her chest at 215 with no foot moved: 0.844 at beat 4, 0.849 at most from step 2 on. SAND_FT = 215.
App HumanFigureTests 15 of 15 with it; with HEAD's JSON skeletonLandsOnThePose fails in both mirror modes. Kit
302 of 302, 0 skipped.

### DG-163 pelvis rate (solver-r12 notes 7022301), fixed in the script, still unbundled

Single figure probe (worst second difference of pelvis height, 0.01 beat, both roles) by OS2 ahead and m11
leader route: 0.20 lane 0.333, none 0.201, forward first points 0.212; 0.14: 0.246 / 0.158 / 0.163; 0.12: 0.217 /
0.144 / 0.151; 0.10: 0.152 / 0.127 / 0.131; 0.08: 0.116 with every route. OS2 = (-0.15, 0.08), lane kept: the
forward first points [(-0.32, 0.10), (-0.30, -0.10)] brought his left 0.167 m from his ankle
(CouplePoseSolverTests.freeFootComesInBesideTheStandingFoot wants 0.15). m10 leader collect off (with the
shorter step it turned back 162.6 degrees at 0.321). Bundled in an export of a7c909b with the timing row and
exemption: SolverPelvisRateTests passes; 19 failures, all others than before plus BallroomFigureTests checks the
timing mismatch had hidden: levelsMatchTheSyllabus and everyFigureDeclaresTheTurnItMakes (table rows),
everyStepChangesWeight (m9 and m11, no weight steps by design), the landing test step 5 (DG-111, as rock.turn),
travelCues m7 leader 0.33 ahead 0.46 side, m7 follower, m8 leader LF back 0.0 ahead 0.14 side, m8 follower RF fwd
-0.01 ahead. Level: follower 0.084 m, leader 0.035. DEFER(DG-163)

### DG-111 probe (script metrics only, nothing changed)

Chart re-read, de Boer rock_turn.html (fetched 2026-12-05): man 3 "Transfer weight to RF, R side leading", 1/8
between 2 and 3, facing DW against LOD; 4 "LF back, small step, turning shoulders strongly to R", backing DC; 5
"RF back", commence to turn L, backing DC; 6 "LF to side & slightly fwd", 1/4 between 5 and 6, body turns less;
7 "RF closes to LF, slightly behind". Lady 4 "RF fwd, small step, R side leading"; 5 "LF fwd"; 6 "RF to side &
slightly back"; 7 "LF closes to RF, slightly in front". de Boer gives no CBMP on 5 (Dance Central does).
Today: his 4 is 0.12 back from where his left was (0.367 behind his right), his 5 lands 0.04 behind and 0.12
right of his left, her 5 is 0.445 long, her 6 0.564, her close 0.403.
Grid (RT4 back 0 to 0.12 placed from his right, 0.06 to 0.14 to its left, her frame -55 / -75; RT5 back 0.12 to
0.28, side 0.06 to 0.12, her frame -50 / -70; 216 cases, plus RT5 alone 36): her step 6 grows with his step 5's
back distance whatever step 4 does: 0.564 at 0.04, 0.643 to 0.655 at 0.12, 0.72 at 0.20, 0.80 at 0.28; her close
is 0.403 to 0.544 in every case. No case passes the landing test on 5 (0.05 m back, more back than to the side)
with her step 6 under 0.6. Her step 6 is paired to his in the turned hold, so the quarter turn of the hold swings
her right round; the fix is in how steps 6 and 7 are placed (about the couple's centre, as the ORT's closed finish
does), not steps 3 and 4. DEFER(DG-111)

### DG-163 swivel end torso (joined hands, body-r12)

de Boer outside_swivel.html (fetched 2026-12-05): man 2 "Pointing DW", "1/8 to L between 1-2, body turns less",
commenced "body facing Wall"; lady 2 "Facing LOD", PP, no "body turns less". Script: OS_FBODY 0 (her body faces
LOD with her feet in m9 and m10), OS2_TORSO -30 (his body between Wall and DW, a choice in that range). Bundled in
an export of 6900267 with the timing row and exemption, HumanRigTests.joinedHandsMeetPalmToPalm out past his
left shoulder: 0.008 m at (her -20 off her feet, his -20), 0.036 at (0, -20), 0.068 at (0, -30) and (0, -45).
backArmsWrapRoundThePartner still fails: his right forearm at beat 12.06 (0.911 of her chest ellipse, the outside
offset) and her left forearm at beat 14.19, already there before (0.442, 3 frames), now 0.278, 2 frames. No
ballroom source found that gives the outside partner offset as a distance: sources describe the foot landing
beside the partner's feet on offset tracks (ballroompages outside-partner glossary), not how far. DEFER(DG-163)

### DG-174 sacada hand reach

Skeleton shoulder probe (HumanRigTests.armsReachTheirTargetsFromTheSkeletonsShoulders' measure on single figures)
over her step 2 (R2 radius, angle) and her chest on 2 (f2 torso): HEAD (0.44, -70, 138) 0.0589 m at beat 4.05.
Chest alone: 120 0.019, 155 0.045. Radius alone at 138: 0.40 0.018, 0.38 0. Legs by radius and angle: 0.38
0.055 / 0.067, 0.40 0.075 / 0.084, 0.41 0.085 / 0.093, 0.42 0.095 / 0.103, 0.43 0.105 / 0.112 (-65 / -70),
0.44 0.121. Chosen (0.41, -70, chest 125): 0 on every frame, legs 0.093. Chest 120 is a full quarter off her
feet (210); 130 at 0.41 still missed by 1.1 cm. Kit 304 of 304 with the mark dropped; with HEAD's JSON the test
fails from beat 3.55 (0.0589 at 4.05).

### DG-111 closed finish about the centre: grid, no row lands (ruling (b), HEAD kept)

Design tried (patch kept outside the repo): step 5 a true back step RT5 = (side, back, her frame); steps 6 and 7
both held() about a centre RT_FINISH_MIX of the way from the anchor that puts his left 0.28 m beside his right
to the point between the four feet; ROCK6_VIA_FROM_RIGHT None. Main's gate for a row: landing test passes for
both roles at step 5, her step 6 at most 0.6 m, leader level within the pins (rock turn 0.038, side step 0.037,
test tolerance +0.003), his close at least 0.06 m, his step 6 at least 0.10 to the side and slightly forward.
Also needed: legs 0.06 (LegClearanceTests, leader left pairs) and no new own-feet rows.

Geometry (rock turn; side step within 0.005): with frame -60 and back 0.12 to 0.16, mix 0.2 to 0.4 meet the
landing, her step 6 (0.49 to 0.60), close (0.06 to 0.09) and side (0.12 to 0.20, ahead 0.01 to 0.02). Frame -50
adds follower own-feet rows (f5 0.040, f6 up to 0.015); frame -70 fails her landing below back 0.20.
Level (max of mannequin and human, leader), mix has no effect:

| back | side | rock turn | side step | legs rt / ss |
|---|---|---|---|---|
| HEAD 0.04 | 0.12 | 0.034 | 0.033 | 0.0649 / 0.0923 |
| 0.06 | 0.06 | 0.036 | 0.034 | 0.054 / 0.052 (landing fails) |
| 0.08 | 0.06 | 0.038 | 0.036 | 0.056 / 0.052 (her landing fails) |
| 0.08 | 0.03 | 0.039 | 0.038 | 0.065 / 0.092, his own feet l5 0.038 l6 0.033 |
| 0.10 | 0.06 | 0.040 | 0.038 | 0.056 to 0.058 / 0.053 |
| 0.10 | 0.03 | 0.040 to 0.041 | 0.039 to 0.040 | 0.056 to 0.058, his own feet l5 0.037 |
| 0.12 | 0.06 | 0.042 | 0.040 | 0.0649 / 0.088 |
| 0.14 | 0.06 | 0.044 | 0.042 | 0.0649 / 0.091 |
| 0.16 | 0.06 | 0.045 to 0.046 | 0.044 | 0.0649 / 0.092 |
| 0.20 | 0.06 | 0.050 | 0.048 | 0.0649 / 0.092 |

The step 5 depth that the landing test needs (0.10 m or more for her, with his side 0.06) either lifts his
pelvis over the pin or brings his left leg under 0.06 m of hers at beat 9.5 (11.5 in the side step). No row
meets every gate. A forward shift of the finish centre (RT_FINISH_AHEAD) was not needed for the side gate.

### DG-163 later pass: m7, m8 travel, m9 and m11 weight (2026-12-05, nothing changed in the script)

Bundled in an export of 54d421a with the timing row, BallroomFigureTests: m7 leader RF 0.33 ahead 0.46 side, m7
follower LF 0.49 back 0.50 side, m8 leader LF 0.0 back 0.14 side, m8 follower RF 0.01 0.06 (net travel). From the
standing foot in the facing before, all four land as the chart says (m7 0.30 ahead / behind, cross 0.18 and 0;
m8 0.30 back cross 0.04, 0.29 ahead). m7's side is where rock turn step 6 left the free foot (his 0.28, hers about
0.5, DG-111); m8 is a replace (his LF already 0.30 behind his RF). Content grid (level = ballroomTangoHoldsItsLevel's
measure alone; HEAD leader 0.035 follower 0.084, pelvis rate 0.116): OS1_L back 0.42 / 0.46 / 0.50 gives leader
0.127 / 0.156 / 0.189, follower 0.153 / 0.192 / 0.251, m8 passes from 0.46 (needs her m8 route dropped, no cross);
OS7 ahead 0.14 to 0.22 with OS1_L 0.30 gives leader 0.058 (m8 passes at 0.14 only); with OS1_L 0.36 leader 0.089,
follower 0.103, pelvis rate 0.246. Every content fix adds bob (DG-117), so none taken. m9 (he holds, she closes
without weight) and m11 (both point) need withoutWeight as a set and a free foot placed by either role. Turn row 0,
level advanced. Rows and the proposed travel reading sent to main. DEFER(DG-163)

### Handover: what bundling the outside swivel needs (DEFER(DG-163), 2026-12-05)

Content side is done until body-r12's arms land (DG-96 / DG-163 arms). To bundle:
1. `author_steps_ballroom.py` main(): add `outside_swivel_figure()` to `figures` and drop the DEFER(DG-163) line.
2. BallroomFigureTests rows (paste-ready):
   - timing: `"ballroom.tango.outside.swivel": [2, 2, 1, 1, 2, 1, 1, 2, 1, 1, 1, 1, 2, 1, 1, 2],  // LF walk S, rock turn S Q Q S Q Q, open finish S, swivel S (step, swivel) Q Q, closed promenade S Q Q S`
   - turn (everyFigureDeclaresTheTurnItMakes): `"ballroom.tango.outside.swivel": 0` (all four feet end at their start angles)
   - levels: add `"ballroom.tango.outside.swivel"` to `advanced` (de Boer lists it as Silver)
   - withoutWeight: `"ballroom.tango.outside.swivel": [9, 11]`, and the placed check must accept either role's free
     foot (m9 he holds, she closes LF without weight):
     `let placed = m.leader.placement(before.leader.weight.other).pos != before.leader.placement(before.leader.weight.other).pos || m.follower.placement(before.follower.weight.other).pos != before.follower.placement(before.follower.weight.other).pos`
   - landing known issues: `"ballroom.tango.outside.swivel 5 leader": "DG-111", "ballroom.tango.outside.swivel 5 follower": "DG-111"`
3. travelCues m7 and m8, both roles: known issues under DEFER(DG-163) (main's ruling: no fitted gate, a reading
   chosen to pass four rows with 1 to 3 cm margins is not one the chart gives). Row keys and where each lands from
   the standing foot, in the facing before the step, which is how the chart places a CBMP step:
   - `ballroom.tango.outside.swivel movement 7 leader right`: net 0.33 ahead, 0.46 side; from his LF 0.30 ahead, 0.18 across
   - `ballroom.tango.outside.swivel movement 7 follower left`: net 0.49 back, 0.50 side; from her RF 0.30 behind, 0.00 across
   - `ballroom.tango.outside.swivel movement 8 leader left`: net 0.00 back, 0.14 side; from his RF 0.30 behind, 0.04 across
   - `ballroom.tango.outside.swivel movement 8 follower right`: net 0.01 ahead, 0.06 side; from her LF 0.29 ahead, 0.06 to the side
   m7's side is where rock turn step 6 left the free foot (DG-111); m8 is a replace. Content fixes all add bob (above).
   withoutWeight is a set since the commit after 7ede139: add `[9, 11]` and the either-role placed check.
4. Pins to add: FeetMotionTests.pinnedLevel rows (alone: leader 0.035, follower 0.084, the follower over the 0.060
   of the other figures, DG-117), FeetMotionTests exemption 0.0649 and the swivel's 150 to 179 turn band rows
   (m8 and m10 leader collect off already), LegClearance and OwnFeet rows (alone: legs 0.0649; own feet held=false
   l7 0.002, f9 0.014, f11 0.000, f14 0.000, check against OwnFeetClearanceTests' known list, solver-r12's file).
5. Arms: joined hands and her left hand in PP (OS_FBODY 0, OS2_TORSO -30, V 75) wait on body-r12's arm model.
Scratch tools: DerivedData/content-r12-trav.py (travel readings per movement), content-r12-gate.py (gate list),
ProbeLevel / ProbeR12 / ProbePelvis files in DerivedData.
