
---------------------------------------------------------------- 2026-12-04 collect-r3: DG-118, the foot brushes through the collect point

Change: FootPath is one centripetal Catmull Rom curve through start, collect point (unless collect is false),
via points and mark, with one smoothstep by arc length over the foot's own window. The draw in stroke,
FootPath.collectAt and StyleAction.footCollects are gone. The ballroom staccato clock is kept (footStarts
0.2, footArrives 0.75, lift 0.025), and motion-r3's pinned pelvis ranges all still hold.

Measured on the kit (temporary diagnostic test, deleted), HEAD 44ba003 solver against the curve:
- freeFootPassesTheCollectPointAtSpeed: 440 measured, slow 437 before (worst tango.parada m1 follower 0.000)
  and 0 after (lowest ratio 0.281 against the 0.25 bound).
- Worst leg clearance per step, before and after: tango.ocho.cortado 0.0608 and 0.0608, ballroom rock turn
  0.0650 and 0.0650, tango.baldosa and basic8 0.0669 and 0.0658, salida cruzada 0.0706 and 0.0706,
  ballroom side step 0.0929 and 0.0721, ochos.forward 0.0759 and 0.0753, sanguchito 0.0732 and 0.0761,
  ORT 0.0957 and 0.0790.
- ClearanceMarginTests (0.072): ORT 0.0790, side step 0.0721 (the thinnest pass, 0.0001 m above the
  margin, beat 11.55 leader left thigh to follower right thigh), sanguchito 0.0761, ochos.forward 0.0753.
- Pelvis ranges unchanged within 0.0003 m (side step leader 0.0618 to 0.0621, back corte follower 0.0594 to
  0.0595), all under the pinned values plus 3 mm.
- PoseDetail grounding after: lowest clearance 0.0600 at tango.baldosa beat 6.15, margin over its promise
  1.3e-7.

Tests:
- freeFootPassesTheCollectPointAtSpeed no longer under withKnownIssue. Falsified: on the HEAD solver it
  fails with 437 slow; with the curve it passes.
- footPathWithoutViaPointsIsTheTwoStrokes replaced by footPathBrushesThroughTheCollectPoint (ends on start
  and mark, passes within 2 mm of the collect point at no less than a twentieth of the mean speed).
  Falsified: 182 failures on the HEAD FootPath, passes with the curve.
- collectsAtFortyPercent replaced by freeFootComesInBesideTheStandingFoot (closest approach under 0.15 m
  over the movement). Passes on both solvers, so it was falsified by passing collect nil in the solver:
  48 failures; restored, passes.
- footPathPassesItsViaPointsInOrder checks the collect point by nearest approach instead of position(0.4).

Full kit suite with the curve: 234 passed, 0 failed, 0 skipped, 10 known issues (all ballroom level,
DG-117). Run on the shared tree; the only other dirty files are in DanceGuruAudio, outside the kit.

Risk: the side step margin is 0.0721 against 0.072. Any later change that costs it 0.2 mm fails
ClearanceMarginTests; more room there belongs to author_steps_ballroom.py.
