
## 2026-12-04 DG-127 own feet (content-r5)

### Step 1: own feet test

New test file: Packages/DanceGuruKit/Tests/DanceGuruKitTests/Steps/OwnFeetClearanceTests.swift.

Measure (taken from the verify-r4 probe):

* Each foot is its plan centreline, from 0.05 m behind the ankle (FootShape.heelBack) to 0.20 m ahead of it.
* The gap is the closest distance between the two centrelines, from the solver pose.
* A movement is sampled every 0.01 beat, and only while one foot is free and low and the other is standing.
  * Free and low means a lift over 0.002 m and under 0.05 m.
  * Standing means a lift at or under 0.002 m.
* Each movement is checked on its own, for both roles and for every bundled step.

Why per movement:

* A minimum over the whole figure cannot tell 5985ff7^ from HEAD on the side step.
* The leader's worst gap in that figure is at beat 1.43 in both versions.

Threshold: 0.045 m, half the 0.09 m mannequin foot box (App/Sources/Figures/Mannequin.swift).

* At or above it, the free foot's middle line stays outside the standing foot, so the feet at most brush side by side.
* Below it, the free foot's middle passes inside the standing foot.

Measured references:

* Argentine walk collects pass at 0.052 to 0.080.
* Side step rock 6 with no via: 0.059.
* Side step rock 6 with the 5985ff7 far side via: 0.000 (beat 11.46, sole 0.025 m up).

Distribution at da02c23, before the via fix: 147 movements are under 0.045 m.

| Gap band (m) | Movements |
| --- | --- |
| under 0.005 | 113 |
| 0.005 to 0.02 | 16 |
| 0.02 to 0.035 | 9 |
| 0.035 to 0.045 | 9 |

Flagged movements by figure, as leader count plus follower count:

* giro.right 8+8
* ballroom side.step 6+6
* ballroom walks 6+6
* media.luna 6+6
* open.reverse.turn 6+5
* sanguchito 5+5
* promenade 4+5
* giro.left 0+8
* vals.turn 0+8
* rock.turn 3+4
* basic8 3+3
* back.corte 3+2
* ocho.milonguero 0+5
* parada 0+5
* ochos.back 0+4
* sacada 0+4
* baldosa 3+0
* ochos.forward 0+3
* salida.cruzada 0+3
* cruzada 0+2
* ocho.cortado 0+2

Most flagged movements sit near 0.000. Two kinds of movement produce them:

* Walks on one track, where the free toe passes the standing heel on the solver's straight swing. The lift is often only 0.003 to 0.010.
* Charted crosses, pivots and closes: ochos, giros, cruzadas and the vals turn.

The cause is the solver's swing path or the charted marks, not an authored via. They are outside these paths. The 146 left after the fix are held in `throughToday` with the gap measured for each. If a held movement comes clear, the test fails as an unrecorded known issue.

### Step 2: near side via for rock 6

The new via is `ROCK6_VIA_FROM_RIGHT = (-0.14, -0.14)` with collect off for him on that step.

* The curve now runs start, via, mark, with the via at (-0.47, 0.489).
* The via sits between his standing right foot (-0.33, 0.629) and the mark (-0.549, 0.453).
* The mark has not moved.
* Only ballroom.tango.side.step.json changed. The other six generated files are byte identical.

Grid on 2026-12-04 at da02c23. The partner minimum is sampled every 0.05 beat after the refit. Own gap is his worst on that step.

| Via (x, y), collect | Partner minimum (m) | Own gap (m) |
| --- | --- | --- |
| HEAD (0.05, 0), on | 0.0922 | 0.000 |
| no via | 0.0721 | 0.059 |
| (-0.04, 0.06), on | 0.0740 | 0.046 |
| (-0.10, -0.10), on | 0.0922 | 0.044 |
| (-0.10, -0.08), off | 0.0915 | 0.052 |
| (-0.12, -0.12), off | 0.0922 | 0.058 |
| (-0.14, -0.14), on | 0.0922 | 0.051 |
| **(-0.14, -0.14), off (chosen)** | **0.0922 (0.0920 at 0.01 beat)** | **0.065** |
| (-0.16, -0.16), off | 0.0922 | 0.071 |
| (-0.14, -0.10), off | 0.0821 | 0.073 |
| (-0.10, 0.06), off | 0.0624 | 0.102 |

Small negative x with positive y frees his feet but costs the partner margin. Along the diagonal toward the mark, both hold.

The chosen via keeps the figure's floor where it was, at the 6.30 beat (right shin to right shin, 0.092). The margin bound is not lowered.

### Falsification

Run with the HEAD JSON (the 5985ff7 far side via):

* sideStepRockSixPassesBesideHisRightHeel fails at 0.000, beat 11.46.
* freeFootPassesBesideTheStandingFoot fails (exit 1). Its only unheld change is side step leader 8.

Run with the 5985ff7^ JSON (no via):

* The rock 6 test passes at 0.059.
* sideStepKeepsRoomOverTheMargin fails at 0.0721.

The two tests pin the via from both sides.

With the regenerated JSON, all of them pass.

Full kit suite: 240 tests passed, 0 failed, with 155 known issues (146 of them new and held here, 9 already in Feet motion per style).
