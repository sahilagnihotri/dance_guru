# verify-r6: independent check of movement round 6 (2026-12-04)

Checked b074d8a (DG-117 toe room and footStarts), 3a5bf08 (DG-140 roomFadesOverHalfABeat), e151115 (DG-141
grounding jumps on both figures, seeds 1 to 7) and 06da62d (DG-138 CouplePoseSolver.beside). Every run was on a
clean `git archive` export under DerivedData/verify-r6*, never the live tree. Base for comparison: 0b89954.

## 1. Full kit suite, export of HEAD 06da62d, three runs

| Run | Tests | Passed | Failed | Skipped (xunit) | Known issues | Time |
|---|---|---|---|---|---|---|
| 1 | 242 | 242 | 0 | 0 | 136 | 121.6 s |
| 2 | 242 | 242 | 0 | 0 | 136 | 122.8 s |
| 3 | 242 | 242 | 0 | 0 | 136 | 135.2 s |

136 known = 127 in freeFootPassesBesideTheStandingFoot plus 9 in ballroomTangoHoldsItsLevel. Base 0b89954: 250
tests with my probes, 155 known (146 + 9), which matches motion-r6's 155 before the solver commit. The prints were
identical in all three runs (FEET-GROUND-JUMP mannequin 3.044 deg at 52.32 seed 2, human 2.969 at 52.31 seed 2,
pelvis 0.006; ROOM-FADE 0.750 heel and toe, 13100 and 26000 frames). footPathBrushesThroughTheCollectPoint
passed all three times; it is still unseeded (verify-r5), so three greens do not clear it.

## 2. Falsification (each mutation in its own export)

| Item | Mutation | Result |
|---|---|---|
| DG-117 both parts | toeRoom 25 to 0 and `starts = 0.0` (mutA; the literal 0b89954 PoseDetail does not compile with the new test) | ballroomTangoHoldsItsLevel FAILS on 4 rows; ballroomGroundingNeverJumps FAILS mannequin 5.603 at 26.45 seed 2 (human 3.870); roomFadesOverHalfABeat FAILS (toeFading 0). Matches |
| DG-117 footStarts only | `starts = 0.0` (mutE) | ballroomTangoHoldsItsLevel FAILS on 2 rows; mannequin 5.603 at 26.45 seed 2 again. Matches the attribution claim |
| DG-140 heel fade | `return room * (1 - smoothstep)` to `return 0` (mutB) | roomFadesOverHalfABeat FAILS, heel rises 25.0 at beat 2.0 seed 1 leader right. ballroomGroundingNeverJumps still passes, so this test is the only guard |
| DG-140 toe fade | `fade = 1.0` (mutC) | roomFadesOverHalfABeat FAILS toe 25.0; ballroomGroundingNeverJumps FAILS both (human 10.0, mannequin 12.4) |
| DG-138 wiring | call site `aside = 0.0` (mutD) | freeFootPassesBesideTheStandingFoot FAILS with 19 unrecorded issues (146 with 127 known). freeFootMovesAsideOnlyBetweenItsMarks still PASSES: it calls `beside` directly, so it does not guard the wiring |
| DG-138 function | `beside` body `return 0` (mutF) | freeFootMovesAsideOnlyBetweenItsMarks FAILS (mid > 0.01, gap >= 0.045) and the 19 own feet issues come back. Matches |

## 3. Look probes, HEAD against 0b89954 (probe source DerivedData/verify-r6-probe, Probe R6 suites)

- Pelvis range, mannequin / human: same as the motion-r6 table to the mm. No row rose; walks follower 0.076 /
  0.085 is still about twice the leader.
- Grounding jumps, seeds 1 2 3 5 7 11: mannequin 5.60 to 3.04 deg, pitch over 3 deg in 28 to 10 frames; human
  3.87 to 2.97, over 3 deg 25 to 0; pelvis 0.013 to 0.006.
- Below the floor: lowest 0.0000, 0 frames below 2 mm. Both heels up: 0 frames, every figure and role.
- Heel up on a weighted foot (share over 0.7, more than 3 deg past asked): open.reverse.turn follower 19/14 to 0,
  walks follower human 36 to 17. No row rose. Worst still 8.8 deg (walks and promenade follower).
- Ball then heel rocks 16 and heel then ball 14 / 15: unchanged. Heel to toe flips 56 / 57: unchanged.
- Partner clearance per figure: identical except tango.media.luna 0.1492 to 0.1461. Minimum ocho.cortado 0.0608.
- Own feet per figure (figure minimum): identical lines; the 19 cleared movements each sat in a figure that still
  holds a worse movement.
- Hand reach (EMBRACE prints): identical. No hops (both feet up) in any figure.

## 4. New things a dancer might see

- The move aside has a kink at each end. rock.turn leader mv2: the free left goes 0 to 6 mm aside in one 0.01
  beat at 4.31, peaks at 28.7 mm (over besideMost 0.02, inside the 0.03 rounding), and drops 2.5 mm to 0 at 4.51.
  Floor plane acceleration 3.1 to 16.2 mm per (0.01 beat)^2; side.step leader mv4 3.5 to 16.5 (peak 18.7 mm
  aside, beat 6.37 to 6.51); rock.turn follower mv3 3.3 to 9.4; side.step follower mv5 3.4 to 8.1. The profile is a
  rate limited tent plus an unlimited `here` floor, so velocity steps at the ends. A 2 to 3 cm sideways flick
  over a fifth of a beat at 1.5 to 2.5 cm lift: small, but it is the only path that changed shape. No foot swings
  out wide: the largest sideways departure from the straight line between marks changed by at most 7 mm per
  movement, except rock.turn leader mv1, 0.000 to 0.029 m (a straight step now bows 3 cm aside).
- Toe room on the stretched front leg in walks: follower right asked 6.3 at t0.7 is shown 24.1 at t0.8 and 25 to
  the end (was 5.3, 9.7, 13.4, 15). A quick toe flick up to 25 deg, under the 4 deg per frame bound; weight
  share on that foot is 0.18 or less. Worth a look on screen.
- Pre-existing knee swing, slightly worse: grounded human, seed 5 leader beat 5.19 to 5.26, right knee moves
  14 cm sideways in 0.07 beat (5.0 cm in one 0.01 beat, was 4.3) while the solver knee moves 1.5 cm. Foot lifted
  4 to 5 cm on its ball at -25 (was -21). Present at 0b89954, so not this round's, but no test catches it.
- Speed: solver.pose is about 4 times slower in debug (ownFeetAll 4.7 s to 19.2 s, run side by side) and 1.6 times
  in release (0.33 to 0.52 s); the kit suite went from about 40 s to 122 s. `beside` resamples the whole
  movement 48 times with an O(n^2) envelope on every pose call.

## Issues

- medium: beside profile has velocity steps at its ends (acc up to 16.5 against 3.5 before); not guarded.
- medium: grounded knee swings 14 cm sideways in 0.07 beat, seed 5 leader beat 5.2; pre-existing, 4.3 to 5.0 cm per frame.
- minor: freeFootMovesAsideOnlyBetweenItsMarks does not guard the call site (mutD passes it); the own feet test does.
- minor: debug solver 4x slower, suite 3x slower; release 1.6x.
- minor: the new solver test was inserted between freeFootComesInBesideTheStandingFoot and its doc comment, so
  that comment now describes the wrong test.
- note: toe room flicks the walks follower's front toes 6 to 24 deg in 0.1 beat.
