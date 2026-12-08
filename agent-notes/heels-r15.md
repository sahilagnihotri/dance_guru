# heels-r15 (DG-69 heels)

## 2026-12-08: step 1, shod rerun on HEAD 767594c (export DerivedData/heels-r15-1)

Overlay DerivedData/content-r13-probe/shod.patch with patch -p1: HumanRig hunk (leader 0.025, follower sandal 0.075)
and OwnFeet rest pitch hunk applied; FootAngleTests hunk already upstream (reject removed). Kit: 327 tests, failed,
356 issues (111 known), 0 skipped (no `<skipped` in the xml).

Shod failures, measured:
- partner legs under 0.06 (exempt pins broken): giro.left 0.0457 at beat 7.30, his right shin to her left shin (pin
  0.0629; was 0.059 at c123ec1, the giro.left rework made it worse shod); giro.right 0.0502 at 6.15, his left shin
  to her right thigh (pin 0.0662); ocho.cortado 0.0576 at 4.05, left shins (pin 0.0612).
- margin under 0.072 with no ruling: basic8 0.0609, salida.cruzada 0.0609. Cleared since T16: sanguchito (0.081 at
  4.70), giro.left left the margin list for the exempt list.
- own feet (freeFootPassesBesideTheStandingFoot, shod only): five.step F1 0.002 at 1.60, ocho.cortado F0 0.004 at
  0.66, sacada F1 0.006 at 2.63, sacada F5 0.010 at 8.75. (parada F0, sacada F2, F6 are throughToday rows.)
- backStepsLandOnTheBallThenLowerTheHeel: basic8 and salida.cruzada follower right back step beat 10.0, drawn -0.564
  (need -5). giro.left rows cleared since T16.
- ballroomTangoHoldsItsLevel follower: five.step 0.075 (pin 0.062), side.step 0.065 (0.060), rock.turn 0.065
  (0.059), ORT 0.058 (0.042), back.corte 0.025 (0.017).
- FootShapeHeelTests: heelsBendTheKneesBySource line 143 x224 and 164, refitStandsTheAnklesInTheShoes lines 107,
  108, 111. Both assume `HumanRig.for(role)` is the bare rig; they need building the bare rig explicitly.
- Not shod related: sacada chests overlap -0.020 at 6.0 is the DG-179 known issue.

## 2026-12-08: step 2, body side

FootShapeHeelTests built "bare" as `HumanRig.for(role)`, so shod by default they compared shoes with shoes. Now
`FootShapeHeelTests.barefoot(role)` (`wearing(heel: 0)`) in refitStandsTheAnklesInTheShoes and
heelsBendTheKneesBySource. Falsified on the shod overlay: HEAD's file fails 224 + 1 issues in heelsBendTheKneesBySource
and 3 in refitStandsTheAnklesInTheShoes (step 1 run); the new file passes all 9 heel tests shod (export heels-r15-1).
Bare gate on HEAD 5920826 plus this file (export heels-r15-2): kit 327 tests passed, 0 skipped, 110 known issues.

Ballroom follower level shod, measured (probe Probe/HeelsProbe.swift in heels-r15-1, her heel only, his 0.025):

| figure | bare | 0.025 | 0.045 | court 0.064 | sandal 0.075 | pin |
|---|---|---|---|---|---|---|
| five.step | 0.0619 | 0.0653 | 0.0689 | 0.0725 | 0.0749 | 0.062 |
| open.reverse.turn | 0.0370 | 0.0459 | 0.0524 | 0.0565 | 0.0581 | 0.042 |
| side.step | 0.0547 | 0.0515 | 0.0569 | 0.0623 | 0.0654 | 0.060 |
| rock.turn | 0.0532 | 0.0505 | 0.0562 | 0.0616 | 0.0647 | 0.059 |
| back.corte | 0.0179 | 0.0197 | 0.0216 | 0.0234 | 0.0246 | 0.017 |
| promenade | 0.0288 | 0.0311 | 0.0339 | 0.0368 | 0.0388 | 0.038 |
| walks | 0.0426 | 0.0404 | 0.0382 | 0.0364 | 0.0384 | 0.041 |

The court shoe alone does not clear any failing row. Cause, from the trace (five.step beat 9.20, her trailing right
foot at the full 25 deg heel room in both): bare the release lifts that ankle 0.0525 m (0.0710 to 0.1235), shod only
0.0319 (0.1218 to 0.1537). In the sandal the ankle already sits over the ball (ankle to ball 0.1026 m back, 0.1188
up at rest pitch -22.27), so each degree about the ball lifts it less; even a vertical foot lifts it only 0.038 m.
So no heel room in degrees can give the shod back leg the bare lift: geometry, not a missing source. The level rows
need shorter strides or more knee flex in heels. Sourced lead for content: Esenyel et al. 2003 (J Am Podiatr Med
Assoc 93(1):27-32, https://smithengineering.queensu.ca/mme/faculty/deluzio/jam/files/Esenyel.pdf), 6 cm heel, Table 1:
"Stride length (cm) 136.6 +- 8.96" low heel against "130.8 +- 7.93" high heel; text: "The use of high-heeled shoes
reduced the self-selected walking speed by 6%, from 1.3 to 1.2 m/sec, owing to a reduction in stride length from 137
to 131 cm." That is 4.2 percent shorter at 6 cm. Ballroom marks belong to ballroom-r15.

Back step in heels: the landing rule stays as sourced (Laguna 2020, ball then heel, DG-170). No source found on a
different back step in tango heels; Tango-L threads (https://mailman.mit.edu/pipermail/tango-l/2007-March/003263.html
and nearby) are opinions on ball versus heel and give nothing heel specific. The two rows left (basic8, salida.cruzada
beat 10, -0.56 deg) are the partner floor cutting the release, content spacing as body-r13 measured.
