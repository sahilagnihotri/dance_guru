# pose-detail (R2-3, DG-108 ranks 5 and 10)

## 2026-12-04 item a: heel and toe leads (rank 5)

New API in `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/PoseDetail.swift`. The solver, BodyPath and Step are untouched.

- `PoseDetail.at(sequence:atBeat:role:)` gives the pitch of each foot in degrees. Positive means toes up, negative means heel up.
- `PoseDetail.grounded(leader:_:legs:follower:_:legs:)` rolls each foot about its heel (toes up) or its ball (heel up), keeps the heel and ball out of the floor, and re-solves the knee in its old bend plane.
- When the moved legs would come closer than 0.06 m, both feet pitch less by one shared fraction, found by bisection.

Sources (quoted in the file header):
- Ballroom tango, from ballroomdancers.com (ATA overview):
  - forward walks land heel then flat
  - back walks land toe first and the heel lowers
  - the forward foot's toe releases as the body moves away
  - side steps are whole foot
- Argentine tango, from stevenjoannatango: the ball of the foot touches before the heel. Schools differ, so forward Argentine steps land flat here and only back steps lead with the toe.
- Unsourced:
  - the trailing heel release on a forward step
  - every angle: ballroom lead 15, back lead -15, heel release -25, toe release 15; Argentine back lead -15, heel release -20, toe release 10

Measured, before and after:
- Before: there was no foot pitch anywhere, so both feet were always flat (pitch 0).
- After, landing the first ballroom walk (beat 1.95): the leader's left foot is at +15 and his right at -24.8 (wanted -24.8), with 99.0% of the wanted pitch kept over every bundled step.
- Lowest heel or ball: 0.0 m.
- Ball slide on a standing released foot: under 1e-14 m.
- Worst leg clearance after grounding: 0.0600 m.

The first design changed course twice:
- Grounding each dancer alone brought the legs to 0.031 m (tango.cruzada beat 6.15) and to 0.048 m (tango.ochos.forward beat 3.8).
- A 3 cm knee-movement cap lifted clearance but kept only 51% of the pitch: the walk's heel release fell from -24.8 to -2.1. A straight back leg has to bend its knee to release the heel.
- The final design grounds the couple together, with the shared bisection and no knee cap.

App wiring:
- `CoupleScene.update` grounds both figures after refit and embrace (human figures use their rig's legs, mannequins use the solver's), then mirrors the detail with the pose: `mirroredAnatomically` for humans, `mirroredKeepingNames` for mannequins.
- `HumanFigure.apply(detail:)` turns each foot bone about its across axis.
- `Mannequin.apply(detail:)` raises the toe tip, or keeps it down at 0.01 m with the heel up.

Falsified (break, watch it fail, restore, watch it pass):
- `Footwork.of` returning zeros: the walks test failed with 18 issues ("leader left step at beat 0.0: forward step lands at pitch 0.0, wants a heel lead"), the Argentine walk test with 8 issues, and grounding with 2 issues ("too few released feet seen: 0").
- Dropping the along/across guard: `sideStepsLandFlat` failed with 59 issues ("tango.side .leader side step at 0.0 pitched -15.0").
- A stepped lead instead of smoothstep: `pitchNeverJumps` failed for all 4 styles (jumps of 25 to 40 degrees).
- No couple bisection: "grounded legs come within 0.0480 m at tango.ochos.forward beat 3.8".
- No floor clamp and a heel pivot: the lowest contact fell to -0.063 m and the ball slid 0.064 m.
- The 3 cm knee cap: "grounding keeps only 0.512 of the wanted pitch".
- App tests:
  - with `HumanFigure.pitched` as a no-op and the mannequin toe ignoring pitch, `footPitchFollowsTheDetail` (4 issues), `sceneLeadsWithTheHeel` (4) and `feetPitchOnALanding` (4) all failed
  - without the anatomical swap in the mirrored human path, `sceneLeadsWithTheHeel(mirrored: true)` failed ("lift > 10", "release < -10")

Suites:
- Kit: 222 passed, 0 failed, 0 skipped.
- App DanceGuruTests: 267 passed, 0 failed.
- Both ran with siblings' uncommitted edits in the tree (CouplePoseSolver.swift, FeetMotionTests, BallroomFigureTests and others).

Known limits:
- A released heel stays up through a pause gap before the next movement.
- The clearance bisection can change the shown pitch from frame to frame wherever it engages. It is not measured at the frame rate, only every 0.05 beat.
