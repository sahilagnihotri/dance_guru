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
