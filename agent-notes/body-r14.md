# body-r14 notes (round 14, DG-179 body side)

## 2026-12-08 baseline and crude probe

Probe test (scratch, not committed): DerivedData/body-r14-*/.../Motion/ProbeR14Open.swift, chest gap is the closest
approach of the two chest ellipses (content-r13's measure), apart is the floor distance between the body paths that
`Embrace.leanRoom` reads.

HEAD 0f5129d (export body-r14-1, kit 316 with the probe, 0 failed, 0 skipped):
- parada gap 0.000 to 0.064, apart 0.339 to 0.430; sacada 0.000 to 0.056, 0.299 to 0.422; sanguchito 0.000 to
  0.021, 0.217 to 0.401; ocho.cortado 0.000 to 0.007, 0.350 to 0.385; ochos.forward 0.000 to 0.026, 0.350 to 0.403;
  ochos.back and vals.ochos.back 0.000 to 0.110, 0.350 to 0.463. Lean 0 in all. lesson.embrace.open gap 0.201,
  apart 0.520, lean 10.

Crude probe (export body-r14-2): every follower foot of the 7 open figures, start included, pushed 0.12 m radially
away from the leader's feet midpoint of the same movement. Gap min: parada 0.103, ocho.cortado 0.114,
ochos.forward 0.112, ochos.back 0.113, sacada 0.033, sanguchito 0.000 (her foot between his). Apart 0.40 to 0.58,
so leanRoom (0 below 0.47, full from 0.50) switches the 10 deg lean on and off inside each figure.
Kit: 316 tests, 927 failure records (most are content: sequence continuity from the pushed start, marks).
Body side failures:
- everyOtherStepStandsUpright: every open figure now leans part of the time (by design of the move).
- openEmbraceFollowerHandOnUpperArm: her hand at 1.0 to 1.06 of his upper arm, 17 frames, all in the synthetic
  `apart(0.07)` frames (0.19 m beyond the hold in total), ocho.cortado, ochos.back, ochos.forward.
- openEmbraceLeaderHandOnShoulderBlade: 7 figures' beat 0 `apart 0.07` frames, hand not behind her back and at her
  shoulder line (-0.003 m below).
- openFiguresHoldTheOpenEmbrace: his hand in front of her back seam 2 frames (ochos.back widest).
- joinedHandsMeetPalmToPalm: his hand in front of her at sanguchito beats 3.61 and 9.03.
- a hand jumps 0.057 m in 0.01 beat (the lean switching on).

Crude probe upright (export body-r14-3: the 0.12 push plus `Embrace.openLean` 0): the lean is what lets the arms
reach at the open distance. Without it: his hand not behind her back in all 32 lesson.embrace.open frames (at her
shoulder line), his hand in front of her back seam 30 frames and in front of her 30 frames (ochos.back), her
hand past his elbow 34 apart frames, palm off the arm 9, the hand leaves the back in 112 of 3136 frames. So
dropping the lean is not a body option unless the arm model changes too.

Leaned chest gap (probe rings: each rig's chest ellipse at 0.05, 0.15, 0.25 m below its shoulder line, moved by
`HumanRetarget.leaned`, closest 3D approach). The flat gap ignores the lean:
- lesson.embrace.open: flat 0.201, leaned 0.104 (inside R9's 0.10 to 0.15 at the chests already).
- 0.12 push (export body-r14-2): leaned min parada 0.083, sacada 0.039, sanguchito 0.022, ocho.cortado 0.068,
  ochos.forward 0.077, ochos.back 0.082. Lean rate up to 93 deg per beat (sacada beat 6.80), 47 parada, 74
  sanguchito: the 0.47 to 0.50 ramp sits inside the band.
Sent to content-r14 (fit the leaned gap) and main (ruling on which reading).
