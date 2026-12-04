# movement-audit

## 2026-12-04 movement-audit: DG-108 step 1, the motion measured against teaching sources

Read and measure only. No engine code changed.

### How it was measured

A temporary Swift Testing file (`Tests/DanceGuruKitTests/Motion/MovementAuditScratchTests.swift`) sampled
`CouplePoseSolver.pose` every 0.01 beat over every bundled step on its own (49 steps, 544 movement and role
pairs, 440 of them with a travelling foot), plus 6 generated intermediate sequences per style for the
step boundaries. Knees, pelvis height and hand reach were taken after `HumanRetarget.refit` to the bundled
rigs. It ran only when a trigger file `DerivedData/movement-audit/RUN` existed, so a sibling's suite would
skip it, and both were deleted after the run (a copy is kept uncommitted at
`DerivedData/movement-audit/MovementAuditScratchTests.swift.txt`, the raw output at
`DerivedData/movement-audit/out.txt`, 811 lines).

Run: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-movement-audit --filter MovementAudit`,
three runs, each 1 test passed, 0 failed, 0 skipped (a measurement, it asserts nothing).

A standalone scratch SwiftPM package could not be used: its manifest compile hits
`sandbox-exec: sandbox_apply: Operation not permitted`, and with `--disable-sandbox` the build cannot write
its `.xcbuilddata/manifest.json`. Only the bare `swift test --package-path` form runs here.

Metrics: moving foot path versus the straight chord (max deviation), the turn at the collect point (angle
between the path just before and after t 0.4), foot speed (minimum in the middle 60 percent over the peak,
and the fraction of the movement the foot moves faster than 20 percent of its peak), lift, closest moving
ankle to standing ankle, standing foot yaw change and position drift and the window in which it turns,
standing knee flex, pelvis height range, torso yaw minus hip line yaw, how much of a torso turn is done at
t 0.25 and 0.5, body speed at figure boundaries, and the hand reach miss from the package's shoulder estimate.

### Measured (all numbers from out.txt)

| Quantity | Tango | Milonga | Vals | Ballroom tango |
|---|---|---|---|---|
| Foot speed at its slowest mid step / peak (mean, max) | 0.010, 0.044 | 0.017, 0.048 | 0.010, 0.033 | 0.015, 0.033 |
| Turn in the foot path at the collect point, degrees (mean, max) | 82, 180 | 95, 180 | 87, 180 | 91, 179 |
| Fraction of the movement the foot is moving (mean) | 0.68 | 0.62 | 0.68 | 0.77 |
| Peak lift, m (every travelling movement) | 0.040 | 0.040 | 0.040 | 0.040 |
| Pelvis height range over a figure, m (mean, max) | 0.035, 0.163 | 0.019, 0.035 | 0.024, 0.045 | 0.053, 0.089 |
| Standing knee flex, degrees (lowest in any figure) | 7.0 | 7.2 | 7.2 | 7.2 |
| Body speed under 0.02 m per beat at a figure boundary | 19 of 19 | 29 of 48 | 28 of 28 | 26 of 26 |
| Standing foot pivots: drift of the pivoting foot, m | 0.000 (61) | none | 0.000 (16) | 0.000 (30) |
| Pivot window as a fraction of the movement | 0.385 to 0.82 | | 0.385 to 0.82 | 0.385 to 0.82 |
| Torso turn done at t 0.25 / 0.5 (mean) | 0.21 / 0.50 | | 0.25 / 0.51 | 0.20 / 0.49 |

Other measurements:
- Moving ankle within 0.07 m of the standing ankle (centre to centre) in 78 of 544 movements; worst
  tango.parada m0 0.004 m, tango.giro.left and .right, vals.turn 0.006 m, tango.salida.cruzada 0.009 m,
  tango.basic8 m4 and m5 (the cross) 0.012 m, ballroom 0.018 m (open reverse turn leader m2). The 0.07 m
  foot width is my estimate, not measured on the meshes; `collectGap` itself is 0.08 m.
- Ballroom tango pelvis range per figure: walks 0.078 (leader) 0.077 (follower), side step follower 0.08,
  rock turn follower 0.08, promenade 0.078, back corte 0.018 and 0.040, open reverse turn 0.017 and 0.064.
  tango.walk 0.045 both roles.
- `BodyPose` has no foot pitch and no head: feet are always flat (`HumanRetarget.solve` aims every foot
  level along its yaw), the head follows the chest in both the mannequin and the rigged figure.
- Ochos: follower torso held at 180 while the feet pivot plus or minus 90; dissociation (torso minus hip
  line) reaches 45 degrees. Pivoting foot drift 0.000 m in every pivot: the standing foot does turn in place.
- Weight shift runs `smoothstep((t - 0.3) / 0.6)`, so the pivot window 0.385 to 0.82 is from 5 to 89
  percent of the weight having left the pivoting foot, while the free foot is already travelling.
- Hand reach from the package's shoulder estimate: worst 0.016 m (tango.ochos.back leader right), every
  other figure 0.000. DG-28 (up to 5.1 cm) is a gap between this estimate and the loaded skeleton's real
  shoulders, which the package cannot see; it was not reproducible here.
- Knee flex at a constant pelvis height with the solver's legs (thigh 0.45, shin 0.43, ankle 0.08),
  calculated: 0.95 m gives 17 degrees, 0.93 m 30 degrees, 0.885 m (the lowest ballroom walk frame) 48
  degrees. A heel release of 25 degrees with 0.14 m ankle to ball raises the back ankle 0.059 m (geometry,
  the 25 degrees and 0.14 m are assumptions, unsourced).

### Sources

- Ballroom tango, no rise and fall, level constant: "There is no rise & fall action in Tango. The body level
  should remain constant throughout." Feet: "In Tango the feet pick up and place onto the floor, rather than
  gliding along in constant contact with the floor." Walks: "Forward walks normally curve gradually to the
  left", left foot walk with CBM, "Forward walks are placed with the heel first, then flat", a "sharp head
  snap to promenade position". https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA
- "Tango has no rise and fall", "hips forward and knees flexed", "The feet are picked up and placed, not
  glided", "Forward steps require heel leads".
  https://rounddancing.net/dance/articles/guest/finch/tangointro.html
- Staccato: "a staccato emphasis on each beat and alternating rests and actions", "step, delay the movement
  of the non-supporting foot, and then quickly take that second step", "Take the step sharply and hold it",
  head flicks caused by the man's hip rotation. https://www.rounddancing.net/dance/articles/tangogostop.html
- CBM: "The body and the leg must move at the same time, and not one after the other."
  https://en.wikipedia.org/wiki/Contra_body_movement
- Lady's head in semi closed: mostly from the spine's rotation, at most an eighth of a turn more of the head
  (search summary of https://home.csulb.edu/~kwest/wido/articles/harmony-semi.pdf, not read directly: the
  PDF did not extract).
- Argentine tango walk: "you want to minimize any up and down movement", "Brush through on every step; your
  ankles and knees brush as on leg passes the other", "The non-supporting foot can skim the floor", "Knees
  are slightly flexed", in ochos "momentarily hold your foot" against the other ankle while pivoting, weight
  kept on the pivoting foot. https://web.mit.edu/al24406/www/dance/7june.html
- Argentine tango: walk "with the ball of the foot touching the floor before the heel", each step should
  "begin and end with ankles and knees close", "Flexing the knee of the standing foot", pivots on the ball
  of the standing foot, "Dissociation of torsional movement between torso and hip is required".
  https://sites.google.com/site/stevenjoannatango/home/argentine-tango-dance-body-mechanic
- Ochos: "Step Forward with the first foot", "Pivot Forward on the first foot", "Step Forward with the 2nd
  foot". https://sites.google.com/a/malevos-tango.com/home/tangobasics/lesson-3-pivot-ocho ; and "pivot,
  then step" (search summary of tanguito.co.uk class notes, not read directly).
- Not found: a source for the back foot releasing its heel in the walk, and for exact lift heights. These
  are marked unsourced in the list.

### Ranked refinements (most visible to a dancer first)

1. Foot stops dead at the collect point. Every travelling step is two strokes with a full stop at t 0.4:
   mid step speed 1 to 2 percent of peak, the path turning 82 to 95 degrees there on average. Sources: the
   feet brush through, ankles close at the start and end of the step, a passing moment. Change: one curve
   per moving foot (centripetal Catmull Rom or a quadratic Bezier through the collect point), timed by arc
   length with one ease over the whole movement, so the foot passes the collect point at speed. Test: every
   travelling movement's slowest speed in the middle 60 percent is at least 0.25 of its peak (today max
   0.048). Files CouplePoseSolver.swift, CouplePoseSolverTests.swift. Medium. Floor plans unchanged, paths
   between marks change, so LegClearanceTests must be rerun.
2. Rise and fall where there should be none. Ballroom tango pelvis moves 0.053 m on average and 0.089 m at
   worst per figure (walks 0.078), and the standing knee straightens to 7 degrees; the Argentine walk bobs
   0.045 m. Sources: tango body level constant, knees flexed; Argentine walk minimises up and down, knees
   soft. Change: a style posture in BodyDimensions (base pelvis height or a minimum knee flex per style),
   and a level mode for ballroom tango: the pelvis height through a figure is the lowest height its widest
   stance needs, held, instead of following each frame's reach. Combine with item 5's heel release so the
   held height stays near 0.93 m (30 degrees knee) instead of 0.885 m (48 degrees, crouched). Test: ballroom
   tango pelvis range per figure at most 0.01 m and standing knee flex at least 15 degrees in every frame
   (today 0.089 m and 7.2); Argentine tango walk range at most 0.02 m (today 0.045). Files
   CouplePoseSolver.swift, HumanRig.swift (refit keeps the scale), tests. Medium. Floor plans unchanged;
   bent knees go forward, so leg clearance must be rerun and may fail in close embrace.
3. The free foot passes through the standing foot. 78 of 544 movements bring the ankles within 0.07 m,
   worst 0.004 m (parada), 0.006 m (giros, vals turn). Sources: ankles brush, they do not overlap. Change: in
   the path of item 1, keep the curve outside a 0.07 m circle round the standing ankle on the moving foot's
   own side (push the control point out), except in a declared cross. Test: closest moving ankle to standing
   ankle at least 0.06 m in every movement that is not a cross (today 0.004). Files CouplePoseSolver.swift,
   tests. Small once item 1 lands. Floor plans unchanged.
4. DG-96 via points. Lady outside in the open reverse turn needs her RF to travel round his LF; with
   straight or collect only paths it meets his foot (0.000 to 0.028 m, TODO DG-96). Design: an optional
   `via: [[x, y]]` per role on Movement (JSON `via`, couple frame, rotated with the step like the marks, at
   most 2 points), emitted by scripts/content/author_steps_ballroom.py. The solver threads the moving foot's
   curve from item 1 through start, collect (unless the movement sets `collect: false`), the via points and
   the mark, timed by arc length. StepValidator checks each via point is within leg reach of the body path
   at that time and outside the standing foot circle of item 3. Test: an ORT lady outside fixture whose step
   5 has a via point keeps leg clearance at least 0.06 m (fails today, the via is ignored); and a unit test
   that the foot passes within 1 cm of each via point. Files Step.swift, CouplePoseSolver.swift,
   StepValidator.swift, author_steps_ballroom.py, LegClearanceTests. Medium for the engine, plus content.
   Changes floor plans: yes for the ORT lady outside content (ort-outside row), no for existing figures.
5. No heel or toe lead, no heel release: feet are always flat (no pitch in BodyPose). Sources: ballroom
   tango forward walks heel first then flat; Argentine walk ball of the foot first in one school (schools
   differ). Change: add `leftFootPitch` and `rightFootPitch` to BodyPose; the arriving foot lands toe up
   (ballroom about 15 degrees, unsourced value) flattening as weight arrives; the back foot releases its heel
   as the body passes ahead of it, which also raises its ankle about 0.06 m and lets the pelvis stay level
   (item 2). Retarget the foot bone with the pitch. Test: ballroom forward steps show pitch above 10 degrees
   at contact and 0 at full weight (today 0 always). Files CouplePoseSolver.swift, HumanRetarget.swift,
   app FigureGeometry/Mannequin (existing files). Large. Floor plans unchanged.
6. Body stops at every figure boundary: speed under 0.02 m per beat at 19 of 19 tango, 28 of 28 vals, 26 of
   26 ballroom boundaries; chained walks halt between figures. Source: tango alternates rests and actions,
   but a walk into a walk does not stop. Change: build the body keys across the whole PracticeSequence
   (each step's keys placed by its offset and rotation) so the monotone tangent at a boundary is shared
   unless the figure ends in a pause or reverses. Test: in generated sequences, at a boundary where the
   last movement and the next first movement travel the same way, body speed at least half the mean of the
   neighbouring movements (today about 0). Files CouplePoseSolver.bodyPath, tests. Medium. Floor plans
   unchanged.
7. Lift is 0.04 m everywhere. Sources: Argentine non supporting foot skims the floor; ballroom tango feet
   are picked up and placed. Change: lift per style (Argentine about 0.01 m, ballroom tango about 0.025 m;
   values unsourced, to tune on renders). Test: peak lift of Argentine travelling movements at most 0.015 m
   (today 0.040). Files CouplePoseSolver.swift (BodyDimensions). Small. Floor plans unchanged; lower feet
   can bring shins closer, rerun leg clearance.
8. Pivots happen while the weight leaves the pivoting foot. The standing foot turns between 0.385 and 0.82
   of the movement, 5 to 89 percent unweighted, with the free foot already travelling. Sources: ochos pivot,
   then step; weight stays on the pivoting foot; the free foot held at the ankle while pivoting. Change: turn
   the standing foot (and hips) in t 0 to 0.35 while the free foot is collected and weight is fully on it,
   then step. Test: in every movement with a standing pivot over 30 degrees, at least 90 percent of the
   pivot is done before the weight shift passes 10 percent (today 5 percent of the pivot at that point).
   Files CouplePoseSolver.solve, tests. Small. Floor plans unchanged; hips turn earlier, rerun clearance.
9. Ballroom tango has no staccato. The foot moves for 77 percent of each movement on average. Sources:
   step sharply and hold; delay the free foot, then move it quickly. Change: a per style timing curve for
   the moving foot (ballroom tango: hold until about t 0.35, travel by t 0.75, hold); the body keys stay.
   Test: ballroom tango moving fraction at most 0.5 on every travelling movement (today mean 0.77, max
   0.90). Files CouplePoseSolver.swift, tests. Small after item 1. Floor plans unchanged.
10. No head. The head follows the chest; no promenade head snap. Sources: a sharp head snap to promenade;
    the lady's head turns mostly with her spine, at most an eighth more. Change: a `headYaw` on BodyPose
    from the figure (promenade movements turn the leader's head to his left and the lady's to her right,
    authored per movement), driven onto the neck and head bones. Test: in ballroom.tango.promenade the
    leader's head yaw minus torso yaw reaches at least 30 degrees in PP (today 0, no field). Files Step.swift,
    CouplePoseSolver.swift, HumanRetarget.swift, author script, app figure files. Medium. Floor plans
    unchanged. The exact head directions need a syllabus check before authoring.
11. CBM timing. The torso turn is 20 percent done at t 0.25 and 49 percent at 0.5 in ballroom, so it trails
    a little. Source: body and leg move at the same time. Change: a torso ease that leads the Hermite on
    turning steps. Test: on ballroom movements with a torso turn over 20 degrees, at least 35 percent done at
    t 0.25 (today 20). Files CouplePoseSolver.bodyPath. Small. Floor plans unchanged. Least visible.
12. DG-28 hand reach. Package estimate misses by at most 0.016 m; the 5 cm is between the estimate and the
    loaded skeleton's shoulders, so the fix stays as DG-28 says (feed the real shoulders in the app). Not an
    engine refinement.
