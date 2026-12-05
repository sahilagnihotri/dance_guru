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

### DG-28 real shoulders into the embrace (done)

`HumanRetarget.embrace` (both entry points), `hanging`, `openEmbrace` and `joinedHands` take optional
`Shoulders` for each partner; nil keeps the rig estimate. `HumanFigure.shoulders(for:)` poses the body bones
only (the arms hang from the shoulders and do not move them) and reads `upperarm_l/_r` in the couple frame.
`CoupleScene.human` takes optional shoulder functions; `CoupleScene.update` passes the loaded figures' own.
`HandHoldTests` call `human` without them and are unchanged.

Measured (app, `skeletonLandsOnThePose`, 848 poses each way): with real shoulders but no other change the
worst hand miss was 3.0 cm (leader right hand on her back, tango.ochos.back beat 3.43, vals.ochos.back beat
5.14, 2.2 cm tango.sanguchito beat 4.0), down from 5.1 cm. Cause: even from the real shoulder her back is out of
reach after `onBack` slides 90 degrees and rides up. Fix: where `onBack` still misses, the wrist moves straight
toward the shoulder by the miss, so the embrace gives instead of the arm stopping short. A pull kept square to
her facing left 2.8 cm (not enough). After: worst hand miss 2.6e-7 m plain and 3.0e-7 m mirrored; the test
now requires every hand within 1 cm (the straight arm allowance is gone).

HumanRigTests: the leader's hand may sit up to 3.5 cm forward of her back's middle plane (measured 3.0 cm) where
the embrace gives; it does so in 15 of 3136 frames (guarded under 1 in 50). With the estimated shoulders the
worst reach miss went from 1.6 cm to 0 (leader right, ochos.back). New `embraceReachesFromTheGivenShoulders`:
shoulders moved 3 cm back and 2 cm down, joined and hanging hands reach exactly, back hands within 5 cm
(measured 4.2 cm before the give, 0.0 after for the close hold; follower left 2.5 cm in open figures, which is
the open embrace hand on his upper arm, not guarded by `onBack`), targets move up to 6.5 cm.

Falsified: (1) package, `?? shoulders(...)` replaced by the estimate in HumanRig and SequenceEmbrace:
embraceReachesFromTheGivenShoulders FAILS (targets moved 0.0, sequence moved 0.0); restored, passes.
(2) app, the test's embrace call without the real shoulders: skeletonLandsOnThePose FAILS (many hands over
1 cm); restored, passes.

Gates on the clean export of b3f3232 plus these files: DanceGuruKit 274 of 274, 0 failed, 0 skipped, 109 known
issues. DanceGuruTests on My Mac 280 of 280 in 40 suites (slot body-r12, DerivedData/body-r12-dd).

### DG-120 and DG-125 head angles by source (done, comments and one test)

Reread on 2026-12-05 with curl (the web fetch agent did not hand back): Finch head.html gives the smooth dance
frame, men "keep their head to the left, looking out over joined lead hands", ladies in CP "heads are also
turned to the left", in SCP "ladies look to the right, over joined lead hands". tangogostop: man "don't look at
her"; the Double Closed Promenade fold is "a sharp but slight rotation of the woman's head and upper body to the
left". The West and Caves PDFs still fail in the sandbox (curl TLS error 60), so their quotes stand as read on
2026-12-04. PoseDetail's header now cites Finch for the leader's head (it said no source), records the West and
Caves conflict and the research-argentine.md ruling, and lists the unsourced parts: every angle size (30, 30,
30, 40) and the 0.25 beat snap (inside the half count "&" of a tangogostop head flick). No angle changed: every
sourced side already matched, and her 40 degrees sits inside West and Caves' 1/8 turn.

New `ballroomHeadsTurnTheWayTheSourcesSay` pins the sourced sides and the 45 degree limit. Falsified in the
export: followerPromenade -50 fails it; restored, passes (6 of 6 head tests).

Rank 3 comment (FeetMotionTests, path-r12's file, sent to main): the two quotes are from different figures on
tangogostop. "bring the trail foot to the lead foot on the &-count" is the Walk (closed position); "the ball of
the trail foot about even with the instep of the lead foot" is the Promenade close.

### DG-72 ballroom closed hold (done)

Sources, read with curl 2026-12-05: rounddancing.net frame.html and position.html (smooth dance closed
position) and tangogostop.html (tango hold); quotes in the `HumanRetarget.ballroomHold` doc comment. Summary:
bodies "slightly to the right of each other", hips in contact; his right hand "on her left shoulder blade" with
"his wrist high under her shoulder", "fingers together and pointed somewhat down"; his left arm "raised and
extended out to the side", "upper arm slopes slightly down, and the forearm slopes upward", "elbows a bit lower
than his shoulders", "His left hand is above this plane"; in tango "He brings his left hand closer, bending the
left elbow a bit more" and she "tucks her left hand under his upper arm, even into his armpit".

Code: `HumanRetarget.embrace` takes `style`; ballroom tango close or V steps get `ballroomHold`. `embrace(sequence:)`
passes the playing step's style, so the app picks it up with no app change. `joinedHands` takes optional `out`
and `above`. Drawing values (unsourced): hands 0.10 m above his left shoulder, 0.22 m out (Argentine 0.28), his
right hand 0.07 m under her shoulder line at -45 degrees round her back, fingers tilted 35 degrees down, her
hand 0.2 down his upper arm on its underside.

Measured (`ballroomHoldIsTheBallroomFrame`, 8 ballroom figures, 256 frames, estimated shoulders): worst reach
miss 0.0000 m (limit 3 cm); his left hand at least 2.5 cm above his shoulder; his left elbow at most 13.3 cm
below his shoulder and at least 6.1 cm above the Argentine elbow; his right hand at most 7 cm under her shoulder
line and higher than the Argentine hand in 252 of 256 (the rest are where the Argentine hand rides up out of
reach). App `skeletonLandsOnThePose` with real shoulders: worst hand miss 3.7e-7 m plain, 2.9e-7 m mirrored.

Offset: the bundled ballroom figures start her feet 6 cm to his right (leader feet x -0.06/+0.06, hers 0.0/0.12).
The sources say "slightly to the right" and right hipbone "just inside" the partner's, which fits a small
offset; no source gives a number, so the content is left as it is. Leg clearance is unchanged by the arms
(LegClearanceTests pass, 0.06 m floor).

Falsified: the style routing disabled in the export (`if false`): both new tests FAIL (elbow 18 cm below the
shoulder, hand 15 cm under her shoulder, her hand on his back; sequence test ballroom == argentine). Restored:
both pass.

Gates on the clean export of b3f3232 plus my files: DanceGuruKit 277 of 277, 0 failed, 0 skipped, 109 known
issues; DanceGuruTests 280 of 280 (slot body-r12).

### DG-72 follow-up and DG-125 correction after main's forwarded research

Main forwarded the head and hold research helper's report; I read its tango sources myself with curl.
- Finch advancedtango.html: "The hold is more compact, with Lady slightly more to Man's right side. His right
  hand is lower on her back and further toward her spine, with fingers pointing down"; "Lead hands are joined
  just below his eye level".
- Dance Central tango-technique: "Tips of his fingers reaching slightly beyond Lady's spine. Line of forearm
  sloping slightly downwards"; "Man's Left arm is bent at 89 degrees"; her "Thumb is placed under the man's
  right bicep"; her head: "face where her left wrist is", "Do not just turn head horizontally left".
My first ballroom hold followed the general smooth frame (wrist high under her shoulder, -45 degrees). Tango
puts the hand lower and toward the spine, so: hand 0.17 m under her shoulder line at -25 degrees (knuckles 1 cm
past her spine at rest), joined hands 0.14 m above his shoulder ("just below his eye level", unsourced
conversion). Measured: worst reach miss 0; knuckles within 2 cm of her spine or past it in 69 of 256 frames.
In the rest her body is out of his reach there and the hand slides round toward her side (up to 20 cm short),
nearer her spine than the Argentine hand in 176. Finding: a compact tango hold, with his hand at her spine
throughout, needs the partners closer than the solver stands them in ballroom (same reach limit as DG-117).
Test pins 50 and 150; falsified with the old smooth frame values (0.07 m, -45 degrees): FAILS with 0 of 256 at
her spine; restored, passes.

West and Caves: the helper could not open the PDFs either, so "does not rotate her head" and "1/8 of a
rotation" are now marked as unconfirmed search snippets in PoseDetail and its head test. Finch woman'shead.html
("The body should direct where the head looks") and Dance Central lean toward the body turning; recorded as the
other reading. No angle changed.

Gates on the clean export of b3f3232 plus my files: DanceGuruKit 277 of 277, 0 failed, 0 skipped, 109 known
issues; DanceGuruTests passed (xcodebuild exit 0, slot body-r12).
