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
