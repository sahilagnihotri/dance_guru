# giro2-r14 notes (round 14, 2026-12-08)

DG-181: land tango.giro.left, tango.media.luna and vals.turn with straight steps (T2 to T4) using rulings U1, U3 and U4
(agent-notes/research-r14.md, round 14 leads research). Design note: end of agent-notes/giro-r14.md.

## Probe setup (export DerivedData/giro2-r14-1, HEAD e7cf47c)

HEAD's generator regenerates every bundled step byte-identical. The export's generator takes env knobs (his free right
foot offset in his frame per kind of her step, and a side-landing turn toward him), writes variants to
DerivedData/giro2-variants/<name>/, and a probe test (Probe/ProbeGiro2Variants.swift) reads them from disk and prints
partner legs (refit, every 0.05 beat, as ClearanceMarginTests.minimum) and every own feet row that fails
(OwnFeetClearanceTests.worstDrawn, both roles). Baseline with straight steps on the three figures reproduces giro-r14:
giro.left 0.0127 at 4.15, media.luna 0.0057 at 2.30, vals.turn 0.0520 at 12.70.

## Measured: his free right foot (U3, U4), offset (right, forward) from his standing left in his frame

Legs (worst, beat, pair); new own feet rows in brackets (L = leader).
- Beside (0.08, 0), all steps: giro.left 0.0275 at 7.30; media 0.0066 at 2.35; vals 0.0430 at 3.70.
- (0.08, -0.08) all: giro.left 0.0336 at 4.25; media 0.0083 [L3 to L5 0.021]; vals 0.0644 at 3.85.
- (0.08, -0.12) all: giro.left 0.0282 at 4.30; media 0.0129 at 2.55 [L3 to L5]; vals 0.0644.
- (0.04, -0.12) all: giro.left 0.0795, but leader rows L0 to L4 (his right foot overlaps his left); media 0.0129.
- (0.0, -0.16) all: giro.left 0.1027, leader rows on every movement. Not usable.
- Forward-step beats only, (0.08, -0.12) or (0.08, -0.08): vals 0.0497 / 0.0503, giro.left 0.0127, media 0.0049.
  His foot is still travelling when her leg crosses in front of him, so the forward-only form does not work.
- Side-step landings only, (0.08, -0.12): vals 0.0644 at 3.85, no new rows; giro.left 0.0240 at 4.40.
- Side only (0.08, -0.16) or wider: giro.left 0.063 to 0.065 at 6.35, but leader L2 0.008 to 0.020 (his foot
  crosses behind his standing heel going back to the hold place).
vals.turn: from any offset 0.08 across and 0.08 to 0.16 behind, the worst moves to beat 3.85, HIS STANDING LEFT shin to
her left shin, 0.0644. His free foot cannot change that. Over 0.06, under the 0.072 margin.
media.luna: from any behind offset the worst is 0.0129 at 2.55, his standing left shin to her left shin. Held.

## Measured: U1 hips toward him at giro.left side landings (her feet turned from the step line toward him)

- Both side landings (F1, F3), 45: 0.0534 at 6.50 (thigh to thigh at F3). 30: 0.0532 at 4.15. 60 (to square): 0.0256.
- F1 only, 35 to 45, his foot at the hold: 0.0183 at 7.20 (the close). So the hips alone clear F1 but not the close.
- F1 only 45 plus his foot (0.08, -0.12) at side landings: 0.0639 at 6.35, his right thigh to her right thigh, no new
  own feet rows. The 6.35 value is flat over his foot: (0.07,-0.14) 0.0645, (0.08,-0.14) 0.0644, (0.09,-0.12) 0.0639,
  (0.10,-0.12) 0.0638, plus back or forward beats 0.0634 to 0.0639; F1 turn 40 or 50 the same 0.0639.
Chosen: HIS_COLLECT (0.08 across, 0.12 behind) at her side-step landings for giro.left and vals.turn, and
SIDE_FACE 45 at giro.left F1 only. Both under 0.072: main asked for a DG-143 exemption ruling.
