# verify-r7: independent check of movement round 7 (2026-12-04)

Checked b8e55a2 (DG-147 knee bend line), 5a3e1f5 (DG-148 ballroom toe room), 2cd73ed (DG-144 eased move aside),
c1c6b6b (DG-145 aside test through the solver) and 7454ee9 (DG-146 plan cache). HEAD 104800c changes only
TODO.md and tasks.md, so its Packages tree matches 7454ee9 (checked by diffing a fresh `git archive`). Every run
was on a clean export under DerivedData/verify-r7*, never the live tree. Comparison base: verify-r6's numbers at
06da62d. Packages has no change between 06da62d and 9c7760d.

## 1. Full kit suite, export of HEAD, three runs

| Run | Tests | Passed | Failed | Skipped (xunit) | Known issues | Time |
|---|---|---|---|---|---|---|
| 1 | 245 | 245 | 0 | 0 | 136 | 38.7 s |
| 2 | 245 | 245 | 0 | 0 | 136 | 36.0 s |
| 3 | 245 | 245 | 0 | 0 | 136 | 47.0 s |

The prints were identical in all three runs. Suite time fell from 122 to 135 s at r6 to 36 to 47 s, which fits
the DG-146 speed claim. ASIDE-ACCELERATION: 20 movements, worst 3.956 mm (rock.turn leader 1, beat 2.48).
KNEE-SWING: 0.008 m human, 0.007 m mannequin. TOE-RISE: 10.83 deg. STACCATO max 0.500.

## 2. Falsification (each mutation in its own export, full suite)

| Item | Mutation | Result |
|---|---|---|
| DG-144 | aside call site uses the 06da62d profile (mutA2) | moveAsideEasesInAndOut FAILS, 5.972 mm at rock.turn leader 2 beat 4.30. freeFootMovesAsideOnlyBetweenItsMarks also fails (widest > 0.04). Suite 164 s. Matches |
| DG-144 | `smootherstep` returns `c`, a linear ramp with a speed step at each end (mutA) | moveAsideEasesInAndOut PASSES, worst 2.902 mm, lower than the eased 3.956. Only ballroomTangoFootMovesSharplyThenHolds fails (fraction > 0.5). The named test does not detect the speed step it says it guards |
| DG-145 | call site `asideMove = right * 0.0` (mutB) | freeFootMovesAsideOnlyBetweenItsMarks FAILS (widest, narrowest), moveAsideEasesInAndOut FAILS (0 moved), own feet 19 unrecorded issues. Matches: the r6 hole is closed |
| DG-146 | cache key `[side]` only (mutC2) | the aside tests and own feet fail (19 issues). Caught |
| DG-146 | cache key leaves out `via` (mutC) | whole suite PASSES. No test covers the cache; the in-process probe found warm against fresh max diff 0 over 23058 poses |
| DG-147 refit half | HumanRetarget axis back to `ankle - hip` (mutD) | groundedKneeNeverSwingsSideways FAILS human only, 0.028 m at seed 5 beat 5.23; mannequin passes (refit is human only) |
| DG-147 grounded half | PoseDetail.knee bend back to the new line (mutD2) | FAILS both: mannequin 0.112 m at seed 5 beat 5.23, human 0.023 m. Matches |
| DG-148 | toe room cap removed, `return faded` (mutE) | releasedToesRiseWithTheRelease FAILS both, 18.17 deg human, 17.88 mannequin. Matches |

## 3. Look probes, HEAD against verify-r6 (probe source DerivedData/verify-r7-probe, R6 suites plus Probe R7)

- Free foot floor acceleration (PROBE-PATH): rock.turn leader mv2 16.19 to 2.77 mm, side.step leader mv4 16.46
  to 2.74, rock.turn follower mv3 9.40 to 3.30, side.step follower mv5 8.12 to 3.35, mv8 5.42 to 1.32. One rose:
  rock.turn leader mv1 2.85 to 3.90 mm. 30 of 540 lines changed, all in moved aside movements.
- Aside onset: every first nonzero frame is 0.00 to 0.08 mm (r6: 0 to 6 mm in one frame). Largest one frame
  change 7.95 mm, rock.turn leader mv1 (29.6 mm aside over 0.52 beat).
- Own feet gaps (PROBE-OWN, OWNALL, OWN-MIN): identical, minimum 0.065 m side.step leader beat 11.41.
- Partner clearance: minimum 0.0612 tango.ocho.cortado (was 0.0608). Lines changed in most figures by DG-147's
  knees: largest drops tango.ochos.back 0.1834 to 0.1537, vals.turn 0.1703 to 0.1612, giro.left -8.7 mm; rises
  baldosa +22 mm, walks +13. Suite clearance minimum 0.0600 (promise margin 1.2e-7, at r6 too).
- Pelvis ranges per role (PELVIS prints and PROBE-HEEL ranges): identical.
- Grounding jumps (PROBE-JUMP and FEET-GROUND-JUMP): identical worst values, 3.044 / 2.969 deg, pelvis 0.006.
- Knee sideways speed: seed 5 leader beat 5.15 to 5.32 now moves 2.5 to 3 mm per 0.01 beat (was 14 cm in 0.07).
  PROBE-GKNEE worst move 0.0505 to 0.0312 m, now at seed 5 beat 32.41 with a 6.0 deg knee angle change, unchanged
  from r6 there.
- Toe pitch rate: walks follower mv1 front toes t0.7 to t0.8 now 5.5 to 15.8 deg (was 6.3 to 24.1). Suite worst
  10.83 deg per 0.1 beat, against a 12 deg bound.
- Hand reach (EMBRACE): identical. Below the floor: lowest contact 0.0, none below. Both heels up
  (PROBE-BOTHDOWN, HEEL bothUp): identical, 0.

## 4. New things a dancer might see

- rock.turn leader mv1, a straight step, still bows 3 cm aside, and now does it faster: 7.95 mm in one 0.01
  beat, and its whole foot acceleration rose 2.85 to 3.90 mm. It is the worst movement under the new test bound.
- At seed 5 leader beat 5.15 the grounded right knee sits about 10 cm in x from the refit knee (-0.406 against
  -0.305). At r6 it was 8 cm on the other side (-0.213). It is steady now, but the direction a raised leg's knee
  points still depends on the line used. Worth a look on screen.
- Nothing else new seen.

## Issues

- medium: moveAsideEasesInAndOut does not guard what it names. A linear ramp with a speed step at each end
  passes it at 2.90 mm, under the eased 3.96. A third difference (jerk) or a speed step check would catch it.
- minor: the DG-146 cache has no test. Dropping `via` from the key passes the whole suite.
- minor: rock.turn leader mv1 is a 3 cm, 0.5 beat sideways bow on a straight step, peak 7.95 mm per frame.
- note: TOE-RISE worst 10.83 sits 1.2 deg under its 12 deg bound. Its "frames over 10 degrees" count is about
  30700 at HEAD and 31200 with the fix reverted, so that count is not driven by this fix; I did not check what
  it counts.
