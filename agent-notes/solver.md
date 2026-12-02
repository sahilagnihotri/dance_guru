
## 2026-12-02 DG-32 smoother body motion (worker solver)

Commit 4d7fd2f. Pelvis floor position and torso yaw now follow one cubic Hermite curve per placed
step, keyed at the step start and at every movement end over the weighted foot (plus a key at the
start of a movement that follows a pause). Tangents are monotone (Fritsch and Carlson) per axis: zero
at the step's ends and where the figure reverses on that axis, so the body never overshoots the foot
it steps onto. Feet, lift, collect timing and standing foot pivot are unchanged. `solve` keeps a
`body: nil` fallback (per movement smoothstep) for the neutral pose.

Measured over all 22 bundled steps, both roles (probe, 1 ms finite differences):
- Walking boundaries (two weight changes in a row over 10 cm, heading within 60 degrees): before 39
  of 39 stalled (speed 0 at the boundary); after 0 of 39 stalled, speed at boundary 0.61 of the mean
  walking speed at worst, 0.93 median.
- Max floor velocity jump across any sample: before 0.018 m/beat, after 0.0066 m/beat.
- Max torso turn rate jump: after 0.29 deg/beat.
- Min pelvis height: 0.828 m before and after (no extra dip).
- Standing foot slide: 1e-16 m before and after.
- Pelvis height (derived from leg reach via min()) still has small rate kinks: 0.22 before, 0.27
  m/beat after. Not addressed; height is not on the curve.

Tests added in CouplePoseSolverTests: bodyKeepsTravellingThroughAWalk, bodyVelocityIsContinuous,
bodyNeverOvershootsTheWeightedFoot, standingFootDoesNotSlide. Full package: 109 passed, 0 failed,
0 skipped. No existing test encoded the stop and start; none changed.

Falsification:
- HEAD solver swapped back in: bodyKeepsTravellingThroughAWalk FAILS (39 issues); the other three
  pass, because the old smoothstep was already C1, never overshot and kept the foot planted.
- M1, linear between keys: bodyVelocityIsContinuous FAILS (floor jumps up to 1.1 m/beat, torso 30
  deg/beat).
- M2, tangents times 4: bodyNeverOvershootsTheWeightedFoot FAILS.
- M3, standing foot nudged 1 cm mid movement: standingFootDoesNotSlide FAILS.
- Restored: all pass.
