# verify-motion

## 2026-12-04 verify-motion: independent check of round 2 movement work (feet, body, pose-detail, content, sequence)

Everything was run on clean `git archive` exports under DerivedData (gitignored): `verify-motion-before`
(ab6f63e), `verify-motion-dd8` (dd8f155) and `verify-motion-after` (49b0e7e, HEAD). The audit's own scratch
test (DerivedData/movement-audit/MovementAuditScratchTests.swift.txt) was copied into each export with three
additions: a pass count using the feet test's gate (both ends more than 0.06 m from the standing ankle, 1 mm
slack), a pivot window for pivots over 30 degrees, and per style moving fraction counts. The scratch files
are deleted; the raw output is kept at DerivedData/verify-motion-{before,dd8,after}/out.txt. Mutations were
made only in a separate export (verify-motion-mut), now deleted. The live tree was not edited.

### Suite at HEAD

DanceGuruKit full suite, clean export of 49b0e7e: 230 passed, 0 failed, 0 skipped (xunit), with 11 known
issues (10 from ballroomTangoHoldsItsLevel, 1 from freeFootPassesTheCollectPointAtSpeed). That includes
LegClearanceTests (0.06 m), ClearanceMarginTests (0.072 m), every bundled figure validating and the
technique tests. Regenerating every figure with the three author scripts in an export reproduced the
committed JSON byte for byte (0 files differ).

### Audit ranks re-measured, ab6f63e then HEAD (audit method)

| Rank | Metric | ab6f63e | HEAD | Claim holds | A dancer would see it |
|---|---|---|---|---|---|
| 9 staccato | ballroom moving fraction, mean and max (n 82) | 0.742, 0.900 | 0.417, 0.500 | yes | yes: the foot waits, darts, holds |
| 7 lift | peak lift, Argentine and ballroom | 0.040, 0.040 | 0.010, 0.025 | yes | yes, mostly from the side view |
| 3 around | movements under 0.059 m (440 gated) | 65, worst 0.004 tango.parada | 0, min 0.060 | yes | yes: the foot no longer passes through the other foot in parada, giros, vals turn |
| 8 pivot | Argentine pivot over 30 degrees, 95 percent done at t (n 77) | 0.82 | 0.26 | yes | yes in ochos and giros |
| 8 ballroom | same, ballroom (n 23) | 0.82 | 0.82 | unchanged by design (deferred) | no change |
| 1 collect | slow mid step (ratio under 0.25) | 440 of 440 | 437 of 440 by the feet test | not done, as reported | no change |
| 2 level | ballroom pelvis range mean, max (14 figure roles) | 0.055, 0.098 | 0.067, 0.109 | not done, and WORSE | yes, worse |
| 6 carry | body speed under 0.02 m per beat at a boundary, ballroom | 26 of 26 | 26 of 26 | shipped motion unchanged, as reported | no change today |
| 11 CBM | ballroom torso done at t 0.25 / 0.5 | 0.204 / 0.492 | 0.204 / 0.492 | unchanged, as reported | no change |
| hands | worst reach miss | 0.016 | 0.016 | within 3 cm | |

### Finding 1 (major): rank 9 staccato made ballroom rise and fall worse

Bisected with the audit scratch on dd8f155 alone (its parent d9721b0 touches only SequenceGenerator):

| Figure, role | ab6f63e | dd8f155 | HEAD |
|---|---|---|---|
| walks leader | 0.078 | 0.109 | 0.109 |
| walks follower | 0.090 | 0.106 | 0.106 |
| promenade leader | 0.078 | 0.109 | 0.109 |
| promenade follower | 0.077 | 0.104 | 0.104 |
| back corte follower | 0.040 | 0.071 | 0.071 |
| ORT follower | 0.066 | 0.066 | 0.073 |

Pelvis height range in metres, after refit. Confirmed a second way: with the ballroom StyleAction set back to
the neutral clock in a mutation build, the feet worker's own FEET-LEVEL print gives walks leader 0.078 and
promenade leader 0.078 again. So the "before" numbers in the feet report for rank 2 (0.108) are after its
own rank 9 change, not the audit baseline. The foot held back while the body travels widens the stance and
the pelvis drops 3 cm more per walk. The source says "The body level should remain constant throughout"
(ballroomdancers.com ATA, read directly), so this is a visible move away from the source. Needs a TODO ID.

### Falsification (each in the mutation export, then restored by re-extracting HEAD and diffing: 0 differences)

Build A (one mutation per item, all at once, filter FeetMotion, BodyPathBoundary, PoseDetail,
BallroomChaining: 26 tests, failed with 106 issues including 11 known):
- rank 9: ballroom StyleAction without footStarts and footArrives. ballroomTangoFootMovesSharplyThenHolds
  failed: "fraction <= 0.5", FEET-STACCATO ballroom mean 0.749 max 0.880.
- rank 7 and 8: Argentine StyleAction() (lift 0.04, no pivotEnds). feetLiftPerStyle failed
  "argentineTop <= 0.015" (max 0.040); pivotsWhileTheFootCarriesTheWeight failed "77 pivots happen while the
  weight leaves, worst tango.parada m2 follower 0.104".
- rank 3: `around` always returns the path. freeFootGoesAroundTheStandingFoot failed "64 movements pass
  through the standing foot, worst tango.parada m0 follower 0.005".
- rank 6: `BodyPath.carries` always false. bodyCarriesFromAWalkIntoAWalk failed 6 times "ratio >= 0.5".
- rank 5: ballroom forwardLead 0. ballroomWalksLeadWithTheHeelForwardAndTheToeBack failed 5 times
  "lead >= 10".
- rank 10: follower promenade head +30. ballroomPromenadeTurnsHerHeadRightAndBack (2),
  ballroomHeadsFollowTheHold (6) and headNeverJumps (2 seeds, "turns >= 2") failed.
- DG-112: repeat exclusion off. noFigureRepeatsBackToBack failed "292 repeats".
- Side effect seen: groundedFeetStayOnTheFloorAndClearThePartner also failed under the combined mutation
  (0.0562 m at tango.sanguchito beat 10.7), so the grounding test is sensitive to the solver too.

Build B, 2889916: hips back on the early pivot clock. ClearanceMarginTests failed "tango.sanguchito: legs
0.060 m apart at beat 10.5" (0.0602 against 0.072); pivot test still 0 late; LegClearance passed. Matches
the claim.

Build C, 4b4bbf6: the four figure JSON files from 4b4bbf6^. ClearanceMarginTests failed side.step
0.06195 and sanguchito 0.06110 (ORT 0.086 passes the margin). Matches the claim.

Build D, rank 1 trial: DerivedData/rank1-FootPath.swift.txt and rank1-CouplePoseSolver.swift.txt in the
export (one test line patched to compile, footCollects 0.4). freeFootPassesTheCollectPointAtSpeed: slow 0
of 440, "Known issue was not recorded", so the known issue test does detect a fix. partnersLegsNeverMeet
failed "tango.ochos.forward: legs 0.059 m apart at beat 4.25" (0.05949); ClearanceMargin ORT 0.0636 and
sanguchito 0.0629. Matches the deferral exactly.

### Sources checked (read directly)

- rounddancing.net tangogostop: "Take the step sharply and hold it", "step, delay the movement of the
  non-supporting foot, and then quickly take that second step" are present. "passes beside", quoted in
  FeetMotionTests for rank 3 and attributed to this page, is NOT on the page. Miscited.
- ballroomdancers.com ATA: no rise and fall, level constant, feet pick up and place, heel first then flat,
  "a sharp head snap to promenade position" all present. It says nothing about the man's or the lady's
  head direction. rounddancing tangointro has no head instruction either. The pose-detail claim that these
  say "the man keeps his head left in promenade" is not on either page; the closest support is tangogostop:
  "The man might be tempted to join in, to flick his head, too, but he probably should resist." The +30 and
  -40 angles are unsourced, as pose-detail says.
- web.mit.edu 7june: "Brush through on every step", "skim the floor", foot held "against your other ankle as
  you pivot" present.
- Wikipedia CBM: "The body and the leg must move at the same time, and not one after the other." Present, and
  nothing about the body leading. The rank 11 decision is consistent with the source.
- de Boer tango index: no follows or precedes statement, as the sequence worker said. But Dance Central
  (source [I] in ballroom-research.md) lists preceding and following figures per figure; the progressive link
  page lists Closed Promenade first among following figures and says "often, link is preceded by 2 walks".
  So walks then closed promenade is supported, and more sourced chain rules are available there than the
  sequence report says.
