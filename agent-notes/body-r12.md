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

### DG-117 design (research done 2026-12-05, read only; implementation waits for solver-r12's files)

Sources (all read with curl on 2026-12-05):
- No rise and fall, flexed knees throughout. Finch advancedtango.html: "Tango has virtually no rise and fall";
  "The basic position feels more grounded than in the other rhythms because knees are slightly flexed. Without
  rise and fall, the dancers will move as though they are walking in a low cave, trying not to bump their heads
  by keeping the movement level"; "When feet close, they will be offset to allow for the flexed knees".
  tangogostop: "soften the knees, and fit your four knees together like puzzle pieces"; "Because our knees are
  flexed, a Tango closing step will leave the feet a little apart, and the knees will be together, the trail knee
  tucked behind the lead knee". Dance Central tango-technique: "Tango has a lower base, has grounded look"; "No
  Rise and Fall. Very flat"; "bend knees (send knees forward, not down...)"; "The compressed legs (slightly
  flexed) tends to decrease the size of the frame, the added offset compensates for this change".
- No number. No source gives the flex angle or a hip height. A web search for a biomechanics figure found none
  for ballroom tango (jhse.es standard dance review: rise and fall only; PeerJ tango walking: more knee flexion
  in stance for leaders, no degrees in the abstract). The sink below is a drawing value.
- Thigh contact. Dance Central: "Lady's R thigh touches Man's R thigh"; "Connection is more solid in the hips in
  Tango". tangogostop: "her right hipbone tucked firmly into the pocket of his right hip", "your trail feet
  stepping well between your partner's feet". position.html: contact "from the knees on up". Every quote names
  right to right, so the allowance is that pair only.
- Strides: no source supports shorter ballroom strides. Dance Central says the opposite: "Longer strides: extend
  and stretch the leg; include the hip for longer strides". Rejected; the bob is handled by the sink.

Why my reverted attempt failed: the sink was added after the solver, in PoseDetail grounding. Flexed knees came
forward, the pair floor (0.06 m) bound, and the shared pitch fraction collapsed (12 degrees in 0.01 beat). Moving
the sink into the solver puts it under the clearance checks from the start, and the right-to-right allowance
removes the binding pair that real dancers keep in contact.

Change 1, solver (CouplePoseSolver.swift, solver-r12's file):
- `StyleAction` gains `public var standingSink: Double` (default 0), and `.ballroomTango` sets
  `standingSink: 0.02`, with a doc comment quoting Finch and Dance Central and saying 0.02 is unsourced.
- `CouplePoseSolver.tallest`: replace both uses of `d.pelvisHeight` with `stand = d.pelvisHeight - action.standingSink`,
  i.e. `max(stand - 0.3, softMin(stand, ankle.y + sqrt(...), width: heightEase))`, so the hips are capped lower
  and every reach low under 0.95 m sits nearer the cap (walks F lows 0.90 to 0.91 against a 0.93 cap instead of
  0.95). On the solver's 0.45 / 0.43 leg a 2 cm sink is about 20 degrees of knee flex if the leg is straight at
  0.95; measure the real angle first, then pick the sink (1.5 to 2.5 cm) that keeps flex between 10 and 25
  degrees.
- Tests that would falsify it (new, `BallroomStanceTests` in Tests/Motion):
  a. `ballroomKneesStayFlexed`: every ballroom pause frame has its pelvis at `pelvisHeight - standingSink` within
     2 mm, and both knees flexed at least 8 degrees more than the same frame of the Argentine pause. Falsify:
     standingSink 0 fails (flex difference 0).
  b. `argentineStandsTall`: tango, milonga and vals pauses keep `pelvisHeight` within 1 mm. Falsify: apply the
     sink to every style and it fails.
  c. `ballroomTangoHoldsItsLevel` (FeetMotionTests, path-r12): re-measure, then pin each row at the new value plus
     5 mm and set walks F against walks L within 2 cm. Falsify: standingSink 0 puts walks F back at 0.043 and the
     pin fails.

Change 2, right thigh contact allowance (LegClearanceTests and the clearance helpers, solver-r12's tests; the
grounding half is PoseDetail, mine):
- One shared rule in the package, `LegContact.allowed(leaderBone:followerBone:style:) -> Double`: 0.045 m for
  leader right thigh against follower right thigh when the style is ballroom tango, 0.06 m for every other pair
  and every other style. 0.045 is unsourced: about two thigh radii pressed in (0.06 is "legs pressed together"
  for knees, LegClearanceTests line 117). It needs a render check by main before it ships.
- LegClearanceTests: `closest` returns the worst margin `distance - allowed(pair)` with its pair;
  `partnersLegsNeverMeet` expects margin >= 0. ClearanceMarginTests use the same margin.
- PoseDetail (mine): `legClearance` becomes `legMargin(l, f, style)` over the same bone pairs;
  `grounded(leader:...)` takes `style` and keeps `margin >= min(0, flat margin)` instead of
  `clearance >= min(0.06, flat clearance)`. `PracticeSequence`-level callers pass the step's style.
- Tests that would falsify it:
  d. `allowanceIsRightThighToRightThighOnly` (unit): the table gives 0.045 only for that pair in ballroom tango and
     0.06 for the other 15 pairs and for the Argentine styles. Falsify: return 0.045 for every pair and it fails.
  e. `ballroomLegsUseOnlyTheirAllowance` (integration): across ballroom frames every pair other than right thigh to
     right thigh stays at 0.06 m or more, and the right pair goes under 0.06 in at least one frame (the allowance
     is used, so the test measures something). Falsify: blanket 0.045 allows other pairs under 0.06; no allowance
     at all makes the "used" count 0. Both fail.
  f. `pairGroundingKeepsTheContactPair` (PoseDetail): two fixed poses with right thighs 0.05 m apart and pitched
     feet keep their full pitch in ballroom (fraction 1) and scale in Argentine. Falsify: the old global 0.06 floor
     scales the ballroom pair too and fails.
  g. `ballroomGroundingNeverJumps` (existing, path-r12): must stay under 4 degrees per 0.01 beat; this is the test
     my first attempt failed, so it is the gate for both changes together.

Order: change 2 first (alone it changes nothing visible, the gates prove the allowance is safe), then change 1
with the level re-pinned. Expected outcome: walks F near walks L (target 2 cm, DG-117). If the sink alone cannot
reach that without knees through the partner at 0.045, the remaining gap is reach on long strides, and the honest
close is to pin it as a known limit.

### DG-117 design addendum: couple distance and strides (main's second brief, 2026-12-05)

Extra sources (quoted in agent-notes/distance-research.md and in the comments above `OX, D` and `WALK` in
scripts/content/author_steps_ballroom.py; Dance Central reread today):
- Distance: "the pelvis, thighs, arms, and hands of male and female partners remain in contact" (Yoshida et al.
  2022, https://frontiersin.org/articles/10.3389/fspor.2022.941042/full); "their knees and thighs are touching"
  (Hilton, rounddancing.net guest/hilton/tango.html); "The man has the woman well between his knees" (Blackford,
  guest/blackford/dancingtango.html); "Lady's R thigh touches Man's R thigh", "Lady's RF and Man's RF are on the
  same track, toe to toe" (Dance Central). Derived contact distance between pelvis centres on this rig: about
  0.248 m (ANSUR waist depths, distance-research.md); the content uses D 0.32 m.
- Strides: "tango is danced more compact and small and reduces the stride -- no big steps" (Blackford). No number.
  WALK is already 0.30 m (0.31 of the leader's leg). Dance Central's "Longer strides: extend and stretch the leg"
  is about how to take a longer stride, not a rule; Blackford is the only source on size, and it supports shorter.
- "from the waist to the knees" (Sears): not on any Sears page I read (tangogostop, frame, position). position.html
  has contact "from the knees on up"; I cite that instead. Unconfirmed as worded.

Change 3, closer ballroom couple (content, content-r12's file; I send main the exact edit):
- scripts/content/author_steps_ballroom.py: `OX, D = 0.06, 0.32` becomes `OX, D = 0.06, 0.29`, then regenerate the
  ballroom steps with the script. Update the D comment: the 0.06 m rule binds no longer for right thigh to right
  thigh (Change 2); measured 2026-12-04, D 0.30 brought the legs to 0.046 m (promenade link) and 0.047 m (rock
  turn close), D 0.28 to 0.027 and 0.031 m.
- First, measure which bone pair binds in those two frames. If it is right thigh to right thigh, Change 2 covers it
  and D can go to 0.28 to 0.29. If it is another pair (the promenade link likely binds his right leg on her left),
  D stops where that pair keeps 0.06, and the remaining gap is recorded. The allowance stays right to right in the
  closed hold, as main specified; promenade gets no allowance.
- Tests that would falsify it:
  h. `ballroomHoldIsTheBallroomFrame` (HumanRigTests, mine): raise the "knuckles at her spine" pin from 50 of 256
     to the new measurement less 10 percent. Falsify: D back to 0.32 drops the count to 69 and fails.
  i. A content test in the ballroom step tests (content-r12's): every ballroom closed-hold start pose has pelvis
     centres within 0.29 + 0.01 m. Falsify: D 0.32 fails it.
  j. `partnersLegsNeverMeet` with Change 2's per-pair floors passes for every ballroom step (the gate).

Change 4, shorter ballroom strides (content-r12's file; only if Change 1 and 3 leave walks F more than 2 cm over
walks L):
- `WALK = 0.30` becomes `WALK = 0.27`, comment citing Blackford ("reduces the stride -- no big steps"), 0.28 of
  the leader's leg, unsourced as a number. The five step and rock turn strides derive from WALK where the script
  uses it; any that do not stay as they are.
- Tests that would falsify it:
  k. `ballroomTangoHoldsItsLevel` walks F pinned at its new value plus 5 mm. Falsify: WALK 0.30 back, and the row
     rises over the pin.
  l. The existing stride bounds in the ballroom step tests: keep the lower bound under 0.27 so a stride that is too
     short still fails.

Order overall: 2 (allowance), 1 (sink), 3 (distance), measuring after each; 4 only if needed. Changes 3 and 4 go
to main as exact edits for content-r12, since step content comes from scripts/content only.

### DG-117 change 2 shipped: right thigh contact allowance

`PoseDetail.clearanceFloor(leader:follower:style:)`: 0.045 m (`ballroomThighContact`, UNSOURCED, flagged in the
comment and for DG-154's on-screen checks) for leader right thigh to follower right thigh in ballroom tango, 0.06 m
for every other pair and style. `legMargin` measures each pair against its floor; `grounded(leader:...)` takes
`style` (nil keeps the old behaviour) and keeps `margin >= min(0, flat margin)`. The app passes
`sequence.style` (CoupleView, human and mannequin paths). FeetMotionTests, FootAngleTests, PoseDetailPauseTests
and PoseDetailFootTests pass `seq.style`; PoseDetailFootTests' promise check is now per-pair margin.
LegClearanceTests: `tightest(_:_:style:)`, `partnersLegsNeverMeet` expects margin >= 0, new
`allowanceIsRightThighToRightThighOnly` and `ballroomOnlyTheRightThighsComeCloser`.

Measured on a fresh export of 7ee6440: nothing visible changes yet (the solver is unchanged): right thighs at least
0.0615 m, under 0.06 in 0 of 1488 ballroom frames; other pairs at least 0.0600 m. Falsified: general floor 0.045
in the export: the table test fails (64 issues) and the integration test fails (leader right shin to follower
right thigh 0.0450 m, ballroom.tango.open.reverse.turn beat 5.75); restored, both pass.

Gates (fresh export of 7ee6440 plus my files): DanceGuruKit 282 of 283, 1 failed, 0 skipped: the failure is
OwnFeetClearanceTests.freeFootPassesBesideTheStandingFoot, "Known issue was not recorded: milonga.baldosa leader
2". CORRECTED: the export was taken before 80bf647 dropped that row, so it was stale; main's gate of HEAD
304c5cf (with 3c95a4a) passes 283 of 283, 0 skipped, 89 known.
DanceGuruTests passed (xcodebuild exit 0, slot body-r12).

### DG-117 change 1 (standing sink): measured in the export, NOT shippable as designed

Export only (DerivedData/body-r12-export2, solver not handed over). `StyleAction.standingSink` lowers `tallest()`;
on its own it changes nothing, because `PoseDetail.grounded` raises the hips back to `standingHeight`. So the
grounding's `standing:` target also drops by the sink (scaled to each dancer's legs) for ballroom tango.

Measured with both edits (ballroom.tango.pause, both partners; Argentine pause unchanged at pelvis 0.9477 m, knees
15.8 to 18.2 degrees from straight, so the brief's "10 to 25 degrees" cannot separate the styles):

| sink | pause pelvis | pause knees | worst pelvis travel (walks F, walks L, five.step F) | legs under floor | grounding pitch jump |
|---|---|---|---|---|---|
| 0 (HEAD) | 0.948 | 16 to 18 | 0.043, 0.034, 0.062 | none | 3.2 deg (gate 4) |
| 0.010 | 0.940 | 21.7 to 22.7 | 0.033, 0.025, 0.052 | ORT 0.056, rock.turn 0.049, side.step 0.057 | 7.5 to 10.8 |
| 0.015 | 0.935 | 24.7 to 25.7 | 0.028, 0.022, 0.047 | five.step 0.053, ORT 0.050, rock.turn 0.038, side.step 0.038 | 10.9 to 12.8 |
| 0.020 | 0.930 | 27.5 to 28.5 | 0.024, 0.020, 0.042 | five.step 0.037, ORT 0.046, rock.turn 0.020, side.step 0.021 | 13.6 to 15.6 |

The clashes are thigh to thigh across sides (leader left to follower right, leader right to follower left) and
shin to thigh: bent knees come forward into the partner, so the right thigh allowance does not cover them
(checked: widening it to every thigh pair leaves the same three steps failing on shin to thigh pairs). The
pitch jumps come from the lowered grounding target. No sink in 1 to 2 cm passes partnersLegsNeverMeet or
ballroomGroundingNeverJumps, and none brings walks F within 2 cm of walks L's level gate. Reported to main;
nothing applied to the tree. Change 3 (D 0.32 to 0.29) would bring the couple closer and make the clashes worse,
so it waits on this.

### DG-117 option (a), capping the grounding lift: diagnosed, no route inside my files

Main ruled option (a). Probe on a fresh export of 304c5cf (mannequin, walks follower, every 1/16 beat):
the low points are 0.911 m at beat 2.6 and 0.921 at 4.2 (standing 0.950). At both, she walks back, the body has
travelled back over the new standing foot during the staccato wait (`footStarts` 0.2, sourced: "delay the movement
of the non-supporting foot"), and the front foot is still on its mark 0.30 m ahead, on a toe release. Grounding
cannot lift her: the front foot's toe room is the toe release itself (15, DG-150; 25 changed every range under
1 mm, motion-r9) and her standing foot rightly gets no heel room. A faster heel release fade (0.06 to 0.02 m)
changes no row and breaks the 4 degree jump gate (4.9, 5.0).

So the level can only flatten by lowering the top, not raising the bottom. A cap on the grounding lift per stride
is a sink applied where the figure dips: the walks need about 2.5 cm and rock turn and side step about 3.5, more
than the 2 cm sink that already put their legs at 0.020 m. Option (a) as a cap therefore fails the same gates.
Routes left, none mine: shorter strides (change 4: WALK 0.27 in an export makes author_steps_ballroom.py fail,
"ballroom.tango.walks leader 1: no beside then across route", so content must adapt foot_routes), or more
offset between the partners so flexed knees clear (content's OX), then a sink.

### Ballroom pelvis rate 0.1177 (five step leader m3): geometric, no edit

SolverPelvisRateTests reads `solver.pose` (no grounding), so PoseDetail plays no part. Fresh export of 304c5cf,
seed 4 leader, five step placed at beat 24, movement 3 (one beat quick), every 0.01 beat: the trailing right leg
is at full stretch 0.30 m behind (right hip 0.867, pelvis 0.892). When the staccato foot sets off at t 0.2 (beat
27.2) the reach limited height turns from falling (-0.19 m per beat) to rising (+0.50 by 27.35). The worst second
difference, 0.1177 at 27.32, falls 0.12 beat after the foot sets off, not at the set off itself, so it is the
curvature of sqrt(reach^2 - d^2) near full reach as the foot closes in, not a corner. The standing cap's softMin is
not involved (0.89 is far under 0.95). Smoothing it would need a slower foot in a sourced staccato window or a
time filter the stateless solver does not have. Recommendation: leave it; the 0.12 bound already sits 2 percent
over the measurement, so there is nothing to tighten.

### DG-81 traspie partial weight (uncommitted until main lands the CouplePoseSolverTests edit)

`CouplePoseSolver.bodyKeys` (BodyPath.swift) puts a traspie touch's key `traspieShare` 0.5 of the way from the
standing foot to the touching foot. Source, curl read 2026-12-05: https://fredosaurus.com/?p=53 "Traspie steps
are done with quick partial weight rebounds (rebotes)", "Give that touch maybe 50% weight, then a rebound
(rebote)"; tanguito (research-argentine.md [TG1]) "partially transfer your weight", "Don't transfer your weight
fully". Follower's equal share unsourced. `isTraspieTouch` finds milonga.traspie 0, milonga.traspie.back 0,
milonga.traspie.box 1 and tango.traspie 1, both roles; no content change. TraspieWeightTests falsified twice in
the export (share 1: 8 issues; detection off: 7 issues). Gate: fresh export of 304c5cf plus both files plus the
CouplePoseSolverTests skip for touches (sent to main): 285 of 285, 0 skipped.

### DG-140, DG-141: sources searched 2026-12-05, nothing sets a number

Searched: tango walking biomechanics (PeerJ "Energetics and physiological aspects of Tango dance walking in the
role of leader", https://peerj.com/reviewer-match/130281: 17 dancers, knee flexion greater through stance, cost
about 50 percent higher, no ankle or heel angles in the abstract; the page body did not load by curl); Laguna
2021 thesis "Biomechanical analysis and metric interpretation of walking in tango dance"
(https://ria.ua.pt/handle/10773/36682, PDF fails TLS 60 in the sandbox, unread); Latin dancers' walking
(https://www.ncbi.nlm.nih.gov/pmc/articles/PMC10604096/, ankle rotation, not tango, unread in full); gait
teaching material on terminal stance heel rise (no primary figure for the foot floor angle at contralateral
contact). None gives a heel release, toe release, room fade timing or a per frame pitch bound. Nothing changed;
-25 heel room, 15 toe room, roomFadeBeats 0.5 and the 4 degree jump bound stay unsourced. Worth reading if the
sandbox ever reaches them: the Laguna thesis and Stepputat's 2025 tango book (knee angle and ankle distance).

### Laguna 2021 read (web-fetch saved the PDF): no foot angles

"Biomechanical analysis and metric interpretation of 'walking' in tango dance", European Review of Artistic
Studies 2020 vol 11 n 4 (https://doi.org/10.37334/eras.v11i4.249). Qualitative and metric only: in the backward
step "foot supports are reversed (phalanges-metatarsal-plantar-heel)" (p. 9, toe first, as backLead already
draws), tango steps 60 to 72 per minute against 105 to 120 in the street, tango step "approximately 20% greater"
than a street step (p. 10). No heel rise, toe angle, fade timing or pitch rate. DG-140 and DG-141 unchanged.

### DG-38, DG-68 skirt

`Skirt` (Motion/Skirt.swift): 12 rings by 36, waist 0.10 m over the pelvis joint to 0.08 m below the bind pose
knee, radius 0.15 to 0.30, rings level, centre easing from over the pelvis to between the legs; each vertex marches
out from its ring centre (0.02 m steps, then six halvings) until 0.012 m clear of every thigh and shin. Leg radii
are MEASURED from the bundled follower mesh in bind pose (HumanFigureTests.skirtCapsulesHoldHerLegs): farthest
vertex per tenth, thigh 0.132 to 0.075, shin 0.089 to 0.113 (calf behind the bone). Slit dresses (slit, open back,
black velvet) leave out the faces from ring 2 down between 0.25 pi and 1.10 pi (her front right), so
FigureRenderTests' cut checks still hold: dress-check right thigh bare 0.522 (gate 0.5, thin), slit and open back
right thigh cloth 0.334, black velvet 0.091, classic 0.993. HumanFigure: `skirt` entity, double sided PBR in the
dress colour, rebuilt from the posed joints on every `apply` once a dress is worn, hidden for none.
Falsified: no march, package neverCutsTheLegs -0.085 m into the left thigh (giro.left 4.1); thigh profile 0.12 at
the top, app skirtCapsulesHoldHerLegs fails; no rebuild on apply, app followerWearsASkirt fails. A smaller hem
cannot cut the legs (the march pushes it out); it fails hemHangsLevelBelowTheKnees instead.
Gates on a fresh export of 7bb566e plus the four files: kit 288 of 288, 0 skipped; app DanceGuruTests 282 passed.
Not covered: the skirt against HIS legs (close and ballroom holds bring his thigh against hers), and the look.
Renders: dress-60.png and basic8-side.png read as a flared knee length skirt; a ledge shows where the skirt's
waist ring meets the painted bodice.

### DG-169 skirt clears his legs too

`Skirt(_:partner:length:)`: after clearing her legs, a vertex inside one of his legs steps in toward her ring
centre (0.01 m, then six halvings) until 0.012 m clear of him, never into her legs; where no point on its line
clears both (the bodies meet), it stays against her and counts in `pinned`. `Skirt.Legs` carries the role, and the
leader's leg radii are measured from his mesh the same way (HumanFigureTests.skirtCapsulesHoldHerLegs, now for
both roles): thigh 0.127 to 0.091, shin 0.091 to 0.113. The scene wires `follower.partner = leader`; he is posed
before her each frame. Package clearsHisLegsWhereThereIsRoom (close embrace, tango walk, giro, ballroom walks,
promenade, ORT, 1084 frames): every vertex inside him is caught between the bodies, 32366 of 468288 (6.9 percent).
Falsified: without his legs, a vertex 0.128 m inside his leg with room (giro.left 3.15); app sceneSkirtClearsTheLeader
(24 frames, 466 inside, all caught) fails with the scene wiring removed. Gates on a fresh export of 6de7ee1: kit
289 of 289, 0 skipped; app 283 passed. Look still Sahil's (DG-154): where his leg presses, the cloth dents in.

### DG-170 back steps land on the ball, then lower the heel

No code change needed. PoseDetail already leads a back step with backLead -15 in both styles, and Laguna 2020
(ERAS 11(4) p. 9, doi 10.37334/eras.v11i4.249) gives "phalanges-metatarsal-plantar-heel" for the backward step.
New PoseDetailFootTests.backStepsLandOnTheBallThenLowerTheHeel checks it as drawn (human rigs, grounded with the
partner) on every bundled back step of 0.15 m or more that takes weight: 139 steps in all 4 styles. Each lands at
least 5 degrees heel up (shallowest -6.7, tango.cruzada follower beat 4, where grounding eases it), PoseDetail.at
asks for flat within the half beat after, and the drawn heel comes at least two thirds of the way down.
Found: drawn, four ballroom back steps keep 1.3 to 4.6 degrees of heel up after landing (back.corte leader beat 2,
ORT leader beat 4, ORT follower beats 0 and 2). That is ballroom heel room (DG-117) lifting a standing heel where
the leg falls short of the level: with heelRoom set to 0 in the export all four come flat. Left as is, since
heel room is the ruled fix for the level; the test allows it explicitly.
Falsified in the export: backLead 0 fails (lands at 0.0 on ballroom back.corte, five.step, ORT and more);
flattenBeats 5 fails (asked and drawn stay 14.6 off flat). Gate on a fresh export of 419f9da plus the test:
kit 290 of 290, 0 skipped.

### DG-69 raised heel: design sent to main, waiting for approval

Heights: sandal 7.5 cm (Tango-L 2007 thread, 7.5 to 8.5 cm, "most wear an 8cm heel",
https://mailman.mit.edu/pipermail/tango-l/2007-October/005372.html; tangonaut 7 to 8 cm), court 6.4 cm (2.5 inch,
https://www.capezio.com/pages/shop-ballroom-shoe-heel-height-guide). With FootShape defaults (0.19 m heel to
ball, 1 cm sole, both to be measured on her mesh first) the shod rest pitch is 20 and 16.5 degrees heel up, ankle
0.125 and 0.118 m. Plan: FootShape heel and sole, grounded rolls from the shod rest, refit by shod ankle height,
ball joint bend for flat toes, procedural heel block per foot. Risks: ballroom heel room has about 8 degrees left
(DG-117 level), OwnFeetClearance margin 0.001 m.

### DG-69 steps 1 and 2: foot measured, FootShape heel (default 0)

Her mesh foot (HumanFigureTests.footShapeFitsTheMesh): heel back 0.055, ball forward 0.138, toes 0.207 from the
ankle, bind pose sole 2 to 7 mm below 0; his 0.054, 0.142, 0.216. FootShape defaults 0.05 and 0.14 hold within
1 cm. FootShape gains heel and sole (default 0, unchanged math): restPitch = -asin((heel - sole) / 0.19),
contacts (heel tip under the bare heel, sole under the ball), standHeight. roll pivots on those; grounding's
standing height and "down" use standHeight. Sandal 7.5 cm with 1 cm sole (unsourced): rest -20.0 degrees, ankle
0.125 m. FootShapeHeelTests: bare unchanged, stands on both points, pivot fixed and nothing below the floor
from -40 to +25, grounded shod walk, giro and ballroom walks lowest point 0.0 with 232 flat stands. Falsified:
contacts at pitch 0 (standHeight test fails), roll about bare points (pivot moves up to 0.043 m), heelBack
default 0.03 (app foot fit fails). Gates on a fresh export of HEAD: kit 299 of 299, 0 skipped; app 284 run,
only skeletonLandsOnThePose red (sanguchito hand miss 0.032, red at HEAD before this, reported to main).

### DG-69 step 3: rigs in shoes, refit by stand height (heel 0 by default, no change)

HumanRig gains heel and sole (default 0), foot, standHeight and wearing(heel:sole:); sandalHeel 0.075 and
courtHeel 0.064 cited, shoeSole 0.01 unsourced. refit lifts the ankles to standHeight. Test
refitStandsTheAnklesInTheShoes (falsified: refit by bare ankleHeight leaves the shod ankle and pelvis where the
bare ones are). Kit 301 of 301, 0 skipped.

Probe with her in heels everywhere (HumanRig.follower wearing the shoe, every test's legs on rig.foot, the own
feet volume pitched by the rest pitch), full kit, 10 failures either shoe:
- ballroomTangoHoldsItsLevel: five.step follower pelvis range 0.077 sandal, 0.074 court, pinned 0.062. WORSE.
- partnersLegsNeverMeet: ocho.cortado 0.055 / 0.056 m (floor 0.06), leader left shin to follower left shin.
- ClearanceMarginTests (content-r12's): ocho.cortado below its 0.0612 pin; basic8 and salida.cruzada 0.0645 /
  0.0657, giro.left 0.0714 / 0.0711, sanguchito 0.0684 / 0.0692 under the 0.072 margin.
- OwnFeetClearance (solver-r12's): five.step follower 0.001 / 0.002 m into the standing foot.
- HumanRigTests: a forearm through the partner (backArmsWrapRoundThePartner), his left elbow not 5 cm above the
  Argentine hold (ballroomHoldIsTheBallroomFrame), refitKeepsFeetOnTheirMarks (test lift uses ankleHeight).
- PoseDetailFootTests back steps: basic8 and salida.cruzada follower beat 10 land at -2.1 / -2.9 (reach cap),
  ORT follower 5.3 off flat.
Not shod by default; sent to main per the guardrail.

### DG-163 arms with the outside swivel (measured in an export, nothing on master: embrace held for main's bisect)

Swivel JSON copied from DerivedData/content-r12-export. Reproduced: joined hands 0.008 m out (gate 0.06) at
beat 14.90; follower left forearm 0.442 of his chest ellipse at 14.19 (3 frames); leader right 0.911 at 12.06.
- Joined hands: geometric, not the pull. Exact nearest point in reach of both arms gives the same 0.008. The cramp
  sits in movement 10 (and 9): her torso 25 against his -20, a 45 degree V, where movements 11 to 13 hold 110
  (a 130 degree V); shoulders 0.62 m apart. With her torso 70 in movements 9 and 10, out 0.068, passes. Content.
- Follower left forearm in promenade: her pole points along her own left, into him. Prototype clearElbow
  (DerivedData/body-r12-pole-HumanRig.swift): keep a back arm's pole where its elbow and forearm clear 0.96 of
  the partner's chest ellipse, else turn it in tenths toward the side of the partner the hand rests on, down
  0.4. Follower: 0 inside, worst 0.975 (crosswalk, unchanged). No other kit failure from it.
- Leader right at 12.06 (outside partner, her pelvis 0.237 m to his right, his shoulder in front of her chest):
  arm nearly straight (shoulder to hand 0.45 of 0.49), no pole clears (best 0.915). Needs the back hand to slide
  toward her left side, or a smaller outside offset.

### DG-173 kit reach gate from the skeleton's shoulders

A 1 cm gate on the existing kit reach checks would not have caught 2ceb14a: with HumanRetarget.shoulders (the
estimate) every arm misses by 0.000 there. The app's miss (her left hand 0.521 m from her real shoulder against
0.490 of reach, sanguchito beat 4.0, open embrace, hand on his arm) comes from the real shoulders: the estimate
sat 6.8 cm right and 4 cm back of hers. New HumanRig.Spine (both models' bind pose spine, measured) and
HumanRetarget.skeletonShoulders, the app's forward kinematics in the package: app test
packageSpineMatchesTheSkeleton holds it to 2 mm, measured 1.8 micrometres over 424 poses a role; falsified by
moving her pinned shoulders 1 cm (fails). Kit armsReachTheirTargetsFromTheSkeletonsShoulders: embrace(sequence:)
from skeleton shoulders, every step every 0.05 beat, 38052 arms, 1 cm. Falsified with 2ceb14a's sanguchito:
fails, her left hand up to 0.034 m short at beats 3.6 to 4.05 (the app said 0.032). On HEAD one known row:
tango.sacada her left hand up to 5.9 cm short from beat 3.55 (DEFER(DG-174), ID asked of main). Kit 303 of 303,
0 skipped; app 285 passed.
Switching HumanRetarget.shoulders itself to the skeleton (tried in an export) fails 11 kit tests: the embrace's
drawing tests were tuned on the estimate, so they do not measure what the app draws. Not done; reported.

### DG-163 clearElbow on master

embrace now wraps `held` and turns each back arm's pole (his right, her left) about the shoulder to hand line,
least angle first in 10 degree steps, until the elbow and forearm stay outside 0.96 of the partner's chest
ellipse (`chestDepth`). Not in the open embrace: her hand is placed on his upper arm from his elbow, and
moving his elbow took her hand 5.4 cm off his arm (openEmbraceFollowerHandOnUpperArm on ballroom.tango.walks).
The blend toward a side pole of the prototype cleared only 42 of the fixture's 75; the turn about the arm line
clears every one any pole can.
Kit backElbowsGoRoundThePartner: the close embrace lesson stance with each partner turned in place -150 to 150
by 5, 244 arms; 75 go through the partner on the hold's own poles; 0 with embrace's where some pole (searched
every 5 degrees) clears; 22 where none does, a known issue (the hand itself has to slide round, option (a)).
Falsified: clearElbow returning the held pole fails it with 53 rows. Kit 304 of 304, 0 skipped; app 285.
The 22 rows: her left arm with the leader turned -40 to -85 and her turned 140 to 150 or -150; his right arm
with himself turned 115 to 150.

### DG-163 option (a), the hand slide: measured, not landed

Prototype (DerivedData/body-r12-slide-HumanRig.swift and -HumanRigTests.swift): where no pole clears, slide the
hand round the partner's back toward the arm's shoulder, 3 degrees at a time about her middle, up to 60, same
radius and height, within reach. On the fixture it clears all 22 rows no pole could (0 still through).
It breaks ballroomHoldIsTheBallroomFrame: knuckles at her spine in 39 or 40 of 256 against the floor of 50 (70
before). Reason, measured with ProbeSlideTests on the swivel export: in ballroom style his right arm already
sits at 0.940 of her chest ellipse at rest in every ballroom figure. In walks 1.0 to 5.2 it goes to 0.707, in
five.step to 0.666, side.step to 0.731, ORT 1.2 to 0.626, swivel 4.1 to 5.4 to 0.725 and 11.7 to 12.1 to 0.814,
back.corte 3.5 to 0.869. backArmsWrapRoundThePartner never sees this, because it calls embrace without the
ballroom style. So the ballroom hold puts his forearm through her chest in the app on HEAD, by the ellipse.
Open question for main: is the ellipse too big for her in the ballroom hold (rest 0.94), or must the hand
slide off her spine in those frames? Bounding through by the hand's own depth still left the hold at 40.

### DG-96 ORT lady outside: ballroomHoldIsTheBallroomFrame measured

Export: HEAD plus content-r12's ballroom.tango.open.reverse.turn.outside.json. Probe (ProbeOrtTests in
body-r12-export22): at beats 3.0 to 4.1 her pelvis is 0.17 to 0.34 m to his right and 0.30 to 0.38 ahead, her
torso square to his (relative yaw -170 to -180), his torso held at 90. His right shoulder then sits 0.03 to
0.14 m to HER right of her spine, so her left blade is out of reach (hand to shoulder 0.479 = 0.97 of reach).
onBack searches blade+step and blade-step alternately, and the first reachable point is on her right side:
the knuckles go 0.17 to 0.20 m past her spine (the 9 failures). The in-line ORT has his shoulder 0.13 to 0.30
on her left of her spine, so it never crosses.
Turning her torso alone (probe, -60 to +60 degrees): about 10 to 20 degrees one way flips the slide to her left
side (-0.18 to -0.20), the other way needs 50 to 60 to come back under 0.06.
Candidate fix in my files (DerivedData/body-r12-spine-HumanRig.swift): onBack slides only on the hand's own
side of the spine. With it the ORT outside knuckles are -0.18 to -0.20 (none past), atSpine 75, and HEAD's kit
is 305 of 305. Not landed: a fixture on HEAD (ballroom pause, her moved 0 to 0.4 m to his right, turned -20 to
20) still finds knuckles 0.08 to 0.14 past her spine with it, by the DG-28 pull toward his shoulder once the
slide reaches the seam, so I have no honest falsifying test on HEAD yet.
Left with the rule, on the ORT outside export: his left hand 0.005 to 0.041 m below his shoulder at beats 3.6
to 4.1 (all her torso turns), the joined hands cramped (-0.005 m out), her left hand up to 4.2 cm short of
its target from the skeleton shoulders at beats 3.35 to 3.8. Those follow from her standing square 0.34 m to
his right; a source for the ballroom outside partner frame (CBMP, torsos turned) would settle the content.

### DG-177 chest ellipse measured on the meshes, ballroom style in the back arm test

Bind pose torso sections (arms left out) over chestDepth's band, 35 cm below the shoulder line to 5 cm above:
follower widest 0.154 either side, back at most 0.079 m behind the hip joints' middle, front 0.192 ahead (her
chest); leader 0.220, 0.127, 0.161. The shared round guess was 0.17 by 0.11 centred on the hip middle: 3 cm
too deep behind her back, so a hand resting on her back counted as inside. HumanRig.Chest per rig, pinned by
the app's packageChestMatchesTheMesh to 2 mm (falsified: her forward moved 1 cm fails it). onBack and
chestDepth use it. The ellipse spans the extents, so diagonal points (the shoulder blades) stand out to 1.26
(her) and 1.30 (him) of it: it is a bound on width and depth, not a hull.
Tests that measured "her back" from the hip middle now measure from her chest middle (openEmbrace blade,
open figures, hands on the back); hands on the blade went from 2996 to 3111 of 3136, off the side 0.
In the ballroom hold her left hand is placed under his upper arm from his elbow, so after his elbow is
cleared it is placed again (underHisArm); clearing moved it to 0.044 of his upper arm otherwise.
backArmsWrapRoundThePartner now draws ballroom figures in the ballroom hold. On the old ellipse it fails (105
frames inside, worst 0.753 walks). On the measured one: 39 of his right arm and 1 of hers inside 0.95, none
under 0.910; those are a known issue for DG-176, and anything deeper than 0.9 fails. Ballroom hold: knuckles
at her spine in 196 of 256 (was 70). Fixture no-pole rows 27 (were 22), retagged DG-176.
Kit 305 of 305, 0 skipped; app 286.

### DG-96 spine rule with the frozen outside ORT

onBack slides his hand round only on its own side of her spine. Falsifier: OutsideReverseTurnHoldTests holds
content-r12's handoff ballroom.tango.open.reverse.turn.outside.json as a string fixture (not bundled). Without
the rule, on the measured chests (f20a76d), his knuckles are 0.112 to 0.167 m past her spine at beats 3.35 to
4.13, 4 of 32 frames (the 9 main counted were across several checks on the old ellipse); with it, 0. Kit 306
of 306, 0 skipped; app 286. Left under DG-96: his left hand below his shoulder, the cramped joined hands, her
4.2 cm reach miss, for a sourced outside partner frame.

### DG-176 the back hand slides round

embrace's back arms go through slideRound: the pole cleared first; where no pole keeps the elbow and forearm
out of the chest (backThrough 0.95, the test's bound, not from a source), the hand slides round the chest's
middle toward the arm's own shoulder, 3 degrees at a time up to 60, same height and distance, within reach;
the pole is cleared again at each step. In the ballroom hold her hand is then placed under his arm again.
backArmsWrapRoundThePartner: 0 inside (40 before, the DG-176 known issue removed). Fixture
backArmsGoRoundThePartner: 25 hands slid round, 0 still through, 5 slid as far as her reach allows and still
through (her left arm, the leader turned -50 to -70 in place: 8.6 to 9.6 cm round, 0.66 to 0.90 of his
ellipse), a known issue under DG-176. Ballroom hold knuckles at her spine 194 of 256; hands on the blade 3110
of 3136, off the side 1. Falsified: slide switched off fails both tests (39 real frames, 25 fixture rows).
Kit 306 of 306, 0 skipped; app 286.

### DG-175 measured after b09e3fd: what changes with the skeleton's shoulders everywhere

Export with HumanRetarget.shoulders returning skeletonShoulders (both rigs have a spine): kit 306, 5 fail
(11 on 92b2237's base):
- SacadaFamilyTests.holdStaysOutBeyondHisShoulder (content-r12's): joined hands 0.023 m out in tango.parada
  beat 4.19 and 0.049 in tango.sacada beat 3.10, against 0.06.
- joinedHandsMeetPalmToPalm: the same parada frame, 0.023 against 0.06. The joined hold is placed from the
  estimated left shoulder; his real one sits further out, so "out beyond it" shrinks.
- embraceReachesFromTheGivenShoulders: back hand 0.052 short against 0.05, tango.ochos.back beat 3.61.
- backArmsWrapRoundThePartner: 1 frame, his right forearm 0.941 at tango.sacada beat 5.81.
- leanCarriesTheShouldersForward: the real shoulders rise a little as she leans (the clavicle sits behind the
  spine), where the estimate dropped them; the forward part passes.
Not changed in the tree.

Correction to the cause of the two joined hold failures above: the probe export already placed the hold from
the skeleton's shoulders, so "placed from the estimate" is not it. Measured at the cramped frames: the real
shoulders across the open side sit 4 to 12 cm further apart than the estimate (her real right shoulder up to
10.6 cm off it; tango.parada beat 4.19: 0.618 m real against 0.500 estimated), so keeping both wrists within
holdReach pulls the hold in further. Least out beyond his left shoulder, by holdReach: 0.90 gives 0.023
(parada 4.19), 0.95 gives 0.046, 0.97 gives 0.056; content-r12's sacada passes from 0.95 (0.073), parada
fails at every one. No reach fraction under 1 keeps the parada hold 6 cm out with the real shoulders; it
needs the partners nearer in that frame, or a ruling on the 0.06 floor. Not changed in the tree.

## Handover, round 12 close (2026-12-05)

Landed this round, in order: 6de7ee1, 419f9da, d76cc5c, 3c5df46, fa52c17, 92b2237, f20a76d (DG-177 chest
refit), f1a5299 (spine rule, DG-96, frozen outside ORT fixture), b09e3fd (DG-176 hand slide); notes 036c95d,
9df7111. Nothing uncommitted. The slot is not held.

DG-175 state, ruling (iii): the switch of HumanRetarget.shoulders to skeletonShoulders waits. The 0.06 floor
stays. Nothing else landed for DG-175: every remaining change only matters after the switch.
Probe (export28, shoulders returning the skeleton's, on b09e3fd): kit 306, 5 fail.
- holdStaysOutBeyondHisShoulder (content-r12's) and joinedHandsMeetPalmToPalm: real open side shoulders 4 to
  12 cm further apart than the estimate (parada beat 4.19: 0.618 against 0.500). Least out by holdReach:
  0.90 gives 0.023, 0.95 gives 0.046, 0.97 gives 0.056. Needs content first: partners nearer in tango.parada
  beats 3.5 to 4.2 and tango.ochos.forward 3.6 to 4.1 (main writing it into DG-175).
- embraceReachesFromTheGivenShoulders: back hand 0.052 short against 0.05, tango.ochos.back beat 3.61.
- backArmsWrapRoundThePartner: his right forearm 0.941, tango.sacada beat 5.81.
- leanCarriesTheShouldersForward: real shoulders rise as she leans (joint behind the spine). Main approved a
  rewrite asserting the skeleton's lean (forward by the lean, height within 1 cm), falsified with no lean, its
  comment saying why the height assertion changed.
Planned order next round, one green commit each: content brings the partners nearer; then switch
shoulders() to the skeleton together with the lean test rewrite; then the back hand reach (ochos.back) and
the sacada forearm through slideRound or reach; then the drawing tests that still call the estimate.
Open under DG-176: 5 fixture rows where her hand slides to the end of her reach and stays 0.66 to 0.90 in.
Open under DG-96 (needs a sourced outside frame): his left hand below his shoulder, the cramped joined hands,
her 4.2 cm reach miss.
