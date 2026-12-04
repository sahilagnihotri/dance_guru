# motion-r4: DG-117 ballroom pelvis bob, heel room in the grounding

---- 2026-12-04 ----

## What changed

`PoseDetail.heelRoom` (ballroom tango -25 degrees, Argentine styles 0). In `PoseDetail.grounded`, after the
solver, each foot not on a toe lead may roll further onto its ball, toward the pitch in [own, heelRoom] that
lets its hip sit highest (searched by the degree). The release is eased in by
clamp(shortfall / 6 cm) x clamp(1 - own pitch / 5 degrees), where the shortfall is the standing hip height
(`standingHeight`, the solver's 0.95 m pelvis fitted to the legs) minus the highest the hip can sit over
its own pitch. The hips then rise to what the rolled feet allow, capped at standing height, levelled
within the solver's hip drop; the pelvis rises by the mean. Solver ankles stay on their marks; only the
drawn pose moves. The pair grounding scales heelRoom with the pitches when it backs off for clearance.
The 6 cm and 5 degree scales are tuning, not sourced. The back heel lifting in a tango stride is
unsourced (ballroomdancers.com not reachable from the sandbox: curl exit 60 on https, empty on http).

Tried and dropped:
- First version, take the first pitch from own toward the room that fits. Better ranges (walks follower
  0.075), but it turned a +15 toe lead into -23 heel up in one frame, and snapped 0 to -25 between frames
  (a rounding tie: the hip placed at exactly `tallest`, so `fits` failed by 1e-16 and the fallback bisected
  to 0). The tie is fixed by placing the hip 1 micrometre short of the reach.
- Fixed -25 target weighted by height gain, and "hip ahead of the toes" weights: weaker on every row.
- Toe lead fade over 15 degrees: walks follower 0.102 and a 10.8 degree jump. Worse.
- Steeper rooms on the first version: -40 took promenade and walks leader to 0.011; -60 to 0.002. Not
  kept: a 40 to 60 degree heel up on a standing foot has no source and looks like a releve.

## Pelvis range per ballroom figure and role (m)

Mannequin uses the solver legs, human the HumanRig legs after refit; both after the pair grounding.

| figure, role | staccato before (mannequin / human) | neutral clock (solver / human) | after (mannequin / human) |
|---|---|---|---|
| back.corte follower | 0.060 / 0.071 | 0.031 / 0.041 | 0.013 / 0.017 |
| back.corte leader | 0.017 / 0.018 | 0.016 / 0.018 | 0.011 / 0.011 |
| open.reverse.turn follower | 0.068 / 0.073 | 0.061 / 0.066 | 0.041 / 0.042 |
| open.reverse.turn leader | 0.019 / 0.024 | 0.013 / 0.016 | 0.014 / 0.016 |
| promenade follower | 0.094 / 0.104 | 0.067 / 0.077 | 0.059 / 0.055 |
| promenade leader | 0.108 / 0.109 | 0.078 / 0.079 | 0.042 / 0.031 |
| rock.turn follower | 0.098 / 0.097 | 0.098 / 0.097 | 0.059 / 0.051 |
| rock.turn leader | 0.059 / 0.060 | 0.056 / 0.056 | 0.045 / 0.042 |
| side.step follower | 0.098 / 0.098 | 0.098 / 0.098 | 0.060 / 0.058 |
| side.step leader | 0.062 / 0.068 | 0.056 / 0.056 | 0.054 / 0.058 |
| walks follower | 0.097 / 0.106 | 0.081 / 0.090 | 0.083 / 0.091 |
| walks leader | 0.108 / 0.109 | 0.078 / 0.079 | 0.042 / 0.031 |
| pause, both | 0 / 0 | 0 / 0 | 0 / 0 |

Above neutral after the change: walks follower (mannequin 0.083 against 0.081, human 0.091 against
0.090), side step leader human (0.058 against 0.056), ORT leader mannequin (0.014 against 0.013). None
reaches 2 cm except back corte and the ORT leader, so the known issue stays.

Would a dancer see it: the walks, promenade and rock turn rows drop from about 10 cm to 3 to 6 cm, which
still reads as a bob next to a source that asks for a constant level. Back corte and the ORT leader (1 to
2 cm) read as level.

Argentine styles: unchanged, identical to before (heelRoom 0 skips the new path). Worst Argentine rows,
solver / human: tango.parada follower 0.149 / 0.163, tango.crosswalk, salida.cruzada and ocho.milonguero
leader 0.095 / 0.096, tango.sacada follower 0.074 / 0.084.

## Smoothness

New `ballroomGroundingNeverJumps` on a generated ballroom sequence (advanced, 4 phrases, seed 7), human
figures, 0.01 beat steps: worst grounded pitch change 3.87 degrees and pelvis 1.28 cm, both at beat
32.30 to 32.34, where the follower's landing foot leaves its toe lead (+5 to 0) while her hips sit 8 cm
under standing, so the release fades in over about 0.09 beat. Without the heel room: 1.95 degrees and
0.7 cm. Pinned at 4 degrees and 1.5 cm. Faster than the asked pitches allow (3 degrees); deferral.

## Hands

`HumanRetarget.embrace` is computed in the app (CoupleView) before grounding, so the hand targets do not
rise with the pelvis. Measured on every bundled step, 64 frames: max ballroom pelvis raise 8.3 cm (first
version); hands still reach their targets (worst miss unchanged, 0 frames over 3 cm with targets computed
before or after grounding), because the arms bend more. The hand sits up to the raise lower on the
partner's back than it would with targets computed after grounding. App fix (embrace after grounding) is
outside my paths; deferral.

## Falsification

- `ballroomTangoHoldsItsLevel` pins: ballroom heelRoom set to 0, 12 pinned rows fail (walks leader 0.109
  against 0.042 + 0.003); restored, they pass.
- `ballroomGroundingNeverJumps`: heelRoom 0 fails `raised > 100` (0 frames raised); restored, passes.
  Re-injecting the rounding tie (hip placed at exactly `tallest`) fails `pitch <= 4` with 25 degrees at
  beat 3.07; restored, passes.
- Both falsified on the final design, in the clean copy only (DerivedData/clean-motion-r4).

Suites: clean copy 236 passed, 0 failed, 0 skipped, 9 known issues; working tree 237 passed (a sibling's
test included), 0 failed, 0 skipped, 9 known issues. Leg clearance minimum 0.061 m (tango.ocho.cortado);
grounding margin over the clearance promise 1.3e-7.
