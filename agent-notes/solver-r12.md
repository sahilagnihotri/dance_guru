## solver-r12 2026-12-05

### Item 1: DG-138 untraced rows (sanguchito leader 7, basic8 leader 3)

Probe (temporary, export only): `besideRoute` instrumented to log why it refuses, run over every row of
`OwnFeetClearanceTests.throughToday` on HEAD b3f3232, marks read in the standing foot's frames.

- tango.basic8 leader 3: his left walks from (0.080, -0.350) to (0.020, 0.350) in his right foot's frame, both on
  his RIGHT side, so his marks cross his feet (movement 2 puts his right at x -0.50, left of his left at -0.42; movement
  3 puts his left at -0.48, still right of his right). Content, reported to main for content-r12 (the same cross is
  in tango.basic8 leader 2, tango.baldosa leader 2, milonga.baldosa leader 2). The route collects on his right and
  was refused by its own feet gap: 0.0454 m at u 0.72 (local (0.045, 0.217)), as the free heel closes into line beside
  the standing toe; with the collect 1 or 2 cm wider still 0.0443 and 0.0458. Not a pass and not a solver bug as
  such, a route shape that cannot hold x until the heel has cleared the toe.
- tango.sanguchito leader 7: left from (-0.182, 0.290) to (-0.209, -0.034), turned -50 then -45 degrees against the
  standing right (toes in toward it). Refused by its own feet gap 0.0457 m at u 0.38 (local (-0.121, 0.154), turn
  -48): the free foot keeps its turn in while it comes to the collect point, so its toe sweeps past the standing toe.

Change (CouplePoseSolver.besideRoute): a short search of ways instead of one, first that passes every check wins:
collect at collectGap, +1 cm, +2 cm (`besideRouteWider`); for a mark nearly in line ahead of the toe or behind the
heel (|x| < collectGap, |y| > 0.25), a point beside the standing toe or heel (x of the collect, y +-0.25) before the
collect point or after it (`besideRouteKnots`); and each way again with the free foot squared up to the standing
foot at the collect point when it is turned more than 5 degrees on either mark (`BesideRoute.turnAt`, smootherstep
in and out). The first way tried is the old route, so every route taken before is taken unchanged.

Rows cleared (now pass `freeFootPassesBesideTheStandingFoot`, 0.01 beat): tango.basic8 leader 3 0.001 to 0.074,
tango.sanguchito leader 7 0.000 to 0.075, and two more the in line point takes: ballroom.tango.side.step follower 1
0.012 to 0.061, follower 3 0.016 to 0.053 (both start 0.31 to 0.33 m straight ahead of the standing foot).
throughToday 97 to 93.

Tests (SolverBesideRouteTests): freeFootClearsTheToeBeforeComingIntoLine (basic8 leader 3's marks: gap 0.0739,
ankles 0.0801) and turnedInFootSquaresUpWhileCollected (sanguchito leader 7's marks: gap 0.0667, ankles 0.0773).
Falsified in the export: in line points off (`if false, knots.count > 1`) and squaring off (`parallel in [false]`):
in line FAILS gap 0.0010, turned in FAILS gap 0.0, and OwnFeetClearance fails on the unrecorded rows (sanguchito
leader 7 0.000). Restored: both pass. A first version of the in line fixture had the wrong foot free (his right on
its natural side) and passed with the change off; corrected to his left on his right side, as in the figure.

Gate, clean export of b2154da plus my three files: 275 tests, 0 failed, 0 skipped, 105 known issues (109 before;
4 rows). Pelvis rate unchanged: tango 0.2398, milonga 0.0376, vals 0.0120, ballroomTango 0.1177. FEET-COLLECT
measured 396, slow 0; FEET-PASS through 0; staccato max 0.510 (the allowed rock turn).
