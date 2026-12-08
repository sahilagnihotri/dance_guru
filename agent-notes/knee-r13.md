# knee-r13 notes

## 2026-12-08: DG-117 R3 knee relaxation try

Brief: does a constant slight knee relaxation for both partners (R3, Moore "kept slightly relaxed
throughout") bring the ballroom bob within the existing level limits, stride 0.30 unchanged, no limit raised.

### Source search for a knee amount

- No source gives a knee angle for a ballroom (International Standard) tango stance or walk. Searched again
  today: a general search for ballroom standing knee flexion kinematics found only ballet (grand plie, landing)
  and Latin walk studies (rumba, Bioautomation 2024; PMC10604096 Latin dancers' normal walking), no standard
  dance number.
- PeerJ, "Energetics and physiological aspects of Tango dance walking in the role of leader" (Argentine tango,
  17 dancers, https://peerj.com/reviewer-match/130281, abstract only): "Knee joint kinematics showed
  significantly greater flexion throughout the stance phase in tango walking." No degrees in the abstract; the
  full text was not reachable. Argentine leader role, not ballroom.
- Laguna 2020, "Biomechanical analysis and metric interpretation of 'walking' in tango dance" (European Review
  of Artistic Studies 11(4), doi 10.37334/eras.v11i4.249): read pages 1 to 5, qualitative gait phases, no knee
  angles.
- Titchenal 2015 (R6) gives gait midstance knee flexion 8.80 deg barefoot: normal walking, not a dance stance.
- So R3 stands: the direction is sourced (Moore; Finch "knees slightly flexed"), the amount is not. Every sink
  below is reported as UNSOURCED.

Context that matters: the solver already stands with the knees 16 to 18 deg from straight (pelvisHeight 0.95 on
a 0.88 leg above a 0.08 ankle; body-r12 measured the Argentine pause at 0.948 m, knees 15.8 to 18.2 deg). That
is already more than gait midstance, so "slightly relaxed" is arguably met today; any further sink is extra.

### Probe

Export DerivedData/knee-r13-1 (HEAD 49d9556 plus DerivedData/main-r13a.diff). Same mechanism as body-r12's
change 1 (agent-notes/body-r12.md, "DG-117 change 1"): `StyleAction.standingSink` for ballroom tango lowers the
solver's `tallest()` cap and `PoseDetail.grounded(leader:...)`'s standing target by the sink (scaled to each
dancer's legs), so the relaxation holds for both partners throughout. The probe reads the sink from
DerivedData/knee-r13-sink.txt. Nothing in the tree.

### Results (kit, swift-testing xml, 311 tests in 46 suites, 0 skipped every run)

Baseline (sink 0) fails 3 issues that are main's uncommitted DG-175 / DG-178 diff, not this try:
joinedHandsMeetPalmToPalm (0.109 to 1.010 between the shoulders), SacadaFamilyTests.holdSitsBetweenThemOnTheOpenSide
sanguchito (known issue not recorded, along 0.172 to 1.010). 93 known issues. They repeat in every row below
and are left out of the "new failures" column.

| sink (m) | ballroom pause pelvis (solver) | pause knees from straight | solver walks pelvis low to high | new failures |
|---|---|---|---|---|
| 0 | 0.9473 | 15.8 to 16.8 deg | 0.8626 to 0.9491 | none (grounding jump 3.18 deg, gate 4) |
| 0.0025 | 0.9456 | 17.2 to 18.3 | not printed | ballroomGroundingNeverJumps mannequin 8.18 deg (seed 5 follower right, beat 29.58) |
| 0.005 | 0.9438 | 18.7 to 19.7 | 0.8626 to 0.9447 | grounding jump 8.89 deg (mannequin and human, seed 5 follower right, beat 29.56); sideStepKeepsRoomOverTheMargin 0.0759; ORT 0.0686 under the 0.072 margin (figureKeepsRoom..., everyFigureClearsTheMarginOrIsExempt) |
| 0.010 | 0.9397 | 21.7 to 22.7 | 0.8626 to 0.9400 | grounding jump 10.1 to 10.8 deg; partnersLegsNeverMeet ORT 0.056, rock.turn 0.049, side.step 0.057 (thighs across sides, under the 0.06 floor); ballroomOnlyTheRightThighsComeCloser 0.049; exemptFiguresHoldTheirMeasuredGap rock.turn 0.0491 against 0.0649; margin tests |

Drawn pelvis range (FEET-LEVEL, larger of mannequin and human), against the 0.02 target:

| row | pin | sink 0 | 0.0025 | 0.005 | 0.010 |
|---|---|---|---|---|---|
| five.step F | 0.062 | 0.062 | 0.059 | 0.057 | 0.052 |
| side.step F | 0.060 | 0.055 | 0.053 | 0.050 | 0.045 |
| rock.turn F | 0.059 | 0.054 | 0.052 | 0.049 | 0.044 |
| five.step L | 0.045 | 0.045 | 0.042 | 0.040 | 0.035 |
| walks F | 0.041 | 0.043 | 0.040 | 0.038 | 0.033 |
| ORT F | 0.042 | 0.037 | 0.035 | 0.032 | 0.027 |
| walks L | 0.042 | 0.035 | 0.032 | 0.030 | 0.025 |
| promenade L | 0.042 | 0.034 | 0.032 | 0.029 | 0.025 |
| rock.turn L | 0.038 | 0.034 | 0.031 | 0.029 | 0.024 |
| side.step L | 0.037 | 0.033 | 0.030 | 0.028 | 0.024 |
| promenade F | 0.038 | 0.029 | 0.026 | 0.024 | 0.022 |

### Finding

- The relaxation takes off the TOP of the range only, about 1 mm of bob per mm of sink: the lows are set by reach
  (solver walks low 0.8626 m at every sink; her stretched front leg 0.30 m ahead, body-r12), which a knee
  relaxation cannot touch. So bringing every row under 0.02 needs about 4.2 cm of sink (five.step F) and walks F
  alone about 2.3 cm: knees about 29 deg from straight at 2.3 cm (body-r12 measured 27.5 to 28.5 at 2 cm) and
  further at 4.2 cm (not measured), against 16 to 17 today; that is not "slightly relaxed".
- Already at 2.5 mm (1.5 deg more knee) ballroomGroundingNeverJumps fails (8.2 deg against 4); at 5 mm the
  leg margins go; at 1 cm partnersLegsNeverMeet fails in ORT, rock turn and side step. Same mechanism as
  body-r12's change 1 (bent knees come forward into the partner, the pair grounding's shared pitch fraction
  collapses).
- No sink passes the gates, and none reaches the level target, so nothing is committed. Stride stays 0.30
  (R3), no pin or bound raised. The source search gave no amount anyway.
- What is left for DG-117 is the reach low itself (stride length or her trailing foot timing), not the stance.
