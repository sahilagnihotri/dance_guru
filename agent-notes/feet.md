# Feet (DG-108, row R2-1)

## 2026-12-04 a) rank 9: ballroom tango staccato

Measure: FeetMotionTests.ballroomTangoFootMovesSharplyThenHolds. For every travelling movement of every
bundled step, the fraction of the movement in which the moving ankle goes faster than a fifth of its own
peak floor speed (101 samples).

Sources: "Take the step sharply and hold it", "step, delay the movement of the non-supporting foot, and
then quickly take that second step", "alternating rests and actions"
(https://www.rounddancing.net/dance/articles/tangogostop.html); feet "pick up and place onto the floor"
(https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA). The threshold of half the movement
and the window below are NOT from a source: they are the audit proposal plus what the continuity and leg
clearance tests allow.

Before: ballroom n 82, mean 0.743, max 0.900 (71 movements over 0.5). Argentine n 358, mean 0.671.
After: ballroom mean 0.421, max 0.500. Argentine unchanged at 0.671 (StyleAction.neutral).

Change: StyleAction.of(.ballroomTango) = footStarts 0.2, footArrives 0.75, footCollects 0.5. The moving
foot (position, lift, yaw) runs on its own clock inside that window; the body and weight keep the
movement clock.

Windows tried (clean export of HEAD plus my files):
- 0.35 to 0.75, collect 0.4: continuity fails 79 times (knee jumps up to 0.058 m per 0.01 beat in one
  beat quicks), ORT clearance 0.058.
- 0.2 to 0.7, collect 0.4: 48 continuity failures.
- 0.2 to 0.7, collect 0.5: 6 continuity failures (rock turn follower knee 0.0526).
- 0.15 to 0.7, collect 0.5: continuity passes, promenade clearance 0.054 (fails).
- 0.2 to 0.75, collect 0.5: everything passes. Promenade 0.062, ORT 0.072, side step 0.062.
The knee moves about 2.4 times faster than the ankle while the foot passes under the hip, so the draw in
gets half of the window.

Falsified: with ballroom set back to .neutral the test fails with 71 issues (mean 0.743, e.g. back.corte
m0 leader 0.840). Restored, it passes.

Whole kit suite on a clean export of HEAD plus these files: 204 passed, 0 failed, 0 skipped. The shared
tree carries siblings' uncommitted work, so I validate in the clean export.

## 2026-12-04 b) rank 7: lift per style

Measure: FeetMotionTests.feetLiftPerStyle, the peak height of the moving ankle above its resting height
per travelling movement.

Sources: Argentine "Brush through on every step" (https://web.mit.edu/al24406/www/dance/7june.html);
ballroom tango feet "pick up and place onto the floor"
(https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA). The heights themselves (1 cm and
2.5 cm) and the test bounds (Argentine at most 1.5 cm, ballroom above Argentine plus 0.5 cm and at most
3 cm) are NOT from a source.

Before: every style 0.040 m (Argentine n 358 max 0.040, ballroom n 82 min 0.040 max 0.040).
After: Argentine max 0.010, ballroom 0.025.

Side effect, measured: leg clearance rises a lot because the lifted feet were what came closest, e.g.
tango.side 0.060 to 0.167, tango.rock 0.060 to 0.157, ballroom promenade 0.062 to 0.110, ORT 0.072 to
0.086. Unchanged floors: rock.turn 0.063, side.step 0.062, ocho.cortado 0.061, ochos.forward 0.061,
sanguchito 0.063.

Falsified: with the lift back to BodyDimensions.footLift for every style the test fails with 3 issues
(Argentine 0.040, ballroom 0.040). Restored, it passes.

Whole kit suite (clean export of HEAD plus these files): 205 passed, 0 failed, 0 skipped.
