# ballroom-turns

## ballroom-turns 2026-12-03

### DG-86 open reverse turn, closed finish

Sources:
- de Boer, Tango, open reverse turn: http://dance.djurredeboer.nl/standard/tango/open_reverse_turn.html
- Dance Central, open reverse turn lady outside: https://www.dancecentral.info/ballroom/international-style/tango/open-reverse-turn-lady-outside/

Authored as `ballroom.tango.open.reverse.turn`, intermediate, timing Q Q S Q Q S (beats 1 1 2 1 1 2, 8 beats),
`ends_turned_by` 270. The leader starts facing DC, written as 0 in the figure frame.

Standing foot alignment per step, as the chart gives it:
- leader 0, 90, 135, 135, 270, 270 (DC, backing DW, backing LOD, backing LOD, pointing DW, facing DW)
- follower 180, 315, 315, 360, 450, 450

Variant: lady in line, not lady outside. With lady outside, her RF has to pass round in front of his LF on step 5.
Foot paths are straight lines in the solver, so the two feet met (measured clash 0.000 to 0.028 m). The hand lean
check also failed in that variant.

Measured on the committed JSON. "Travel" is the larger of each dancer's two feet. "Centre gap" is the distance
between the partners' foot centres at the end of the movement.

| Step | Beats | Leader travel (m) | Follower travel (m) | Centre gap (m) |
|---|---|---|---|---|
| 1 | 1 | 0.162 | 0.229 | 0.363 |
| 2 | 1 | 0.388 | 0.265 | 0.288 |
| 3 | 2 | 0.445 | 0.341 | 0.330 |
| 4 | 1 | 0.422 | 0.382 | 0.363 |
| 5 | 1 | 0.144 | 0.551 | 0.217 |
| 6 | 2 | 0.310 | 0.292 | 0.326 |

Leg clearance (LegClearanceTests): 0.061 m at beat 5.70, leader left thigh to follower right thigh. The other
ballroom figures measure 0.061 to 0.073 m.

Approximations forced by straight foot paths:
- Her step 1 RF "back across the body" and her step 3 RF travel run partly sideways rather than straight along
  LOD.
- Her step 3 and step 4 feet are placed well ahead of his (IN_LINE_AHEAD 0.32, L4_AHEAD 0.40), so the pair is far
  enough apart for the 135 degree turn on step 5.
- The parameters came from a sweep that kept leg clearance at 0.06 m or more and kept the travel cues
  ("Right foot back", "Left foot forward") travelling mostly along the facing. The sweep scripts were in the
  session scratchpad and are not committed.

Tests (BallroomFigureTests), each falsified by mutating the generated JSON or the bound, then restored. The
regenerated JSON is byte-identical to the restored one.
- `everyFigureKeepsItsSyllabusRhythm` now has the open reverse timing. Last beat set to 1: FAIL. Restored: PASS.
- `levelsMatchTheSyllabus` allows the open reverse turn as intermediate. Level set to beginner: FAIL. Restored:
  PASS.
- `openReverseTurnTurnsThreeQuartersLeftIntoTheClosedFinish` (new):
  - `ends_turned_by` set to 180: the netTurn and validator end shape checks FAIL.
  - Leader step 2 standing angle set to 80: the angle check FAILS.
  - Travel bound lowered to 0.45: FAIL at 0.551 m. Gap lower bound raised to 0.25: FAIL at 0.217 m.
  - Restored: PASS.
- Clearance is covered by the existing `partnersLegsNeverMeet`. It failed during tuning on the clashing variants
  (0.021 to 0.028 m) and passes on the committed one.

Kit suite after DG-86: 183 tests in 22 suites, all passed, 0 skipped.

### DG-85 alignments: back corte three eighths (partial)

Sources: agent-notes/ballroom-research.md lines 86 to 88. These are the ISTD book wording via Dance Central
(https://www.dancecentral.info/ballroom/international-style/tango/), and de Boer
(http://dance.djurredeboer.nl/standard/tango.html, corte chart). The man commences backing LOD and ends facing
DW, for a net turn of 3/8 left. Step 2 RF back in CBMP, backing DC, is an eighth. The quarter comes between 2 and 3.

Authored `ends_turned_by` 135 for `ballroom.tango.back.corte`:
- leader standing feet 0, 45, 135, 135
- follower standing feet 180, 225, 315, 315

Steps 3 and 4 are placed with `held()` about a point 0.7 of the way from his standing right foot's hold centre to
the four feet's mean (BC_MIX). Step 2 RF lands 0.25 m back along the 45 facing from the LF, on the LF's line
(BC_SIDE2 0.0), for CBMP.

Measured:

| Step | Beats | Leader travel (m) | Follower travel (m) | Centre gap (m) |
|---|---|---|---|---|
| 1 | 2 | 0.300 | 0.300 | 0.326 |
| 2 | 1 | 0.431 | 0.513 | 0.301 |
| 3 | 1 | 0.221 | 0.541 | 0.230 |
| 4 | 2 | 0.272 | 0.203 | 0.325 |

Leg clearance is 0.074 m at beat 3.70, leader left thigh to follower right thigh. It was 0.073 m on the old
straight version. With BC_SIDE2 0.08, off the line, it is also 0.073 m.

Tests:
- `backCorteTurnsThreeEighthsLeftIntoTheClosedFinish` (new) pins netTurn 135, no validator issues, the standing
  angles above, and travel under 0.6 m. With the previous straight-back JSON put back: FAIL (netTurn 0, angles all
  0 and all 180). Restored: PASS.
- `backCorteTravelsBackForTheLeader` used to assert the straight version, with every leader angle 0. It went red
  on the turned figure, which is correct, since it encoded the missing turn. It is rewritten to pin the backward
  travel plus the step 2 CBMP: RF no more than 0.01 m to the right of the LF's line. With BC_SIDE2 0.08: FAIL at
  0.080 m. Restored: PASS. The regenerated JSON is byte-identical to the restored one.

Kit suite after the back corte: 184 tests in 22 suites, all passed, 0 skipped.

Not done in DG-85, see Deferrals: walks curving 1/8 left, the progressive link's turn to promenade, the side
step's 1/8 left, CBMP on the other figures' crossing steps, and an explicit net turn test for every figure.

### Deferrals
- Open reverse turn lady outside: it needs curved foot paths, or via points, in the solver. Proposed TODO:
  "DG-86b Author the open reverse turn lady outside once the solver supports curved foot paths."
- DG-85b: The tango walks curve 1/8 to the left (DW to LOD, [A] line 45). That needs the progressive link
  re-authored from the LOD facing, and the source disagreement on the link's turn resolved. Research line 49 says
  no foot turn for the man; the brief says 1/8 to promenade. Proposed TODO: "DG-85b Curve the ballroom tango walks
  1/8 left and turn the progressive link 1/8 into promenade, after checking de Boer progressive_link against
  ISTD."
- DG-85c: The progressive side step turns 1/8 left over steps 1 to 3 (research line 62). rock_turn has absolute
  angles and coordinates, so it has to take a base angle first, and the rock's clearances need retuning. Proposed
  TODO: "DG-85c Turn the progressive side step 1/8 left and dance the rock turn in the turned frame."
- DG-85d: CBMP on the crossing steps of walks, link and side step, plus a netTurn test for every ballroom figure.
  Proposed TODO: "DG-85d Pin CBMP placement and the declared net turn for every ballroom tango figure."

