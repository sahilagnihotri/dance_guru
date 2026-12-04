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
