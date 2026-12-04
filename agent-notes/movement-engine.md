# movement-engine notes

## 2026-12-04: via points (DG-96 engine part) and the DG-108 refinement audit

### Landed: via points and the collect flag

New optional fields on `Movement` (Step.swift). Both decode with `decodeIfPresent`, so every existing step JSON decodes unchanged.

```json
"via":     {"leader": [[0.10, 0.20], [0.15, 0.30]], "follower": [[...]]},
"collect": {"follower": false}
```

* `via`: per role, an ordered list of `[x, y]` floor points in metres in the couple frame, written before the step's rotation and turned with it like the marks. The moving foot of that role (the one without weight at the start of the movement) passes through each point in order on its way to its mark. Either role may be left out.
* `collect`: per role, a flag. Absent or true: the foot first draws in to the collect point beside the standing foot (0.08 m to the side), reaching it at 40 percent of the movement, then runs one centripetal Catmull Rom curve (alpha 0.5) through the via points to the mark, by arc length, eased with smoothstep over the remaining 60 percent. False: the foot skips the collect point and the one curve runs from where the foot starts, through the via points, to the mark over the whole movement.
* With no via points and collect absent, the path is bit for bit the old two straight strokes (test `footPathWithoutViaPointsIsTheTwoStrokes`, max difference under 1e-9 m over 200 random cases times 101 samples).
* A foot that ends where it began now follows its via points out and back (a rondo or a sweep). Previously a foot that did not travel never moved.
* Lift is unchanged: `footLift * sin(pi t)`.
* Code: `Motion/FootPath.swift` (new), `CouplePoseSolver.locate` now also returns the movement's via (rotated) and collect, and `solve` takes `via:` and `collect:`.

Measured: tango.basic8 movement 0 leader, with a via point 0.10 m off the straight line at two thirds, placed with offset (1, 2) and rotation 90. The ankle passes 0.0004 m from the point, against 0.1126 m without the via point.

Falsified, both rounds in a clean HEAD copy (817d7bb plus these files only):
* Solver ignores via and collect, FootPath ignores via, Movement does not decode the keys: `footPathPassesItsViaPointsInOrder` (5 issues), `solverFootFollowsAuthoredViaPoints` (bent 0.1126 not under 0.01), `solverFootSkipsTheCollectPointWhenToldTo` (19 issues), `movementDecodesViaPointsAndCollectPerRole` (2 issues) all failed.
* collectAt 0.45 and `via` decoded as required: `footPathWithoutViaPointsIsTheTwoStrokes` (19800 issues) and `movementWithoutViaOrCollectDecodesAsBefore` (keyNotFound 'via') failed.
* Restored: 200 tests, 0 failed, 0 skipped.

Suite runs:
* Clean HEAD copy plus my files: 200 passed, 0 failed, 0 skipped.
* Working tree: 202 tests, 1 failed (`cbmpStepsLandOnOrAcrossTheStandingFootsLine`, 16 issues), which is the ballroom-figures sibling's uncommitted DG-99 test against its uncommitted JSON. It does not touch the solver.

### Not landed: rank 1, collect stop (needs floor plan retuning)

Making the foot slow down at the collect point (brush through instead of the 0 speed stop at t 0.4) breaks leg clearance (0.060 m threshold) in figures that are tuned to the current timing. Every variant I tried left some figures red:

| Variant | Clearance failures |
|---|---|
| projection rule anchor | ORT 0.037, giro.right 0.045 and more |
| turn angle rule | ORT 0.004, back.corte 0.011 |
| polyline geometry, old timing changed only | 6 figures |
| best: draw in kept for non passing collects, linger slope 0.3, anchor range 0.2 to 0.75 | 3 figures: ORT 0.055, ballroom.tango.side.step 0.054, sanguchito 0.057 |

Speed metric (minimum foot speed in the t 0.3 to 0.5 window over mean speed): old path 440 of 440 movements under 0.25 (a true stop, worst 0.002 at tango.crosswalk m1 leader). Best variant 0 of 208 under 0.25, worst 0.269. With a linger slope of 0.3 the ratio is 0.326 to 0.347 for arc fraction 0.2 to 0.6 and 0.306 at 0.7.

Next step: whoever owns the figure JSON retunes ORT, ballroom.tango.side.step and sanguchito by about 0.006 m of leg room, or adds via points to those movements. Then the brush through timing can land.

### Ranks 2, 3 and 5 to 12

Not attempted in this pass. Rank 4 (via points) took the session. Rise and fall, knee flex, foot pitch and lift per style all change the leg chain and need the same clearance re check. Head and CBM lead are body only and are the cheapest next candidates.
