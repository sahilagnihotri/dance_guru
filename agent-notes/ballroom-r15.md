## ballroom-r15 2026-12-08

### DG-184: ballroom in-line marks (T8, T10) and the in-line pass route

Start: HEAD 767594c. author_steps_ballroom.py reproduces HEAD's ballroom JSON byte for byte (export DerivedData/ballroom-r15-0).

Probe set up (export DerivedData/ballroom-r15-1 = HEAD + solver-r14-t8-marks.diff + solver-r14-inline-route.diff, a BR_OVR
override hook in the export's generator, an OWN-ROW print in the export's own feet test; filtered kit run 60 s). Baseline
reproduced solver-r14's numbers: ORT legs 0.034 at beat 1.35, back.corte 0.041 at 3.35, promenade leader level 0.082,
side.step leader level 0.071, grounding pitch 4.67 deg (seed 7 beat 32.53).

Her ORT step 1 across her own line by 0.04 (F1_CROSS, his stays on the line): ORT legs back to 0.066 at beat 1.20
(his left shin to her left shin as his left lands beside her standing left), the same 9 own feet rows still clear
(ORT F1 by 0.004). Geometry: with his left 0.232 forward it lands 0.06 to his left of her left (x 0.06 against 0.12,
y 0.232 against 0.255), side by side; her left then has to travel round his left to her step 2 mark.

Measured (filtered kit: partner legs, own feet, margins, level, grounding):
- His ORT step 1 at 0.30 (0.365 ankle to ankle) with her across 0.04: worse. Legs 0.058 at beat 1.55 (right shins),
  ORT leader level 0.033 against its 0.014 pin, grounding pitch 22 deg. Rejected.
- Route alone on HEAD's marks: clears back.corte L2 and side.step L3 only, and brings back.corte legs to 0.041
  (beat 3.35), side.step leader level 0.071 (pin 0.037) and side.step under its margin plus 0.01 (0.073).
- The ORT 0.066 at beats 0.75 to 1.20 is static: both standing, his left ankle 0.06 across and 0.03 behind her
  standing left ankle (shins converge at the ankles). Her step 1 cross does not move it; only his step 1 length
  does (0.21 or 0.30+ would give 0.075, the first breaks T8, the second breaks his level pin).
- back.corte 0.041 trace: his left starts in line 0.21 ahead of his right, 0.08 from her standing left; the
  route's knot beside his toe takes it sideways to his right (the end mark is on his right after the 3/8 turn),
  straight across in front of her left ankle (0.05 m at beat 3.35).
- Sources read: de Boer ORT chart, lady "1 RF back in CBMP, Com to turn L" and "2 LF to side & slightly fwd, 3/8
  between 1-2, body turns less" (http://dance.djurredeboer.nl/standard/tango/open_reverse_turn.html). de Boer
  progressive link: man "1 LF fwd in CBMP", lady "1 RF back in CBMP", "2 LF to side & slightly back, R knee veering
  inward" (http://dance.djurredeboer.nl/standard/tango/progressive_link.html), no length. Sears: "The man steps
  forward left a bit wide toward her right elbow and with a little contra action, giving her his right side
  (woman back R). Then he closes right to left" (https://rounddancing.net/dance/articles/onefigure/tanpromlink.html),
  no length. No source found that gives a number for either link step or for her foot relative to his.
- The route's side branches (start or end in line, side from the other mark) are what break back.corte (0.041):
  with them off (T6's own branch only, plus the beyond knots) back.corte is 0.079 and 8 rows clear. The 0.06
  beyond knot is what clears side.step L3 and breaks its level (0.071, pin 0.037) and its margin plus 0.01
  (0.073): with beyond [0, 0.03] side.step is back to HEAD (0.092, level 0.033) and 7 rows clear: ORT L0, F0, F1,
  promenade L0, L1, F0, F1. back.corte L2 and side.step L3 stay held.
- Promenade level: placing link 2 from where link 1 actually lands (de Boer progressive_link.html note 2: "step 2
  ... moves against LOD in relation to the placement of the LF") instead of from the 0.13 point: promenade leader
  level 0.082 to 0.034 (pin 0.042), grounding jump 4.67 to 3.17 deg (the seed 7 jump was the promenade's). The
  walks are unchanged (their link 1 is 0.13, so the same point). Promenade legs 0.066 at beat 0.75, the same static
  pinch as the ORT (his left lands beside her standing left): under the 0.072 margin, needs a DG-143 exemption.
- ORT follower level 0.050 against its 0.042 pin (route-only on HEAD marks 0.037): her pelvis bottoms 0.887 at beat
  2.40 (late step 2 into step 3), from 0.937.

### Candidate (working tree, not landed: waits for main's exemption ruling)

- Solver: besideRouteBeyond [0, 0.03] in besideRouteKnots (solver-r14's knot loop, without its two side branches).
- Content: STEP1 0.232/0.232 (T8), her step 1 across 0.04 (STEP1_FCROSS), F2_OFFSET (-0.06, 0.0), LINK1_FROM_CLOSED
  (0, 0.232), link 2 placed from where link 1 lands (LINK2_FROM removed). Only ORT and promenade JSON change.
- Tests: 7 rows out of OwnFeetClearanceTests.throughToday (53 to 46); ORT off ClearanceMarginTests.tight, ORT and
  promenade into exempt at 0.0660 (pending ruling).
- Full kit on a clean HEAD (767594c plus later commits at export time) export with these files: 327 of 327 passed,
  0 skipped, 103 known issues.
- Falsified: besideRouteBeyond [0] fails 6 rows (ORT L0 0.017, F0 0.032; promenade L0 0.017, L1 0.021, F0 0.020,
  F1 0.026 m into the standing foot); her cross 0 fails ORT F1 (0.032 m into it at beat 1.48). Without the
  exemption everyFigureClearsTheMarginOrIsExempt fails on both figures at 0.0660 (seen in every probe).

### Main's rulings (2026-12-08) and the ORT landing

- ORT exemption at 0.0660 granted (static pinch, beats 0.75 to 1.20). Promenade held until the dancecentral page is checked.
- ORT only, on a clean export of HEAD d58be84 plus my files: kit 327 of 327 passed, 0 skipped, 107 known, 50 own feet
  rows held (ORT L0, F0, F1 out). The promenade JSON is byte for byte HEAD's.
- Verified dancecentral progressive link (https://www.dancecentral.info/ballroom/international-style/tango/progressive-link),
  read 2026-12-08, verbatim: leader "Q: LF forward in CBMP ... This first step is a very small step, very strong CBMP
  feel, very tight, using inside L knee next to outside of Lady's L knee, mini contra check"; follower "RF strong CBMP
  (underneath body, crossing in the back more to give Man room to step, otherwise Lady's R leg blocks Man's L leg)" and
  "RF follows where center moves. R toe in, outside edge first, small step. (Some coach says big step, depending on
  partnership.)"; also "RF is one floor board off to R, giving it room for Man and Lady to step through in the middle".
  So link step 1 is a named small step, and T8's own rule for small steps applies (leave the line sideways, not lengthen).
  Closed promenade page, verbatim: "The feeling is that | Lady is | dancing at Man's right edge."
- Landed 873c3e9 (ORT only). Gate: kit 327 of 327 on a clean export of 1f1a3b5 plus the change, 0 skipped, 70 known;
  app unit suite 329, exit 0; 50 own feet rows held.
- Promenade after the dancecentral check: link 1 stays a small step (HEAD's (0, 0.13)); the T8 lengthening is
  dropped for the link. Short link probes on HEAD plus 873c3e9 (filtered kit): across 0.04 m at 0.13 ahead, legs 0.106,
  level 0.034, all gates pass, but no row clears (L0 -0.028, L1 -0.041, F0 -0.035, F1 -0.024, deeper than HEAD's
  0.021/0.029/0.031/0.024); across 0.08: legs 0.104, rows -0.035/-0.037/-0.034/-0.026. A small CBMP step from closed
  feet is a forward cross of the standing foot; the beside route refuses crosses and the T7 cross route is for back
  crosses only. Promenade L0, L1, F0, F1 stay held; no exemption needed (HEAD's legs stand).
  What would unblock them: a forward cross route round the standing toe (the T7 heel route mirrored), sourced from
  Moore's "skim to beside the supporting foot, then lift slightly and place" (T9). DEFER(DG-190)
- back.corte L2 and side.step L3 stay held: the side branches gave back.corte 0.041 (shins, hard 0.06); the 0.06
  beyond knot gave side.step leader level 0.071 (pin 0.037) and legs 0.073 (under margin plus 0.01).

### DG-69 heels rows (queued by main), 2026-12-08

Exports: ballroom-r15-h1 (HEAD 1e4b582 plus content-r13-probe/shod.patch), ballroom-r15-h2 (same, bare).
- Shod follower level lows (human, every sample): five.step 0.909 at beat 9.20 (range 0.075), rock.turn 9.98 (0.065),
  side.step 11.98 (0.066), ORT 2.40 (0.061), back.corte 3.24 (0.025); highs 0.984 with the feet closed at the start.
- Solver ballroom pelvis cap 1.5 cm lower (probe): every level range unchanged to the mm, partner legs 0.030 to 0.047
  on five ballroom figures. Rejected. The level is set by the refit and grounding, not the solver cap or the marks
  (with heels-r15's finding that FIVE_BACK shorter changes nothing). Not reachable from my files.
- ORT shod legs after 873c3e9: 0.057 at beat 1.60, his right shin to her right thigh (bare 0.066 static pinch).
  L2_OFFSET (-0.03, -0.04): shod legs 0.065 but his level 0.018 shod and 0.019 bare (pin 0.014); (-0.03, 0.0): bare
  legs 0.064 at 1.60, level 0.019. Her cross 0.03: shod legs 0.054 at 1.30 and ORT F0 0.016 into the foot. None lands.
  DEFER(DG-69)
- five.step F1 shod (0.002 into the foot at beat 1.60): FIVE_VIA[1] follower (-0.17, 0.12) clears it, 0.004 shod at
  1.62 and 0.005 bare at 1.01; five.step legs 0.083 shod, 0.085 bare. Falsified by the shod run at (-0.14, 0.12): 0.002
  into the foot.
- ORT shod legs, bounded try on HEAD b2e9feb (exports ballroom-r15-h1 shod, h2 bare), F2_OFFSET (side, ahead), shod:
  (-0.09, 0.0) legs 0.049 at 1.60; (-0.03, 0.0) 0.057 at 1.30 (left shins); (-0.06, -0.03) 0.050 at 1.60;
  (-0.06, 0.03) 0.062 at 1.60 but her shod level 0.067, and (-0.06, 0.04) bare was 0.050 against the 0.045 bare
  limit. His level stays 0.012 throughout. Landed value (-0.06, 0.0): shod 0.057. No offset gives 0.06 shod with her
  bare level inside its pin. Her step 2 timing is not a content knob here (Q, staccato action). Held under DG-69.
- DG-190 prototype (export ballroom-r15-7, HEAD b2e9feb): `frontCrossRoute`, T7's crossRoute mirrored ahead of the
  standing toe (knots at collectGap, y = footAhead + footGap + footBack + crossBehind), for staccato feet (span < 1)
  whose marks lie on two sides of a still standing foot.
  - Any back to front pair (guard max y > 0): 29 routes taken; regresses back.corte L3 and ORT L3, L5 (new rows),
    his ORT level 0.066 against 0.014, ORT legs 0.005 at 4.40. Rejected.
  - Through steps only (one mark behind the heel, one past the toe): 11 routes, all walks and promenade follower 3
    and 5 (0.26 behind to 0.21 ahead). Both get worse than their pins (gap 0.029), so the run fails.
  - Promenade L0, L1, F0, F1 never reach it: their marks are not on two sides of the standing foot, so they take the
    beside route and stay at 0.021, 0.029, 0.031, 0.024 into the foot. A forward cross route does not reach them.
    Their fault is elsewhere (the promenade turn or the link marks), not a missing cross. Held. DEFER(DG-190)
- DG-69 ocho.cortado F0 shod own feet (bounded try, exports ballroom-r15-c1 shod, c2 bare, HEAD 355b6b0).
  Bare 0.004 clear at beat 0.70, shod 0.004 into at 0.71. At 0.71 her standing right has pivoted to 135 while her
  free left is still at yaw 167 (32 deg behind, the plain lerp of its own marks), 0.078 m from the standing ankle. No
  BesideRoute is taken: today's 2D way already keeps exactly footGap (0.0460), so besideRoute returns at its first
  guard, and restedPivot is never reached. The 22 deg shod rest pitch on both feet costs the 8 mm.
  - restedPivot without its collectedThroughPivot guard: F0 unchanged; giro.left F0, ochos.back/forward F0,
    vals.ochos.back F0 come in 0.006 to 0.018 into. Rejected.
  - Collect knot 0.01 wider for a pivot over 22.5: F0 unchanged (no route). Rejected.
  - Route trigger footGap + 0.01 for a standing pivot over 22.5 deg: F0 clears to 0.033 shod; media.luna F5 and
    sacada F5 shod rows clear too; but media.luna legs 0.037 (margin) and vals.turn legs 0.004 (pin 0.0644).
    Capped at 50 deg: same two regressions. Also gated on the free foot lagging the pivot by over 20 deg at the
    closest point: media.luna legs back, F0 0.033, but vals.turn legs 0.004 remain (small 45 deg moves, lag 23.8
    and 35.7, whose routes cost the legs). Lag 34.1 for cortado F0 sits inside that band, so no threshold
    separates them without fitting. Held; not landed.
- DG-69 ORT shod legs from the hold side (export ballroom-r15-h1 shod, torso hooks ORT_L2_TORSO, ORT_F2_TORSO):
  her step 2 torso 290 to 305, and his 90 to 100 with hers 280, leave the legs at 0.0567 at beat 1.60 to the
  0.0001 (JSON checked: the torsos took). The torso does not drive the hips there: the solver sets the hips from
  the feet with the standing foot's share following the weight, so her right thigh at 1.60 moves only with her
  feet (F2_OFFSET, already probed) or with that solver hip rule, which every figure shares. The hold's own frame
  (OX 0.06, D 0.32) is global, and step 2's L2_OFFSET and F2_OFFSET were the per figure hold shift. Held.

## Final summary (round 15, ballroom-r15, 2026-12-08)
- Landed: 873c3e9 (DG-184 ORT: T8 walk, besideRouteBeyond 0.03, her step 1 cross 0.04, F2_OFFSET, exemption
  0.0660, three own feet rows out); bb34970 (DG-69 five.step F1 in heels via FIVE_VIA).
- Promenade: link stays short (dancecentral "very small step"), no exemption, L0 L1 F0 F1 held under DG-184; the
  forward cross route (DG-190) was tried and rejected, the rows never reach it.
- Held under DG-69: ORT shod legs 0.0567 (F2_OFFSET and torso probes failed); ocho.cortado F0 shod (route
  trigger works for it but costs vals.turn legs); ballroom follower levels shod.
- Held under DG-184: back.corte L2, side.step L3.
- No edits in the tree, no slots held. Probe exports remain in DerivedData/ballroom-r15-*.
