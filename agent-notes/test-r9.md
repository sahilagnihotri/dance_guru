# test-r9: DG-155 kept move aside plan test (commit f04bd26)

Added four pairs to `keptMoveAsidePlanBelongsToItsOwnMovement`: start step length (moveFrom.y), end step
length (moveTo.y), standing foot's start place across (standFrom.x alone) and along (standFrom.y alone).

Falsified on an export of HEAD with the new test copied in, one blank of the key at a time, each run
`swift test --disable-sandbox` bare with `--filter CouplePoseSolverTests` (21 tests ran each time):
- drop moveFrom.pos.y from the key: the test FAILS ("start step length", 0.0108 m off, both orders)
- drop moveTo.pos.y: FAILS ("end step length", 0.0108 m off)
- drop standFrom.pos.x: FAILS ("standing foot's start place across", 0.00011 m and 0.0108 m off)
- drop standFrom.pos.y: FAILS ("standing foot's start place along", 0.0059 m off)
- drop sideWay (`if usesSide { }`): still PASSES. See below.
- unmutated HEAD with the new test: passes (21 tests in the suite).

Each new pair also asserts `fresh != freshFirst`, and that held on the unmutated run.

Full kit, clean `git archive` of f04bd26, `--xunit-output`: 246 tests, 0 failures, 0 errors, 0 skipped
(xunit-swift-testing.xml); the new test is in the report.

## sideWay: no input found that distinguishes it (open, needs a TODO ID from the lead)

I could not make a test that fails when sideWay is left out of the key. Tried: a per moment check (plan kept
from another moment versus every moment solved alone) on a movement whose marks run through the standing
foot's ankle with the standing foot turning through 90 degrees (so the way round flips); grids over mark x
0 to 0.01, standing turn 20 to 180 and back, free foot turn; then 1500 random movements (mark x within 1.2 cm,
step lengths 12 to 35 cm, random turns, standing foot drifting up to 3 cm). With sideWay blanked, the move
aside differed from the alone solve by under 1e-9 m in all 1500, and the aside was 0 in every grid case.
When the foot goes round the ankle (`usesSide`), it rides the ankleGap ring, and `besidePlan` then either
needs more than besideMost or would bring the ankles under ankleGap, so it returns `.none`. So sideWay in
the key looks redundant for today's constants, not provably so. I left out the per moment check because I
never saw it fail.
