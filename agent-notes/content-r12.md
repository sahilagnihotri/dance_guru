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
0.072 m, so nothing to change. Recommend closing DG-84.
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
