# Body worker notes

## 2026-12-04: DG-108 rank 6, the body carries through a figure boundary

What changed (K/Motion/BodyPath.swift):
- `bodyPath` still curves each figure in its own frame, so a lone figure moves exactly as before.
- At a boundary the body now carries on when both figures travel the same way: the last chord of
  one and the first chord of the next are each over 1 mm and their cosine is over 0.5 (`carries`).
  Both figures then use one shared tangent (`boundaryTangent`): the monotone tangent of the two
  chords, taken in the first figure's frame, scaled down so it also stays inside the Fritsch and
  Carlson bound of the next figure's first chord. Otherwise the tangent stays zero and the body
  settles, as before.

Measured (new suite "Body path across figure boundaries", T/Motion/BodyPathBoundaryTests.swift):
- Walk into walk carry ratio (speed at the boundary over the mean speed either side), synthetic
  walk chain, 6 boundaries: before 0.00425 at every boundary, after worst 0.946. The same chain
  placed with a 20 degree turn: worst 0.946, best 0.973.
- Velocity seam across a carried boundary: before 0.174 m per beat, after under 0.05.
- Generated sequences (every style, two levels, seeds 0 to 7): 0 boundaries qualify as walk into
  walk. Every bundled figure ends in a close (lateral chord 0.12 or 0.136 m, cosine with the next
  first chord at most 0.13) or a hold, so the shipped motion is unchanged: max floor and torso
  difference against the old algorithm 0.0 for tango, milonga, vals and ballroom tango.
- An earlier attempt (curve built on the sequence floor frame) moved ballroom by up to 0.037 m at
  rock.turn and was dropped for this one, which changes nothing a lone figure does.

Falsified (clean copy DerivedData/body-clean, live tree does not build because of a sibling's
uncommitted CouplePoseSolverTests change):
- Dropped the start side tangent: carry test failed ("speed 0.004251149204380326 of the mean" at all
  6 boundaries), continuity failed ("lurches at beat 4.0", 0.1745 m per beat).
- Forced carry everywhere with no clamp: overshoot test failed ("ballroom.tango.rock.turn .leader
  overshoots at beat 14.1018", and open.reverse.turn).
- Removed the `carries` gate and used a plain mean slope: settle test failed with 60 issues
  ("tango.weightchange > tango.pause leader at beat 14.0 does not settle", 0.030 m per beat).
- Restored: all 5 pass.

Whole kit suite (clean copy at HEAD dd8f155 plus my files): 213 tests, 0 failures, 0 skipped.

Known: a sub millimetre position seam (about 0.45 mm) at some ballroom boundaries predates this
work; the overshoot test samples inside each movement so it does not count it.

## 2026-12-04: DG-108 rank 11, CBM torso lead: not changed, the target conflicts with its source

Source read directly (https://en.wikipedia.org/wiki/Contra_body_movement): "The body and the leg must
move at the same time, and not one after the other." "The left leg moves forward as the right side of
the body moves forward." The page does not say the body turn leads the leg or starts before it; its
foxtrot example has the body "begin rotation" during the step.

Measured at HEAD d36f0e9 (single figure sequences, every movement whose torso turns over 20 degrees,
fraction of the movement's turn, moving ankle travel and body floor travel done at t 0.25 / 0.5):

| Style | n | torso | moving foot | body floor |
|---|---|---|---|---|
| Ballroom tango | 39 | 0.18 / 0.47 (worst 0.09 at 0.25) | 0.03 / 0.39 | 0.19 / 0.50 |
| Tango | 61 | 0.22 / 0.50 | 0.19 / 0.33 | 0.12 / 0.28 |
| Vals | 16 | 0.25 / 0.51 | 0.21 / 0.36 | 0.11 / 0.25 |

The audit's target (at least 0.35 of the turn at t 0.25) was set before rank 9 (dd8f155) made the
ballroom foot wait for the first fifth of each movement. Now the ballroom torso is already ahead of the
leg at t 0.25 (0.18 against 0.03) and level with the body. Raising it to 0.35 would turn the body well
before the leg moves, which is the "one after the other" the source rules out. So no ease was added.
What the source does support is a torso that runs on the moving leg's clock in ballroom (wait the first
fifth, turn while the foot travels), which would move the 0.25 number down, not up. That is a decision
for the owner of the movement plan, not this worker. The foot column is a rough measure (ankle travel
along its chord, pivots and back steps read odd values), good enough for the 0.03 against 0.18 gap.
