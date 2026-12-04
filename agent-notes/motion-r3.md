# motion-r3: DG-117 ballroom pelvis bob, DG-122 citations

---- 2026-12-04 ----

## DG-117: why the ballroom tango bob grew

Cause, measured with a temporary diagnostic test (deleted): the staccato clock for ballroom tango
(`StyleAction` footStarts 0.2, footArrives 0.75) holds the trailing foot back while the body path keeps
travelling. The back leg stretches to 0.472 m flat, so the solver's `tallest(hip, ankle)` drops the pelvis to
0.842 m, against 0.872 m on the neutral clock. The bob is reach, not knee flex.

Pelvis range per figure and role (metres), from `ballroomTangoHoldsItsLevel`:

| figure, role | staccato (HEAD) | timing 0.1/0.6 (tried, not kept) | footStarts 0.3 (falsify run) |
|---|---|---|---|
| promenade leader | 0.108 | 0.092 | 0.126 |
| walks leader | 0.108 | 0.092 | 0.126 |
| side.step follower | 0.098 | 0.098 | 0.098 |
| rock.turn follower | 0.098 | 0.098 | 0.098 |
| walks follower | 0.097 | 0.088 | 0.112 |
| promenade follower | 0.094 | 0.078 | 0.113 |
| open.reverse.turn follower | 0.068 | 0.066 | 0.068 |
| side.step leader | 0.062 | 0.057 | 0.085 |
| back.corte follower | 0.059 | 0.043 | 0.079 |
| rock.turn leader | 0.059 | 0.058 | 0.071 |
| open.reverse.turn leader | 0.019 | 0.016 | 0.026 |
| back.corte leader | 0.017 | 0.016 | 0.022 |
| pause, both | 0 | 0 | 0 |

Neutral clock walks leader: 0.078.

What was tried:
- A heel release inside the solver (binary search on the roll about the ball until the leg reaches) lifts the
  pelvis, but it moves the solver's ankles off their marks. `feetStayOnTheirMarksAtMovementEnd` and
  `standingFootDoesNotSlide` require solver ankles on their marks at ankleHeight to 1e-9, and they failed in
  their hundreds. Foot pitch belongs to the PoseDetail layer, so the solver is the wrong place. Reverted.
- Timing 0.1/0.6: helps (walks leader 0.092) but stays above neutral, and it shortens the source's "delay
  the movement of the non-supporting foot". Not kept: half a fix that changes the look of every figure.

What landed: `ballroomTangoHoldsItsLevel` now pins every ballroom figure at its staccato range plus 3 mm
(`pinnedLevel`), outside the known issue, so a regression fails. A new ballroom figure without a row fails
too. Falsified: footStarts 0.3 gave 9 pinned failures (walks leader 0.126 against 0.111); restored, it
passes. The 2 cm target stays a known issue.

Open (deferral): the fix is a heel release in the PoseDetail grounding plus a pelvis raise in the app
pipeline after `HumanRetarget.refit`, outside the solver contract.

## DG-122 (a): "passes beside"

Read https://www.rounddancing.net/dance/articles/tangogostop.html (curl, raw text). It has "fairly sharply
bring the trail foot to the lead foot" and, for closing, "the ball of the trail foot about even with the
instep of the lead foot". It never says the free foot passes beside the standing foot. The FeetMotionTests
rank 3 comment now quotes what is there and marks the path around the foot as unsourced. The solver's own
"passes beside" comments are descriptions with no citation, so they stay.

## DG-122 (b): promenade head

- ballroomdancers.com Tango overview: only "a sharp head snap to promenade position".
- Kaye West and Larry Caves, Harmonious Movement, Semi-Closed / Promenade
  (home.csulb.edu/~kwest/wido/articles/harmony-semi.pdf): "Both dancers look toward the direction they are
  moving"; he "looks to the LOD as he steps forward"; she "adds a maximum 1/8 of a rotation of the head to
  her right". Matches the code (leader 30 left, follower 40 right, under 45).
- tangogostop: fold to closed is "a sharp but slight rotation of the woman's head and upper body to the left".
- Contradiction: West and Caves, Refining Closed Position (harmony-cp.pdf, page 6): the follow's head is "to
  her left" but she "does not (1) rotate her head"; the look comes from her body turning under it. The code
  turns her head 30 degrees against her chest in the closed hold. Behaviour not changed; deferral.
- Leader's head to his left in the closed hold: no source found.

## DG-122 (c): grounded test coupling

`grounded` promises clearance of at least min(0.06, flat clearance). The test asserted an absolute 0.06, so a
solver change that brought the flat legs under 0.06 failed a grounding test. It now asserts the promise per
frame (tolerance 1e-4) and leaves absolute clearance to LegClearanceTests. Current margin over the promise:
1.3e-8 at tango.basic8 beat 11.95 (grounding retreats to exactly the floor there). Falsified: making
`grounded` return the full pitch always fails it by 0.025 m at tango.cruzada beat 6.2; restored, it passes.
Not executed: a solver change that narrows flat clearance under 0.06 (the decoupling is argued from the code).

Full kit suite on the working tree: 234 tests, 0 failures, 0 skipped.
