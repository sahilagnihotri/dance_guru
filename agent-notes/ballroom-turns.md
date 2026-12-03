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

### Deferrals
- Open reverse turn lady outside: it needs curved foot paths, or via points, in the solver. Proposed TODO:
  "DG-86b Author the open reverse turn lady outside once the solver supports curved foot paths."
