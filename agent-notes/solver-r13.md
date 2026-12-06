## solver-r13 2026-12-07

### R1, the sourced route for the 73 held own feet rows (DG-138, DG-4)

Probe (export of 0d350cb, temporary test): every held row's marks read in the standing foot's frame, the start
in the frame at the start of the movement and the end in the frame at its end (after the pivot), which is the
frame R1's order uses: collect on the start's side, pivot with the free foot held there, extend to the end.

What decides it is which side of the standing foot each mark lies on (x, to the standing foot's right):
- No held row has both marks on one side. That is why the existing route (`besideRoute`, collect, turn with
  the standing foot, step out) refuses them all.
- 5 rows are never offered the route at all, because the chart gives them an authored via or collect false:
  ballroom ORT follower 4 (via), sanguchito follower 6 (collect false), leader 2 (via), leader 3 (collect false),
  leader 4 (via). Content.
- 59 rows are crosses in the dancer's own frame: the end lies across the standing foot's line from the start and
  neither mark is in line ahead of the toe or behind the heel. R1 says the next step then cuts across the
  standing foot, so the marks or turn amounts go back to the chart. Numbers are in the content list below.
- 9 rows have a mark in line with the standing foot (within 0.08 m of its line). Of these, 4 have the mark
  itself touching or overlapping the standing foot, so no route can clear them: promenade follower 0 end (0.000,
  -0.195), promenade follower 1 start (0.000, 0.195), sanguchito follower 1 start (-0.050, -0.060), ORT follower 1
  start (0.000, 0.295) at 0.045 m toe to heel against footGap 0.046. ORT leader 0 end (0.000, 0.210), ORT leader 1
  start (0.000, -0.210), promenade leader 0 end (0.000, 0.195) and leader 1 start (0.000, -0.195) are in line
  but shorter than a foot (0.25 m), so heel and toe overlap. They count as crosses in the 59 above.

Experiment (export only, kept at DerivedData/solver-r13-inline-route.diff): a mark in line beyond the toe or heel
may be reached from the other side, by passing beside the toe or heel first (Moore: the foot skims past the
supporting foot, then is placed on or across its line), with the point beside the toe or heel 0.25, 0.28 or
0.31 m out. Every earlier way is tried first, so no route taken before changes.
- Taken: ballroom.tango.back.corte leader 2 (collect 0.10, point 0.25 ahead) and ballroom.tango.side.step
  leader 3 (point 0.31 behind; 0.25 and 0.28 come in at 0.0460 and 0.0441, under footGap 0.046).
- Refused by 0.1 to 1 mm: ORT follower 0 (best 0.0458), side step leader 2 (0.0457), sanguchito follower 0 (0.0460
  just under, and the ankles under 0.06 once).
- Full kit suite on that export: 308 tests, 7 failed, 0 skipped. Beyond the two unrecorded clears:
  - LegClearanceTests.partnersLegsNeverMeet: back.corte 0.041 m at beat 3.35, leader left shin to follower left
    shin (hard rule 0.06), and ballroomOnlyTheRightThighsComeCloser 0.0454 for the same pair;
  - ClearanceMarginTests: back.corte 0.0408 under 0.072, side step 0.0733 against 0.084;
  - FeetMotionTests.ballroomTangoHoldsItsLevel: side step leader pelvis 0.071 m against its pin 0.037.
So both rows the sourced pass beside clears break partner legs or the pinned level, as round 12's pass aside did.
Not landed. Partner leg clearance stays hard; these need content (marks a foot's width apart or longer) or a
ruling on the side step's level pin and margin.

The collect gap itself: R1 asks for about one ankle breadth. ANSUR II bimalleolar breadth women 67.0 mm, men 74.8 mm,
scaled x1.118 and x1.082 (agent-notes/distance-research.md) gives 0.075 and 0.081 m. The solver's 0.08 is within
5 mm of both, so it stays and is now cited on `BodyDimensions.collectGap`. Collect then pivot order: in the route
the free foot's way is in the standing foot's turning frame, so the order of collect and pivot does not change the
own feet gaps; it changes only where in the room the free foot is while the pivot runs, which matters for partner
legs. Since no held row can take the route (both sides problem above), no timing change was made.

### Content list for content-r13 (via main): rows whose next step cuts across the standing foot

Start (start frame), end (end frame), x to the standing foot's right, y to its toe, metres; turn of the standing
foot over the movement in degrees.
- ballroom.tango.back.corte follower 1: L (-0.120, -0.235) to (0.192, 0.168), turn 45
- ballroom.tango.back.corte follower 2: R (-0.192, -0.168) to (0.163, -0.267), turn 90
- ballroom.tango.back.corte leader 3: R (-0.093, 0.130) to (0.120, -0.065), turn 0
- ballroom.tango.five.step follower 7: R (-0.350, -0.150) to (0.310, 0.000), turn 90 (ruled case)
- ballroom.tango.open.reverse.turn follower 3: L (-0.214, -0.121) to (0.132, 0.089), turn 45
- ballroom.tango.open.reverse.turn leader 0: L (-0.120, 0.065) to (0.000, 0.210), turn 0 (in line, under a foot)
- ballroom.tango.open.reverse.turn leader 1: R (0.000, -0.210) to (0.132, -0.203), turn 90 (start in line, under a foot)
- ballroom.tango.open.reverse.turn leader 2: L (-0.132, 0.203) to (0.094, -0.162), turn 45
- ballroom.tango.open.reverse.turn leader 3: R (-0.094, 0.162) to (0.060, -0.220), turn 0
- ballroom.tango.open.reverse.turn leader 4: L (-0.060, 0.220) to (0.076, -0.180), turn 135
- ballroom.tango.open.reverse.turn leader 5: R (-0.076, 0.180) to (0.120, -0.065), turn 0
- ballroom.tango.promenade follower 3: L (-0.262, -0.302) to (0.207, 0.267), turn 0 (ruled case)
- ballroom.tango.promenade follower 4: R (-0.207, -0.267) to (0.310, 0.000), turn 90
- ballroom.tango.promenade leader 0: L (-0.120, 0.065) to (0.000, 0.195), turn 0 (in line, under a foot)
- ballroom.tango.promenade leader 1: R (0.000, -0.195) to (0.180, -0.080), turn 0 (start in line, under a foot)
- ballroom.tango.promenade leader 4: L (0.177, -0.177) to (-0.200, 0.040), turn 0
- ballroom.tango.walks follower 3: L (0.060, 0.129) to (-0.040, -0.290), turn -135
- ballroom.tango.walks follower 5: L (-0.262, -0.303) to (0.207, 0.266), turn 0 (ruled case)
- ballroom.tango.walks follower 6: R (-0.207, -0.266) to (0.310, 0.000), turn 90
- ballroom.tango.walks leader 3: R (-0.060, -0.129) to (0.180, -0.080), turn -45
- ballroom.tango.walks leader 6: L (0.176, -0.177) to (-0.200, 0.040), turn 0
- tango.basic8 follower 4: L (-0.180, 0.350) to (0.120, 0.030), turn 0
- tango.basic8 follower 6: L (0.120, 0.330) to (-0.240, 0.000), turn 0
- tango.cruzada follower 2: L (-0.120, 0.350) to (0.080, 0.070), turn 0 (into the cross)
- tango.cruzada follower 3: R (-0.080, -0.070) to (0.120, 0.000), turn 0 (out of the cross, behind the heel)
- tango.giro.left follower 0 to 3: L (-0.120, 0.000) to (0.230, -0.350); R (-0.230, 0.350) to (0.350, -0.470);
  L (-0.350, 0.470) to (0.230, -0.350); R (-0.230, 0.350) to (0.350, -0.470); each turn 90
- tango.giro.right follower 1 to 3: R (0.470, 0.350) to (-0.350, -0.230); L (0.350, 0.230) to (-0.470, -0.350);
  R as 1; each turn -90. Follower 4: L (0.350, 0.230) to (-0.120, 0.000), turn 0
- tango.media.luna follower 0, 1, 2: L (-0.120, 0.000) to (0.183, -0.175); R (-0.183, 0.175) to (0.363, -0.279);
  L (-0.363, 0.279) to (0.183, -0.175); turn 60. Follower 4, 5: L (0.243, 0.071) to (-0.423, -0.175); R (0.423,
  0.175) to (-0.243, -0.071); turn -60. Follower 6: L (0.243, 0.071) to (-0.120, 0.000), turn 0
- tango.ocho.milonguero follower 2: R (0.420, 0.000) to (-0.120, -0.250); follower 7: R (-0.120, 0.250) to
  (0.120, -0.250); turn 0
- tango.parada follower 0: L (-0.120, 0.000) to (0.150, 0.080), turn -32; follower 2: L (0.259, -0.400) to
  (-0.120, 0.000), turn -140; follower 4: L (-0.120, 0.000) to (0.046, 0.184) turned 90; follower 5: R (-0.184,
  0.046) turned -90 to (0.120, 0.000)
- tango.sacada follower 2: L (0.081, -0.341) to (-0.120, 0.000), turn -120; follower 5: L (-0.120, 0.000) to
  (0.210, 0.265); follower 6: R (-0.210, -0.265) to (0.120, 0.000), turn 90
- tango.salida.cruzada follower 5: L (-0.120, 0.350) to (0.180, 0.030) (into the cross); follower 7: L (0.120,
  0.330) to (-0.240, 0.000)
- tango.sanguchito follower 7: L (0.014, -0.179) turned 39 to (-0.120, 0.000), turn -80
- vals.turn follower 0 to 7: L (-0.120, 0.000) to (0.128, -0.103), then alternately R (-0.128, 0.103) to (0.332,
  -0.187) and L (-0.332, 0.187) to (0.128, -0.103); each turn 45

Pattern in the turns (giros, media luna, vals.turn, ORT): the end mark is across the standing foot's line because
the standing foot turns less than the body needs for the next step to go straight forward or back from collection
in the dancer's own frame. In every giro row the end read in the START frame lies ahead and to the far side
(e.g. giro.left follower 0 (0.350, 0.230)): a forward cross. R1 reads a molinete as pivot then a straight step, so
the chart's pivots there look short by roughly the angle that brings the end mark in line: for giro.left follower 0,
atan(0.230 / 0.350) puts the end 33 degrees off straight back in the end frame. That is a reading for content to
check against the chart, not a measured fix.

### Cruzada contact allowance (R1 ruling), measured, not added

Probe (export of e6280df): tango.cruzada follower movements 2 (into the cross) and 3 (out of it), tango.salida.cruzada
movement 5 (into it), every 0.02 beat, the 3D depth of the free foot in the standing foot as OwnFeetClearanceTests
measures it, and each ankle's distance from where it stands in the crossed position (the end of the crossing
movement).
- Into the cross (cruzada m2): the free left goes in from beat 5.40, deepest 0.034 m at 5.48 with the left 0.092 m
  short of its crossed mark; the last sample with depth is 5.64, depth 0.002, left 0.043 m short. Nearer than
  that the foot is on the floor (lift 0.002 m or less), so the test does not measure it.
- Out of the cross (cruzada m3): the first sample with depth is 6.58, depth 0.003, the locked right already 0.043 m
  off its locked mark; deepest 0.027 m from 6.78 to 6.90, the right 0.074 to 0.097 m off.
- salida.cruzada m5: depth 0.010 to 0.027 m while the left is 0.139 to 0.216 m short of its crossed mark.
So in the final crossed position itself the locked foot is never lifted while it touches the front foot, and every
sample with depth is passing into or out of the cross, which R1 keeps. An allowance limited to the crossed position
would skip no sample today, could not be falsified on the bundled figures and clears no row. Not added; question
to main.

### OwnFeetClearanceTests on the rig's legs (main's request after e6280df)

`drawn` now grounds with `HumanRig.for(role).legs` instead of a bare `FootShape(ankleHeight:)`. With no heel and
no sole (both default 0 on the rigs) the two are the same value (FootShape is Equatable on ankle height, heel back,
ball forward, heel, sole, all equal). Run on an export of e6280df with the file: 3 tests, 73 known issues, "462
movements, 73 held; closest clear 0.001 m outside at tango.baldosa leader 2 beat 5.37", the same line as before.

### Handover (solver-r13, 2026-12-07)

Landed: 4100e40 (own feet test on rig.legs), 27c181b (collectGap cited as one ankle breadth, these notes). Gate on a
clean export of bebe317 with both: 307 tests, 0 failures, 0 skipped, 92 known issues. throughToday unchanged at 73.
Not landed: the in line pass beside route (DerivedData/solver-r13-inline-route.diff). It clears back.corte leader 2
and side.step leader 3 but breaks partner legs (0.041 m) and the side step's level pin and margin. The cruzada
allowance has nothing to act on yet (see above); waiting for main's answer.
Next for DG-138 is content: the list above, row by row against the chart. Once a row's marks sit on one side of the
standing foot in their own frames, the existing route takes it with no solver change. After any marks change, rerun
the R13 probe (DerivedData/solver-r13-a/Packages/DanceGuruKit/Tests/DanceGuruKitTests/Probe).

### Main's rulings on the above (2026-12-07)

- Cruzada allowance: not written. A rule that skips no sample cannot be falsified; it waits until content puts a
  lifted locked foot on the crossed mark, if ever.
- In line route: stays unlanded (partner legs hard); diff kept at DerivedData/solver-r13-inline-route.diff.
- The giro, media luna and vals.turn crosses go to content-r13 as pivots short of a straight back step
  (fredosaurus: "Step straight back" for the back cross step; R1).
- Queued for re-measure when content lands the pivots and the shod content: the 4 new shod rows from body-r13's
  probe (notes 32c3d7f; her sandal 7.5 cm, his heel 2.5 cm, on rig.legs): ballroom five.step follower 1 0.002 m,
  ocho.cortado follower 0 0.004, ochos.forward follower 0 0.004, sacada follower 1 0.003. Check them shod with the
  route as it stands then, and rerun the R13 probe over the held table.
