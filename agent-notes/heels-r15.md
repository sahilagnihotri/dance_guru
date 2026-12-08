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

## 2026-12-08: step 2b, does a body or shoe change clear any row? (main's question)

Argentine partner legs as LegClearanceTests measures them (refit only, no foot pitch, so heel pitch and toe contact
do not enter), worst over the figure every 0.05 beat; his heel L, her heel F (probe Probe/HeelsProbe2.swift, export
heels-r15-1):

| figure | bare | L 0.025 F 0 | L 0 F 0.075 | F 0.050 | F 0.060 | F 0.064 | F 0.075 | F 0.085 | F 0.075 no extra knee bend | F 0.075 bend x2 |
|---|---|---|---|---|---|---|---|---|---|---|
| giro.left | 0.0629 | 0.0618 | 0.0473 | 0.0531 | 0.0497 | 0.0486 | 0.0457 | 0.0436 | 0.0599 | 0.0318 |
| giro.right | 0.0675 | 0.0695 | 0.0483 | 0.0579 | 0.0548 | 0.0536 | 0.0502 | 0.0476 | 0.0628 | 0.0379 |
| ocho.cortado | 0.0609 | 0.0581 | 0.0547 | 0.0610 | 0.0597 | 0.0591 | 0.0576 | 0.0564 | 0.0592 | 0.0554 |
| basic8, salida.cruzada | 0.0736 | 0.0757 | 0.0592 | 0.0664 | 0.0642 | 0.0633 | 0.0609 | 0.0590 | 0.0681 | 0.0531 |

His heel barely matters; hers does, and so does the sourced knee bend (Titchenal, 3.41 deg in the sandal): it
moves her knee about 1.3 cm out of the hip to ankle line, toward him in these frames. At these near straight legs
the bend costs 1 to 1.4 cm of shin clearance while giving back only 1 to 7 mm of height. That is why the giros got
worse shod: bare their worst pair is thighs at 6.35, shod it is his right shin against her left shin at 7.30.

Full kits, every gate:
- heels-r15-3, her heel 0.05 (Regina's lowest tango heel, R6), knee bend by source: 12 failing issues. Clear:
  ocho.cortado legs (0.0610), five.step F1, ballroom side.step and rock.turn levels. Still failing: giro.left 0.0531,
  giro.right 0.0579, basic8 and salida.cruzada 0.0664 and back steps -3.82 (need -5), own feet cortado F0 0.002,
  sacada F1 0.003, sacada F5 0.007, levels five.step 0.070, ORT 0.054, back.corte 0.022.
- heels-r15-4, sandal 0.075, knee bend off: 20 failing issues. Legs better (giro.left 0.0599, giro.right 0.0628,
  cortado 0.0592, basic8 0.0681), but none reaches its gate, and the level gets worse on every ballroom row
  (five.step 0.079, side.step 0.070, rock.turn 0.069, ORT 0.062, promenade 0.043, back.corte 0.028); the ORT back step
  goes back to 5.28 deg off flat (the d68c5e6 fix needs the bend). Own feet rows unchanged (the bend moves no foot).

Conclusion: no single sourced body or shoe value clears any of the giro, basic8 or salida rows. A lower heel helps
everything a little, but choosing 5 cm because it passes would be fitting the gate. The bend helps the level and
hurts the legs; dropping it is unsourced (R6 has 3.41 from Titchenal, Weitkunat's standing +2.4 at 9 cm is the
only other figure) and still does not clear. Heel pitch and toe contact do not enter the Argentine leg gate at all.

## 2026-12-08: spacing prototype for basic8, salida.cruzada, ocho.cortado (routed by main)

Generator check: author_steps.py on HEAD bb664df reproduces every bundled JSON byte for byte.
Variant probe (Probe/SpacingProbe.swift in heels-r15-c reads generated JSON from DerivedData/heels-r15-var; legs as
LegClearanceTests, refit only; her back steps drawn as backStepsLandOnTheBall takes them), worst legs, bare / shod:

| variant | basic8 | salida.cruzada | ocho.cortado | basic8 back step beat 10 shod |
|---|---|---|---|---|
| HEAD | 0.0736 / 0.0609 (12.00) | 0.0736 / 0.0609 | 0.0609 / 0.0576 | -0.56 |
| cross 0.67 to 0.69 | 0.0823 / 0.0710 (6.25, his R thigh, her R shin) | 0.0865 / 0.0739 | | -13.40 |
| cross 0.69, B8_OUT3 0.13 | 0.0865 / 0.0739 | 0.0865 / 0.0739 | | -13.40 |
| cross 0.69, her count 3 left 0.37 | 0.0865 / 0.0739 | 0.0865 / 0.0739 | | -13.40 |
| cortado her ocho left y 0.05 to 0.07 | | | 0.0770 / 0.0749 | |
| cortado her ocho left x -0.10 to -0.12 | | | 0.0731 / 0.0646 | |

Rejected: cross out to -0.56 (shod 0.0662, back -3.06), his count 6 left -0.40 (0.0679, -3.66), B8_OUT3 0.13
(breaks Basic8ReboteTests: one track 0.12 +-0.005 and feet 0.04 apart). Count 6 stride 0.28 (0.0710 at 6.25).

Candidate (DerivedData/heels-r15-spacing.patch, against author_steps.py at bb664df):
- basic8 and salida.cruzada: her cruzada (count 5) at y 0.69, 0.01 m in front of her right (was 0.67, 0.03);
- basic8 and both baldosas: her count 3 back step lands at y 0.37 (was 0.35); baldosaIsASixStepBoxWithoutTheCross
  needs counts 1 to 3 the basic eight's, so the baldosas take it too;
- ocho.cortado: her forward ocho left at y 0.07 (was 0.05);
- notes and comments updated (cross 0.01 in front; count 3 back step a little longer than his; why).
Regenerated JSON: tango.basic8, salida.cruzada, ocho.cortado, baldosa, milonga.baldosa.

Gates:
- bare (export heels-r15-k, HEAD bb664df + patch): kit 327 passed, 0 skipped, 110 known issues. Legs basic8 0.086,
  salida 0.086, cortado 0.077, both baldosas 0.101.
- shod (heels-r15-ks, same + shod overlay): 13 failing issues, none in these figures: basic8 0.074, salida 0.074,
  cortado 0.075 (out of the margin list), baldosas 0.084; backStepsLandOnTheBall passes (130 checked, shallowest
  cruzada -6.9); everyFigureClearsTheMargin passes. Left shod: giro.left 0.0457, giro.right 0.0502 (luna-r15), own
  feet five.step F1, cortado F0 0.004 at 0.71, sacada F1, F5, ballroom levels (5 rows, unchanged).
- ocho.cortado now clears 0.072 bare and shod, so its DG-143 exemption pin (0.0612) is stale and can go with the
  landing (ClearanceMarginTests, not my file).

Ballroom stride lead (Esenyel 2003, verified from the PDF: 6 cm heel, "Stride length (cm) 136.6 +- 8.96" against
"130.8 +- 7.93", text "reduced the self-selected walking speed by 6%, from 1.3 to 1.2 m/sec, owing to a reduction in
stride length from 137 to 131 cm"): WALK 0.30 to 0.287 (4.2 percent) fails the generator itself, "ballroom.tango.walks
leader 1: no beside then across route" (under the 0.295 in-line CBMP minimum, T8). FIVE_BACK 0.30 to 0.287 alone leaves
every follower level row unchanged to 0.1 mm (five.step sandal 0.0749). So the shorter stride is no route for the
level rows within T8; the low points are not set by the back stride length.

## 2026-12-08: ocho.cortado F0 own feet in heels (main: mine, content first)

Row: follower movement 0 (her left forward ocho step, standing right pivoting 180 to 135), shod only, 0.004 m into
the standing foot at beat 0.66 to 0.71, sole 0.008 m up; bare it clears.
- Marks (on the spacing candidate, shod export): her left mark y 0.05 to 0.07 (the candidate) gives 0.004 at 0.71;
  x -0.10 to -0.12 gives 0.005 at 0.73 and also puts her left forearm inside his chest ellipse (0.880 at beat 2.06),
  so it is rejected. The collision is early in the step, near the shared start, so the landing mark barely moves it.
- foot_routes.py cannot route it: lane() refuses a standing foot that turns more than 22.5 deg (here 45), with or
  without explicit points ("tango.ocho.cortado follower 0: no beside then across route").
So no content route clears it; it needs the solver (collect beside a pivoting standing foot in heels), which is
ballroom-r15's. No solver diff from me.

## 2026-12-08: spacing landed (basic8, salida.cruzada, baldosas, ocho.cortado), cortado pin removed

On 581ecfb (luna's media luna). Generator reproduced 581ecfb byte for byte before the change. Same patch as the
prototype (DerivedData/heels-r15-spacing.patch); ClearanceMarginTests: tango.ocho.cortado leaves `exempt` (0.0612),
doc line says why.
- Bare (export heels-r15-L): kit 328 passed, 0 skipped, 65 known issues. Legs basic8 and salida 0.086, cortado
  0.077, baldosas 0.101.
- Shod (heels-r15-Ls, same + shod overlay): 17 failing issues, none in these figures: basic8 and salida 0.074,
  cortado 0.075, baldosas 0.084; backStepsLandOnTheBall passes (127 checked); everyFigureClearsTheMargin passes.
  Other shod rows: giro.left 0.0457, giro.right 0.0502 (luna), ORT 0.0567 at 1.60 his right shin, her right thigh
  (pin 0.066, new since 873c3e9) and ballroomOnlyTheRightThighsComeCloser, own feet five.step F1, media.luna F5
  0.004 (new since 581ecfb), cortado F0 0.004 at 0.71, sacada F1 0.006, F5 0.010, ballroom levels (5 rows).
- Falsified (heels-r15-h, 581ecfb content + shod overlay): backStepsLandOnTheBall fails basic8 and salida beat 10 at
  -0.564, everyFigureClearsTheMargin fails "tango.basic8 0.0609", "tango.salida.cruzada 0.0609", and cortado is
  0.0576 against its pin. With the patch all three pass.
- ocho.cortado F0 shod re-measured on 581ecfb: still 0.004 at 0.71 (restedPivot covers the giro family only).

## 2026-12-08: bounded probe, what sets her pelvis at the shod wide landings (main)

Probe Probe/WideProbe.swift in export heels-r15-p (HEAD 4c32c0c). Her pelvis at each low, as refit gives it and as
drawn (grounded with the partner), barefoot, court 0.064 and sandal 0.075 (his heel 0.025 in both shod rows).
"top" is the standing level (PoseDetail.standingHeight). "no room" zeroes the heel and toe room; "room x2" doubles
the heel room (-50 instead of -25); "no bend" refits with no Titchenal knee bend. Reach is hip to ankle over the leg.

| row, beat | shoe | top | refit | drawn | no room | room x2 | no bend | trailing pitch | reach drawn L / R |
|---|---|---|---|---|---|---|---|---|---|
| five.step 9.20 | bare | 0.9370 | 0.8090 | 0.8755 | 0.8090 | 0.9141 | 0.8755 | R -25 | 0.957 / 0.999 |
| | sandal | 0.9835 | 0.8514 | 0.9090 | 0.8514 | 0.9230 | 0.9096 | R -25 | 0.938 / 0.999 |
| rock.turn 9.98 | bare | 0.9370 | 0.8453 | 0.8942 | 0.8453 | 0.9033 | 0.8942 | L -25 | 0.999 / 0.976 |
| | sandal | 0.9835 | 0.8886 | 0.9192 | 0.8886 | 0.9192 | 0.9188 | L -22 | 0.999 / 0.947 |
| side.step 11.98 | bare | 0.9370 | 0.8446 | 0.8935 | 0.8446 | 0.9026 | 0.8935 | L -25 | 0.999 / 0.975 |
| | sandal | 0.9835 | 0.8879 | 0.9185 | 0.8879 | 0.9185 | 0.9181 | L -22 | 0.999 / 0.946 |
| ORT 2.40 | bare | 0.9370 | 0.8670 | 0.8980 | 0.8670 | 0.8997 | 0.8980 | R -25 | 0.977 / 0.999 |
| | sandal | 0.9835 | 0.9118 | 0.9235 | 0.9118 | 0.9235 | 0.9236 | R -12 | 0.948 / 0.999 |
| back.corte 3.24 | bare | 0.9370 | 0.8634 | 0.9194 | 0.8634 | 0.9370 | 0.9194 | R -25 | 0.991 / 0.999 |
| | sandal | 0.9835 | 0.9077 | 0.9592 | 0.9077 | 0.9657 | 0.9594 | R -25 | 0.986 / 0.999 |

(Court sits between: five.step drawn 0.9057, 0.0722 below its top.)

What sets it:
- Leg length against the stance sets the refit drop, the same barefoot and shod: five.step top minus refit 0.128
  bare, 0.132 sandal; rock.turn 0.092 and 0.095. The trailing leg is at full reach (0.999) in every row.
- The knee bend is not it: dropping it moves the drawn pelvis 0.6 mm at most.
- The heel room is it. It wins back 0.0665 barefoot at five.step but 0.0576 in the sandal; rock.turn 0.049 against
  0.031, side.step 0.049 against 0.031, ORT 0.031 against 0.012, back.corte 0.056 against 0.052. In rock.turn,
  side.step and ORT the sandal release already sits at its geometric best (it stops at -22 or -12 of the -25
  allowed, and doubling the room changes nothing), because the sandal ankle is already over the ball. Only five.step
  and back.corte would gain from more room (to 0.9230 and 0.9657), and the 25 deg is itself unsourced.
- So the shod excess is the sandal's foot geometry on a fully reached trailing leg. The refit's only levers are a
  narrower stance (content; T8 floors the in-line steps), a lower standing level for the whole style (a ballroom
  knee-flex standing height: the sources say "hips forward and knees flexed", Finch, with no number, and it would move
  the barefoot pins too) or more unsourced heel room (helps two rows of five).
No sourced lever found. The rows stay held under DG-69.

## 2026-12-08: research, pelvis or centre of mass vertical excursion in heels (main, bounded)

Question: does a gait source measure vertical excursion of the pelvis or centre of mass in high heels against flat
shoes, with numbers a shod level pin could rest on?

- Esenyel et al. 2003 (PDF read, https://smithengineering.queensu.ca/mme/faculty/deluzio/jam/files/Esenyel.pdf):
  kinetics only. Table 1 gives stride, cadence, speed and ground reaction forces; no pelvis or CoM vertical
  excursion. Nothing usable.
- Annoni, Mapelli, Sidequersky, Zago, Sforza 2014, "The effect of high-heeled shoes on overground gait kinematics
  in young healthy women", Sport Sciences for Health (doi 10.1007/s11332-014-0191-z; title and authors confirmed via
  api.crossref.org). The only source found on this question. Its abstract, as quoted in search result snippets
  (NOT read by me: link.springer.com and springermedicine.com served a bot wall, air.unimi.it and
  re.public.polimi.it failed TLS, Europe PMC has no record, Crossref has no abstract): 13 women, high heels "minimum
  height, 70 mm"; the CoM "was 3 % lower during high-heeled walking (p < 0.05), had higher vertical displacements and
  vertical velocity modifications (p < 0.001)"; conclusion "a more anterior CoM position, a wider vertical movement
  and a slower velocity". The snippet also says the CoM was "calculated from the malleolus landmarks", which if true
  makes it a foot-level estimate, not a pelvis measure. No millimetre values were visible.
- Opila-Correia 1990 (Arch Phys Med Rehabil 71): only secondary citations found (stride and speed fall, hip and knee
  flexion rise with heel height); no vertical excursion figure seen.
- Mika 2012 and the 2017 Gait & Posture lumbar lordosis study: spine and pelvis tilt, not vertical excursion.

Result: the direction (more vertical movement in high heels) has one source whose abstract I could not read
directly, and no source gives a size. A shod pin would still be the measured value, not a sourced one. Nothing found
that sources a number; per main, the ballroom follower level rows stay held under DG-69. If main wants the Annoni
direction checked, the full text needs a library copy (Sahil).
- Follow-up on main's word (the repository records return 403 to automated fetches; not retried): Annoni 2014 on
  other indexes. Semantic Scholar (api, DOI lookup) lists it as CLOSED with the abstract "elided by the publisher";
  PubMed esearch finds no record; OpenAlex has no abstract and no repository full text (oa_status closed). So the
  abstract still could not be read first hand anywhere reachable, and the snippet quote above stays unverified.

## 2026-12-08: round 15 summary (heels-r15 stands down; heels stay off by default)

Landed:
- 412e828: FootShapeHeelTests build the bare rig explicitly (`barefoot(role)`), so they hold whether the rigs are
  shod by default or not.
- ee4d788: room for her legs in heels in basic8, salida.cruzada, both baldosas and ocho.cortado (cruzada 0.01 m in
  front of her right, count 3 back step at 0.37, cortado forward ocho 0.02 m back); the cortado DG-143 pin removed.
  Shod: basic8 and salida 0.074, cortado 0.075, baldosas 0.084, every back step on the ball. Bare kit 328 passed.
- By others, on the routed numbers: giros 9782da9 (luna-r15: shod giro.left 0.075, giro.right 0.066, both pins
  out), media.luna F5 50bc043, five.step F1 bb34970 (ballroom-r15).

Measured and closed as dead ends (no landing):
- No sourced body or shoe value clears a content row: the Titchenal knee bend moves her knee about 1.3 cm toward him
  (costs leg room, helps the level); a 5 cm heel helps everything a little but choosing it to pass is fitting.
- Ballroom levels in heels come from the heel room geometry on a fully reached trailing leg: the sandal ankle sits
  over the ball, so the release wins back less height (rock.turn, side.step and ORT already at their geometric best).
  Knee bend under 0.6 mm. Esenyel's shorter stride breaks T8 (WALK 0.287 fails the generator) and does not move the
  rows (FIVE_BACK 0.287). No source gives a size for vertical excursion in heels (Annoni 2014 closed, unread).

Held under DG-69 (shod only):
- ORT legs 0.0567 at beat 1.60, his right shin to her right thigh, against its 0.066 pin (since 873c3e9), and
  ballroomOnlyTheRightThighsComeCloser (ballroom-r15).
- Ballroom follower levels: five.step 0.075 (pin 0.062), side.step 0.065 (0.060), rock.turn 0.065 (0.059), ORT 0.060
  (0.042), back.corte 0.025 (0.017).
- Own feet: ocho.cortado F0 0.004 at 0.71 (standing foot pivots 45, beyond foot_routes' 22.5; a solver item for
  ballroom-r15 after DG-190); sacada F1 0.006 and F5 0.010 (sacada-r15).

What unblocks step 4 (heels on by default):
1. The ORT shod legs back over 0.06 and its pin, and the thigh contact test green shod (content or solver).
2. A ruling on the ballroom levels in heels: a sourced lower ballroom standing level (knees flexed, needs a number),
   a sourced larger heel room, narrower stances within T8, or main's ruling on a shod pin at the measured values.
3. The three own feet rows: a solver collect for a pivoting standing foot in heels (cortado F0), sacada F1 and F5.
4. Then: switch HumanRig.leader to leaderHeel and HumanRig.follower to the sandal (the shod overlay's HumanRig hunk,
   plus its OwnFeet rest pitch hunk), wire Outfit's shoe choice into rig.wearing in the app (court 0.064 for the
   court shoe), make the shod kit the default gate, and run the app suite. Check FootShapeHeelTests stay green both
   ways (they do since 412e828).
Recipe for any shod measurement: patch -p1 DerivedData/content-r13-probe/shod.patch into an export, delete the
FootAngleTests reject.
