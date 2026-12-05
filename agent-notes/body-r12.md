# body-r12 notes

## body-r12 2026-12-05

### DG-117 ballroom tango level: measured, no change shipped

Baseline on a clean export of b3f3232 (`ballroomTangoHoldsItsLevel`, larger of mannequin and human, metres):
five.step F 0.062, side.step F 0.055, rock.turn F 0.054, five.step L 0.045, walks F 0.043, open.reverse.turn F
0.037, walks L 0.034, promenade L 0.034, rock.turn L 0.034, side.step L 0.033, promenade F 0.029, back.corte F
0.016, open.reverse.turn L 0.014, back.corte L 0.009, pause 0. The walks follower is now 1.26 times the leader,
not twice (round 9 matched her stride).

Probe (scratch test, not committed: per 0.05 beat solver and drawn pelvis, asked and shown pitches, rooms, hip
heights, hip to ankle lengths, mannequin, pair grounding). Walks follower lows:
- beat 2.60 to 2.65, drawn 0.911 (solver 0.903). Her left (front) leg is straight (hip to ankle 0.879 of 0.879)
  while that foot waits on the floor until footStarts 0.2 and then lifts low. It is asked a 15 degree toe release
  and shows it; rolling about the heel moves the ankle about 2 cm back and 1 cm up, so it buys about 1 cm. The
  leader at the same beat stands on the ball of his back foot at -25 and holds 0.937.
- beat 4.20 0.921, beat 8.20 0.940. The movement 2 stride is 0.554 m for both partners.
Toe room above 15 is ruled out by FootAngleTests (toe room at most the toe release, DG-150) and motion-r9
measured 25 against 15 changing no row by more than 1 mm.

Attempt: a level sink (ballroom tango knees flexed, Finch tangointro: "hips forward and knees flexed"). Grounding
caps both hips at standing height minus a sink and lowers them to it, knees resolved. Results (FEET-LEVEL, worst
rows):
| version | five.step F | side.step F | rock.turn F | walks F | walks L | other |
|---|---|---|---|---|---|---|
| 3 cm, clearance floor from the solver's flat legs | 0.032 | 0.025 | 0.025 | 0.019 | 0.015 | back.corte F 0.036 (pitches scaled to 0 at the floor) |
| 3 cm, sink scaled with the pitches | 0.050 | 0.046 | 0.046 | 0.033 | 0.024 | ORT L 0.025, corte L 0.017 over pins |
| 3 cm, sink shared out first, then pitches | 0.050 | 0.046 | 0.050 | 0.033 | 0.024 | corte F 0.040 |
| 2 cm, same | 0.050 | 0.046 | 0.050 | 0.028 | 0.020 | ORT L 0.017 over pin |
| 1.6 cm, same | 0.050 | 0.046 | 0.050 | 0.027 | 0.022 | every row within its pin |
| 1.2 cm, same | 0.050 | 0.046 | 0.050 | 0.031 | 0.024 | every row within its pin |
| 1.6 cm, sink fading over 3 cm of sunk clearance | 0.062 | 0.055 | 0.054 | 0.043 | 0.032 | corte F 0.023, ORT L 0.022, corte L 0.017 over pins |

The 1.6 cm version passed every pin (walks F 0.027 against L 0.022) but failed `ballroomGroundingNeverJumps`
(mannequin, seed 4 leader right, 12.0 degrees in 0.01 beat at beat 51.46). Probe at 0.005 beat: the sunk knees
come forward toward the partner (a nearly straight leg's knee moves about 4 cm forward for 1.6 cm of drop: hip to
ankle 0.871 to 0.855 of a 0.879 leg), so the 0.06 m leg floor binds where the flat legs were 0.12 to 0.19 m apart,
and the shared pitch fraction collapses from -12.1 to -3.3 to -0.1 degrees in 0.01 beat as the clearance shrinks.
Fading the sink continuously before the floor (last row) keeps the jump at 4.03 degrees (still over 4) and gives
the level back. Reverted; nothing shipped. The attempt is kept at DerivedData/body-r12-sink-attempt-*.swift.

Finding: the remaining bob has two causes outside grounding. (a) Reach: lows of 0.90 to 0.91 m where a stride's
stretched front leg is on its heel (walks F beat 2.6, rock.turn F beat 2.6) or a long pivot stride stretches a leg
(five.step F beat 8.8 to 9.3, solver pelvis 0.837 to 0.876 with the back foot already at -25). (b) The 0.06 m leg
floor (LegClearanceTests, DG-143 ruling: a render margin, real thighs touch) forbids the flexed knees a constant
level needs in the offset closed hold. Next options, each outside my paths: shorter ballroom strides or a lower
standing pelvis for ballroom in the solver (solver-r12 / content-r12), or a ruling that ballroom grounding may
bring thighs closer than 0.06 m. DG-117 stays open.
