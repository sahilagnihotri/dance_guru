# fig worker notes

## 2026-12-02 fig: DG-42 partner knees touch in walking steps

Cause, measured with a joint dump at tango.walk beat 5.95: the standing pelvis was 0.92 m against a
0.88 m leg, so even a standing knee bent about 0.13 m forward. In a 0.35 m stride the back leg pulled
the whole pelvis down to about 0.89 m and both standing knees bent about 0.18 m forward. The leader's
right knee sat at (0.132, 0.505, -1.229) and the follower's left knee at (0.130, 0.502, -1.228): the
same point.

Fix:
- CouplePoseSolver: standing pelvis 0.95 m. Each hip is as tall as its own leg allows and the two
  stay within `hipDrop` (0.04 m) of each other, so the reaching leg drops its own hip (a pelvic list)
  instead of the whole body sinking onto a bent standing knee.
- Knees bend halfway between the foot's direction and the hips' facing, so a pivoting foot no longer
  swings its knee sideways (giro.left 0.029 to 0.034, vals.turn 0.027 to 0.030).
- HumanRetarget.refit scales each hip's height to the model's leg and keeps the tilt with the hip
  joints exactly the model's hip width apart. HumanRetarget.solve tilts the pelvis bone with the
  hip line. HumanFigure already places the pelvis at the midpoint of the hips, so no app change.

Threshold: 0.06 m bone to bone. Basis is anthropometry (adult knee about 0.09 to 0.10 m across), not
a measurement of the bundled meshes. The test comment says so.

Minimum leg clearance per step (closest leader leg bone to follower leg bone, after refit, every 0.05
beat), metres:

| step | before | after |
|---|---|---|
| milonga.lesson.walk | 0.002 | 0.072 |
| milonga.pause | 0.083 | 0.220 |
| milonga.side | 0.003 | 0.060 |
| milonga.traspie | 0.003 | 0.060 |
| milonga.traspie.side | 0.002 | 0.072 |
| milonga.walk | 0.002 | 0.072 |
| milonga.walk.syncopa | 0.002 | 0.072 |
| tango.basic8 | 0.000 | 0.005 (known issue) |
| tango.crosswalk | 0.001 | 0.005 (known issue) |
| tango.cruzada | 0.000 | 0.071 |
| tango.giro.left | 0.001 | 0.034 (known issue) |
| tango.lesson.embrace.close | 0.083 | 0.220 |
| tango.lesson.embrace.open | 0.153 | 0.290 |
| tango.lesson.embrace.v | 0.068 | 0.188 |
| tango.lesson.walk | 0.002 | 0.060 |
| tango.ocho.cortado | 0.001 | 0.061 |
| tango.ochos.back | 0.027 | 0.071 |
| tango.ochos.forward | 0.002 | 0.061 |
| tango.pause | 0.083 | 0.220 |
| tango.rebote | 0.000 | 0.001 (known issue) |
| tango.rock | 0.003 | 0.060 |
| tango.side | 0.003 | 0.060 |
| tango.walk | 0.001 | 0.072 |
| tango.walk.back | 0.000 | 0.072 |
| tango.walk.syncopa | 0.002 | 0.072 |
| tango.weightchange | 0.083 | 0.220 |
| vals.box | 0.002 | 0.072 |
| vals.lesson.walk | 0.003 | 0.060 |
| vals.pause | 0.083 | 0.220 |
| vals.side | 0.003 | 0.060 |
| vals.turn | 0.000 | 0.030 (known issue) |
| vals.walk | 0.001 | 0.072 |

Before: 25 of 32 under 0.06. After: 27 of 32 pass; side steps sit right on 0.060.

Five steps stay under the minimum because of their floor plans, which are step data in the LES
worker's folder. They are `withKnownIssue` in LegClearanceTests, which fails if any of them starts
passing so the list must shrink. DEFER: needs a TODO.md ID from the orchestrator (fig does not own
TODO.md).
- tango.crosswalk beat 10: the follower's left foot starts on (0.06, 1.40), the same mark as the
  leader's right foot. Data bug.
- tango.basic8 beat 11.95: follower's left foot at (-0.50, 0.62), 0.16 m from the leader's left at
  (-0.36, 0.70); both shins cross.
- tango.rebote beat 2.85: both partners rock in the x -0.06 track with both hips low (0.88, 0.86).
  A hip drop of 0.08 would clear it but tilts the pelvis about 24 degrees, which is too much.
- tango.giro.left beat 5.15, vals.turn beat 2.65: the follower walks round within a knee's width of
  the leader's pivot.
Parameter sweep (pelvis 0.94/0.95/0.955, hipDrop 0.03 to 0.08) showed none of these five reach 0.06
at a tilt under 0.06 m.

Falsification:
- Pelvis 0.92 and hipDrop 0 restored: partnersLegsNeverMeet failed for 20 steps (all walks, sides,
  ochos at 0.000 to 0.027). Restored: passes.
- Added tango.walk to the known issue list: failed with "Known issue was not recorded". Removed: passes.

Tests changed:
- HumanRigTests.refitUsesTheModelsBones: the pelvis now sits at the midpoint of the hips (was: at the
  left hip's height) and the tilt stays within hipDrop scaled to the model's leg.
- HumanRetargetTests.pelvisAndChestFaceTheRightWay: compares the pelvis's right axis with the true
  (tilted) hip line.

Runs: DanceGuruKit 131 tests in 14 suites passed, 5 known issues, 0 skipped. App HumanFigureTests and
FigureRenderTests: 9 tests passed before the new render test, then FigureRenderTests passed with the
new renderWalkStride (2 cases).

Render looked at: walk-stride-side.png and walk-stride-quarter.png (tango.walk beat 5.95). Both
figures stand taller; the leader's legs are in a clear stride with the back leg straight and the
front knee soft, the follower's legs sit between and to the side, knees no longer at one point.
From the side the thigh meshes still look close, which matches 0.072 m bone to bone. A thin blue
vertical line shows between the partners' legs in both views; its source is not investigated (likely a
floor marker, unverified).
