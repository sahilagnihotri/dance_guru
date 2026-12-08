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
