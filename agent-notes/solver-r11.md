# solver-r11: collect, pivot, then step out (DG-138), the five step's pivot conflict (DG-123)

## solver-r11 2026-12-05

All runs on a clean export of 20d0965 (DerivedData/solver-r11-export, `git archive HEAD`) plus my files, because
siblings had uncommitted App test edits in the shared tree. Probes (not committed) in the export's
`Tests/DanceGuruKitTests/Probe/ProbeR11Tests.swift`; outputs DerivedData/solver-r11-marks.txt (geometry of every
held row), solver-r11-own.txt (cleared, new failures, held), solver-r11-speed.txt (collect speed ratios).

### Item 1: what the 118 held rows are

Each held movement's marks read in the standing foot's own frame: the start mark in the frame where the standing
foot starts, the end mark in the frame where it ends (so a pivot is taken out). Classes:

| Class | Rows | What it means |
|---|---|---|
| marks | 19 | a mark itself overlaps the standing foot (centreline gap under 0.045 with both feet down) |
| one side, natural | 21 | both marks beside the standing foot on the free foot's own side; today's way crosses only because the collect point is computed in the unturned frame while the standing foot pivots |
| one side, far | 9 | both marks on the far side (the left foot to the right of the right foot, or the reverse): today's way crosses twice, because the collect point sits on the natural side |
| cross | 69 | the marks lie on opposite sides of the standing foot: the foot must get round its heel or its toe |

### Item 1: the change (CouplePoseSolver.BesideRoute)

Where today's way (FootPath through the collect point, round the ankle, moved aside) brings the free foot's
centreline under `footGap` of the standing foot's, and both marks lie on one side, the free foot's floor point is
taken in the standing foot's own moving frame (`standAt(u)`, the standing foot by the free foot's clock): a FootPath
from the start mark in to the collect point beside the standing ankle on that side and out to the end mark, its yaw
against the standing foot eased from the start mark's to the end mark's. So it comes in beside, turns with the
standing foot while it pivots, and steps out from beside it. Both ankles land exactly on their marks (the marks are
read in the frames the standing foot has at u 0 and u 1). Taken only when the route keeps `footGap` and `ankleGap`
at every one of 100 samples and its slowest speed over the middle 60 percent of the travel is at least
`besideRouteSlowest` (0.27) of its fastest; only with no via and the collect on; only for a standing foot that
does not slide. Kept per movement under the plan's key (`besideRoutes`).

Speed guard, measured: without it the route clears 27 rows but FeetMotionTests.freeFootPassesTheCollectPointAtSpeed
fails with 16 slow movements (worst media.luna leader 5 at 0.080). At 0.3 tango.ochos.forward follower 1 (0.279 on
the test's measure) is refused; 0.27 takes it. Unsourced tuning.

Cleared (11), gap before and after: milonga.baldosa leader 3 0.002 to 0.080, tango.baldosa leader 3 0.001 to 0.080,
tango.basic8 follower 5 0.000 to 0.075, tango.ocho.milonguero follower 3, 4, 5 0.001 to 0.080, tango.ochos.back
follower 0 0.000 to 0.080, tango.ochos.forward follower 1 0.009 to 0.068, tango.parada follower 1 0.000 to 0.061,
tango.salida.cruzada follower 6 0.001 to 0.070, vals.ochos.back follower 0 0.000 to 0.080. No movement outside the
table fell under 0.045.

Unchanged where it matters: pelvis rate (tango 0.2398, milonga 0.0376, vals 0.0120, ballroom 0.0970, the same with
the HEAD solver), leg clearance and ClearanceMarginTests pass, hands (HumanRigTests) pass, ballroom untouched (no
ballroom row is one sided), FeetMotionTests round the foot and at speed pass.

Test: SolverBesideRouteTests (through `solve`): freeFootCollectsOnTheSideItsMarksAreOn (far side marks, gap 0.080),
freeFootTurnsWithTheStandingFootAndStepsOut (45 degree pivot, ochos.back follower 0 geometry, gap 0.080). The own
feet table drops the 11 rows.

Falsified (export, HEAD solver, new tests and trimmed table): both new tests FAIL (0.0015 m, 0.000 m);
OwnFeetClearanceTests FAILS on exactly the 11 removed rows (0.000 to 0.009 m). Restored: pass.

Full kit suite on the export with the change: 272 tests, 0 failed, 0 skipped, 117 known issues (baseline 270, 128).

### Item 1: what is still held (107) and why

- Pivots where the free foot only turns with the standing foot (16): tango.giro.right leader 0 to 7 (speed ratio
  0.096), tango.media.luna leader 3 to 5 (0.080 to 0.084), tango.ochos.back follower 1 and 2 and vals.ochos.back
  follower 1 and 2 (0.225, 0.214), tango.ochos.forward follower 2 (0.226). The route clears all of them (gaps 0.061
  to 0.080) but breaks freeFootPassesTheCollectPointAtSpeed. Three rules meet here: the Argentine pivot is done
  before the weight leaves (pivotsWhileTheFootCarriesTheWeight, by t 0.3), the feet stay together while pivoting
  (own feet, "Followers should keep their feet and legs together as they pivot", fredosaurus front ocho), and the
  free foot keeps at least a quarter of its peak speed through the middle (the audit's 0.25). A foot collected
  through an early pivot sweeps fast and then barely moves. Needs a ruling: for example exempt from the speed rule a
  movement whose free foot stays collected through the pivot. Needs new ID or DG-138. With that ruling these 16
  clear by setting `besideRouteSlowest` to 0 and taking them out of the table.
- Marks (19): the mark itself overlaps the standing foot, so no timing can help: ORT leader 0 lands its heel 0.16 m
  ahead of the standing ankle on its line, under the standing toe at 0.20 (gap 0.000 with both feet down); the test
  measures while the sole is over 2 mm up, which in ballroom is up to footT 0.91, when the foot is within about a
  centimetre of its mark. Only moving the mark (content) or sliding the foot onto it on the floor would pass, and
  the second only games the test. Rows: back.corte leader 1, 2; ORT leader 0, 1; promenade leader 0, 1, follower 0,
  1; walks leader 2, 3, follower 2, 3; parada follower 4, 5; sanguchito (5, left as ruled). DEFER(DG-138): needs
  content (content-r10 tried longer and across CBMP steps: legs 0.062 to 0.069 m against 0.072) or a ruling.
- One side but refused for other reasons: tango.sanguchito leader 2 (authored via, left alone by design),
  tango.sanguchito leader 7 and tango.basic8 leader 3 (refused by one of `besideRoute`'s checks, which one not
  traced; basic8 leader 3 ends only 0.02 m beside the standing foot's line, 0.35 m ahead).
- Crosses (69): the marks lie on opposite sides. With the feet parallel the free ankle has to be 0.295 m behind or
  ahead of the standing ankle while it crosses the line (toe past heel, or heel past toe, plus 0.045); turned square
  to it, 0.095 m behind the heel, then turned back, which means toeing in or a 270 degree swivel. Neither reads as
  the charted step. These are the giros, media luna, vals.turn, basic8 and cruzada crosses, back corte, ORT, side step
  and walks crosses. DEFER(DG-138).
