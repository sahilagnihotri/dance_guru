# motion-r6: follower bob, room fade guard, grounding jumps (2026-12-04)

---- 2026-12-04 ----

## DG-117 follower: why her pelvis bobs more than his

Measured with a scratch probe (not committed) on the mannequin, walks and promenade, 0.05 and 0.01 beat.

Walks. At the end of a backward walk her stretched leg is her FRONT leg, which the model asks for a toe
release (toes up, heel down). His stretched leg is his BACK leg, which rises onto its ball under the heel
room. Rolling about the heel gains little: at beat 2.0 her front hip reaches 0.920 m on toes up 15 against
0.901 flat, while his back leg on its ball at -25 reaches 0.969. Since da02c23 a toe releasing foot has no
heel room at all. Her stride in walks mv1 is also longer than his (split 0.38 m against 0.265, her front
ankle 0.426 m from her hip against his back ankle 0.301), which is content, not in these paths.

Promenade. Her low point (beat 4.25, mannequin 0.891) was a lift off, not a stretch: her trailing left foot
stood on its ball at -25, holding the pelvis at 0.950, until the next movement began. The moving foot's
pitch then turned toward its lead from t 0, while ballroom tango's staccato clock keeps that foot on the
floor until `StyleAction.footStarts` (0.2). As its asked pitch went 0.19, 0.73, 1.56, 2.63, 3.89 the heel
room weight `1 - own/5` faded, so the shown pitch went -24, -21, -16.7, -10.5, -2.5 and the pelvis fell
0.949, 0.942, 0.933, 0.910, 0.891 while the foot was still down (lift 0.007).

## Fix (PoseDetail.swift)

1. The moving foot turns toward its lead from `footStarts` instead of from t 0 (ballroom only; every other
   style has footStarts 0, so unchanged). The pitch still reaches its lead by `leadBy`.
2. Toe room: a standing foot asked for a toe release may lift its toes further, to 25 degrees, when its leg
   falls short, weighted `clamp(own/5 - 1)` (5 to 10 degrees asked) so it never overlaps the heel band. It
   comes in over `roomFadeBeats` and goes out over the same once the foot is the moving foot. 25 and the
   5 to 10 band are unsourced.

A first try gave toe room to every foot, weighted `clamp(own/5)`: it fought the heel band and made the
promenade follower worse (0.059 to 0.064). Toe room on the moving foot as well (band 5 to 10) made
ballroomGroundingNeverJumps fail at 11.6 degrees per 0.01 beat at beat 32.37 on seed 7: her lifted landing
foot asked 9.5 to 8.2 was shown 25 then 19.8 then 8.2 as the band weight ran out. Hence standing feet only.

## Pelvis range per ballroom figure and role (m), mannequin / human

Every figure sampled 101 times per movement, pair grounding (`pelvisRangesMeasured`).

| figure, role | before (0b89954) | after |
|---|---|---|
| back.corte follower | 0.013 / 0.017 | 0.013 / 0.017 |
| back.corte leader | 0.011 / 0.011 | 0.009 / 0.008 |
| open.reverse.turn follower | 0.041 / 0.042 | 0.041 / 0.042 |
| open.reverse.turn leader | 0.014 / 0.016 | 0.011 / 0.014 |
| promenade follower | 0.059 / 0.055 | 0.029 / 0.038 |
| promenade leader | 0.042 / 0.031 | 0.042 / 0.031 |
| rock.turn follower | 0.059 / 0.051 | 0.059 / 0.048 |
| rock.turn leader | 0.045 / 0.042 | 0.038 / 0.035 |
| side.step follower | 0.060 / 0.058 | 0.060 / 0.051 |
| side.step leader | 0.054 / 0.058 | 0.037 / 0.034 |
| walks follower | 0.083 / 0.091 | 0.076 / 0.085 |
| walks leader | 0.042 / 0.031 | 0.042 / 0.031 |
| pause, both | 0 / 0 | 0 / 0 |

No row rose. The walks follower is still twice the leader: the rest is her longer stride and the small
reach a heel roll gives, which this fix does not remove. `pinnedLevel` holds the larger of each pair to
the mm, checked at plus 3 mm.

Guards: ballroomFootNeverRocksFromBallToHeel 26872 foot frames, 0 rocks. ballroomGroundingNeverJumps
(seed 7, human) 2.969 deg at beat 44.31 and 0.006 m at 32.38, against 3.870 and 0.013 before.

Falsification: PoseDetail.swift back to HEAD with the repinned test: ballroomTangoHoldsItsLevel fails on
four rows (promenade follower 0.059, rock turn leader 0.045, side step leader 0.058, walks follower 0.091).
Restored: passes.

## DG-140: the half beat room fade is guarded

`PoseDetailFootTests.roomFadesOverHalfABeat`: generated ballroom sequences on seeds 1 to 7, both roles,
every 0.01 beat, boundaries included. Heel room may not rise toward 0 by more than 2 degrees per 0.01 beat,
toe room may not change by more than 2. Measured 0.750 for both (the smoothstep's steepest, 25 x 1.5 x
0.01 / 0.5), at beat 31.25 seed 1 follower left; 13100 heel frames and 26000 toe frames fading, both
counts checked over 100 so the test cannot pass on nothing.

Falsification: the heel fade replaced by `return 0` fails at 25.0 degrees (beat 2.0, seed 1, leader right).
The toe fade made instant (`fade = 1.0`) fails at 25.0 on the toe bound. Restored: passes.

## DG-141: grounding jumps on both figures and seven seeds

`FeetMotionTests.ballroomGroundingNeverJumps` now takes `drawn` (mannequin, human) and walks generated
ballroom sequences on seeds 1 to 7 at 0.01 beat; bounds unchanged (4 degrees, 1.5 cm per 0.01 beat), frames
raised over 5 mm must exceed 700.

| | pitch jump | pelvis jump | raised frames |
|---|---|---|---|
| mannequin, 0b89954 | 5.603 at 26.45, seed 2 follower right | 0.012 at 4.34, seed 5 follower | 34444 |
| human, 0b89954 | 3.870 at 32.30, seed 7 follower right | 0.013 at 4.34, seed 5 follower | 37659 |
| mannequin, after | 3.044 at 52.32, seed 2 follower left | 0.006 at 32.37, seed 7 follower | 35728 |
| human, after | 2.969 at 52.31, seed 2 follower left | 0.006 at 4.38, seed 5 follower | 38826 |

The 5.60 jump was in these paths and is gone with the DG-117 fix. Attribution by switching parts off on
HEAD: with the moving foot turning from t 0 again (footStarts ignored, toe room kept) the mannequin is
back at 5.603 at 26.45 seed 2, so it was the foot turning to its lead while still on the floor, the same
lift off as the promenade dip.

Falsification: the extended test against PoseDetail.swift of 0b89954 fails on the mannequin case at
5.603 degrees, beat 26.45, seed 2. Restored: both cases pass.
