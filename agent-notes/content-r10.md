# content-r10 notes

## content-r10 2026-12-05

### DG-123 (a) five step plus closed promenade

Figure `ballroom.tango.five.step`, level advanced, Q Q Q Q S then S Q Q S (12 beats, 6 counts), ends turned 90
(a quarter left), authored by `five_step()` in scripts/content/author_steps_ballroom.py. Chart: de Boer five step
(http://dance.djurredeboer.nl/standard/tango/five_step.html, Gold), as recorded in agent-notes/content-r9.md
(66b1c06). The chart's step 5 places the free feet without weight, so the closed promenade follows inside the
same figure (a library figure must end in the closed hold); its first step takes the weight onto the placed foot.
The follower's facing on steps 2 to 4 (270) is derived from the chart: her 1/4 R on 5 must bring her to
promenade, a quarter left of his 90.

The closed promenade part of `link_and_promenade` is now `closed_promenade_steps(c, base, ...)`, turned by
`base`. The walks and closed promenade JSON regenerate byte for byte (checked with git status after the run).

Measuring method: a clean export of HEAD 05a5cbf in DerivedData/content-r10-probe (the shared tree did not build:
a sibling's uncommitted FootAngleTests.swift edit, `cannot convert value of type 'String' to expected argument
type 'Comment?'`), with a scratch probe test (not committed) that prints, per movement and role, the
OwnFeetClearanceTests worst gap and the ClearanceMarginTests minimum, over variants written as
ballroom.tango.five.step.vN.

What failed first, and what changed it (own feet gap, partner legs minimum):
- The first draft on the open reverse turn's steps 1 and 2: 13 movements under 0.045 (most 0.000 to 0.014),
  legs 0.027 m. Every CBMP step on the standing foot's line failed, the same rows the ORT, promenade and walks
  hold as DG-138 known issues.
- A CBMP step on the line lands its heel over the standing toe unless it is at least 0.295 m ankle to ankle
  (foot 0.25 m heel to toe on the test's measure, plus 0.045). With step 1 at 0.30 m on the line, own feet passed
  on step 1 but his left then lands beside her left, and her step 2 left has no way round it: legs 0.050 m at
  best (beat 1.30, his left shin to her left shin), own feet 0.000 on her step 2 when routed round.
- Step 1 0.21 m and 0.05 m beside the line (his left of it, her right of hers): step 1 own feet 0.050 both,
  legs to 0.071. Her step 2 in the fully turned closed hold still trapped (0.000).
- Her step 2 left paired with his right in a frame turned 30 degrees, not 90 (FIVE_PAIR2): she stands a little
  round to his right after step 2, and step 3 takes that on into outside partner. Legs 0.107 m.
- Via points (FIVE_VIA, collect off where listed) for the remaining crosses; the closed promenade's forward and
  across step lands 0.32 m ahead and 0.06 m across (FIVE_ACROSS) instead of 0.25 m along the line of dance, so
  his right heel is past his left toe when it crosses.

Final, on the probe: every movement and role at or over 0.045 (lowest: leader step 2 0.046, follower step 5 and
the closed promenade's step 3 0.049, step 1 both 0.050), partner legs 0.1067 m at beat 3.40 (leader right shin
to follower right shin). StepValidator issues none. The low own feet values sit close to the bound, so a change
to FootPath or the solver's move aside (path-r10, solver-r10 this round) can push them under; rerun after those land.

Departures from the chart, also in the figure's teaching notes and the script docstring:
- step 1 lands 0.05 m beside the standing foot's line, not on it (CBMP);
- after step 2 she stands a little round to his right, not square in front;
- her step 3 is outside him but not across her own body (not CBMP);
- the closed promenade's step 2 is more forward and less across than the walks figure's;
- every stride length and via point is unsourced.

Not bundled. Lead ruling (TODO.md DG-160, 2026-12-05): release 1 keeps no advanced content
(BundledStepsTests.noAdvancedContentInReleaseOne stays), so `main()` writes the five step only with `--advanced`,
for measuring (DEFER(DG-160)). The bundled JSON is unchanged: every ballroom file regenerates identical to HEAD.

The closed promenade (task item b) needed no new figure: `ballroom.tango.promenade` (beginner, PreBronze) is
already bundled; this round only turned its steps into `closed_promenade_steps` so the five step reuses them.

Full kit suite on the probe with the five step bundled and registered (2026-12-05, 263 tests, 49.5 s): beyond the
registration rows, it still fails these, so it is NOT ready to bundle even once DG-160 allows it (DG-123):
- HumanRigTests: embraceHandsReachTheirTargets and ...EveryKind (close 6, v 6, open 5 arms over 3 cm),
  backArmsWrapRoundThePartner ("a forearm passes through the partner"), joinedHandsComeInOnlyToKeepTheArmsInReach
  ("an arm reaches past the hold at ballroom.tango.five.step beat 7.74"), joinedHandsMeetPalmToPalm (his fingers
  do not lean out at beats 1.55 and 1.94, hers do not lean in at 1.94; `out > 0.06` fails). These come from her
  standing round to his right after step 2 and outside on 3 (FIVE_PAIR2, FIVE_OP), the same family of failures
  the ORT lady outside hit (DG-96).
- CouplePoseSolverTests.freeFootComesInBesideTheStandingFoot: four steps with the collect point skipped come no
  nearer than 0.15 m (leader travel 0.35 closest 0.176, 0.57 closest 0.255, 0.44 closest 0.187; follower travel
  0.68 closest 0.185). The 0.68 m follower step is also over the 0.6 m quick reach the ORT test holds.
- FeetMotionTests.ballroomTangoHoldsItsLevel needs rows: measured follower 0.050, leader 0.048.
Passing on it: own feet (every movement), LegClearance, ClearanceMargin (0.107 m), staccato, StepValidator, the
registered BallroomFigureTests rows, BallroomChaining (advanced then differs from intermediate).
The test registration that was run is kept as a patch in DerivedData/content-r10-test-registration.diff
(not committed): BallroomFigureTests timing, net turn 90, level advanced, and a `withoutWeight` exemption for the
charted step 5; BundledStepsTests allowing the one id.

Next, for whoever picks this up (DG-123): the conflict is between the own feet rule, which wants CBMP steps long
or off the line, and the closed hold, which wants her square in front on step 2. A solver change that routes
CBMP steps beside the standing foot (the DG-138 ruling, solver-r10) would let step 1 go back on the line at
0.21 m and step 2 back into the turned closed hold (the ORT's own geometry), which removes the arm and collect
failures above. solver-r10's note (ff76875, agent-notes/solver-r10.md) says the opposite way round is planned:
the DG-138 crosses get per figure via routes in content, not a solver lane. So the likelier fix is in this
script. No route can put step 1 on the line at the ORT's 0.21 m (the landing mark itself puts his left heel over
his right toe); on the line it needs 0.295 m or more, and then a step 2 that keeps her square in front without
trapping her left behind his left foot, which this round did not find. Re-measure with `--advanced` after
path-r10 lands, since the lowest own feet values are within 1 to 5 mm of the bound.

### DG-123 (c) chain rules: not done

`BallroomChaining` (Sources/DanceGuruKit/Sequence/SequenceGenerator.swift) only matters for the five step once it
is bundled, and the Dance Central precede and follow lists were not fetched this round (a fetch agent's reports
did not arrive). Left for DG-123.

### Gate for the commit

The commit changes no bundled file: every ballroom JSON regenerates identical to HEAD (git diff --quiet on the
steps folder). Full kit suite on a clean export of 05a5cbf plus this script (DerivedData/content-r10-probe; the
shared tree did not build because of a sibling's uncommitted test edit): 262 tests, 0 failed, 0 skipped, 143
known issues, the same as round 9's gate. No test was added, so there is nothing to falsify; the five step's
suite results above are from the same probe with it bundled and registered.

### After the lead's level ruling (2026-12-05)

- Closed promenade: already bundled as `ballroom.tango.promenade`, level beginner (PreBronze maps to beginner, as
  for the other PreBronze figures), already registered in BallroomFigureTests. No change needed.
- Five step: stays advanced and out of the bundle; written only by `--advanced` (DEFER(DG-160)). Tests cannot run
  on it from there: the kit test target loads only bundled resources, and giving it a second resource folder
  means a Package.swift change. That would not help yet anyway, because with it bundled HumanRig,
  freeFootComesInBesideTheStandingFoot and the reach check fail (above). The registration patch is
  DerivedData/content-r10-test-registration.diff, to apply once it passes. DEFER(DG-123)
- Chain rules: the charted follow (a promenade figure after the five step) is inside the figure, which ends with
  the closed promenade in the closed hold, so BallroomChaining needs no rule for it. The figures that may come
  before it were not fetched verbatim. DEFER(DG-123)
- solver-r10 confirmed no DG-138 solver change this round; the crosses are content via routes, which is how the
  five step clears own feet now.

### DG-123 (1) five step chain rule

`BallroomChaining.excludes` (Sources/DanceGuruKit/Sequence/SequenceGenerator.swift): the five step may only follow
walks, promenade, rock.turn, side.step, open.reverse.turn or back.corte, the library figures that end with a
figure de Boer lists before it (five_step.html: RF Walk, Closed Promenade, Rock Turn, Open Reverse Turn, Back
Corte; the rest of the list is not in the library). No rule after it: its listed followers start with the closed
promenade, which the figure already ends with. The rule only bites when the five step is in the library, so it
takes effect when advanced content is bundled.

Test `BallroomChainingTests.fiveStepOnlyFollowsItsChartedPredecessors` stands the bundled closed promenade in under
the five step's id and level (the figure is not bundled). Falsified on the probe: rule switched off (`if false`),
the test fails with 2 placements after a pause (seeds 18 and 72); restored, 6 of 6 pass. Full kit suite on a clean
export of HEAD plus the change: 265 tests, 0 failed, 0 skipped.

### DG-123 (2) five step: hands and collect, swept 2026-12-05

Probe: a clean export of HEAD b25c628, the five step generated with `--advanced`, and the registration diff
`DerivedData/content-r10-test-registration.diff` applied to BallroomFigureTests only (the diff stays uncommitted, as
the lead ruled; its BundledStepsTests half is not applied because noAdvancedContentInReleaseOne stays as is).

Cause of the reach misses: she stood round to his right after step 4 (FIVE_F4 0.11) and her closed promenade steps
travelled on from her pointed foot instead of pairing with his in promenade position, so on 7 and 8 her left hand
and his right were 8 to 13.5 cm out of the close hold's reach (worst 0.135 m, follower left, beat 7.74).
Changes in the script (not bundled, so the shipped JSON is byte identical; regenerated and checked):
FIVE_F4 0.11 to 0, FIVE_OP 0.15 to 0.10, FIVE_POINT (0.25, 0) to (0.18, 0.08), FIVE_FPAIRED (her closed promenade
paired in PP), new via routes on movements 1, 3, 6 and 7. A smaller step 2 turn (FIVE_SIDE2 0.20) brought own feet
crosses back on 1 (leader 0.004, follower 0.020), so the turn stays.

Measured on the probe (own feet, leg clearance, close hold reach on 32 frames, collect per movement over 0.2 m):

| | before | after |
|---|---|---|
| own feet, lowest | 0.046 | 0.046, every movement passes |
| legs | 0.1076 | 0.0783 (beat 2.65, right thighs), over 0.072 |
| reach misses over 3 cm | 6, worst 0.135 | 0 |
| collect: leader m1 | 0.175 | 0.177 |
| collect: leader m6, m7 | 0.255, 0.186 | pass |
| collect: follower m7 | 0.185 | 0.211 |

What is left is a conflict between two rules on two movements, not a chart problem. Follower m7 (her step 3 of the
closed promenade) brings her right foot from 0.35 m across behind her left round to her right while her left
pivots 90 degrees. Every route that comes within 0.15 m of her left ankle (collect) crossed it: gaps 0.000 for
routes passing 0.10 to 0.14 m behind or beside the ankle, 0.017 to 0.039 for routes 0.2 m out, 0.089 only for the
wide route (0.40 behind, 0.28 beside) that misses collect at 0.211. A front route cleared her feet (0.132) but
went into his right shin (0.018 m). Leader m1 (his right swinging round his left as he turns 90 on step 2): via
(0.14, -0.08) gives own feet 0.046 and collect 0.177; (0.10, -0.12) gives collect 0.152 but own feet 0.017;
(0.13, 0) crosses (0.000). The collect rule (closest under 0.15 m) and the own feet rule (0.045 m between
centrelines) cannot both hold while the standing foot pivots under the moving one, with content routes alone.

Full kit suite on that probe (265 tests, 15 issues in 8 failing tests, 0 skipped):
- BundledStepsTests.noAdvancedContentInReleaseOne: expected, the ruled release 1 gate (DG-160).
- CouplePoseSolverTests.freeFootComesInBesideTheStandingFoot: leader m1 0.177, follower m7 0.211 (above).
- HumanRigTests.joinedHandsMeetPalmToPalm at beats 1.55 and 1.94 (step 2 turn), backArmsWrapRoundThePartner.
  embraceHandsReachTheirTargets now passes.
- FeetMotionTests.ballroomTangoHoldsItsLevel: no pinned row (path-r10's file, not edited).
- FeetMotionTests.freeFootPassesTheCollectPointAtSpeed: m5 leader stops at the collect point, 0.162.
- SolverPelvisRateTests.pelvisHeightRateHasNoKink (seed 7, follower beat 25.33, jump 1.748 m per beat) and
  FeetMotionTests.ballroomGroundingNeverJumps (seed 4, follower right, 5.17 degrees): sequence tests whose seeds now
  place the five step; not looked into yet.
So the five step stays unbundled: DEFER(DG-123) for the collect and hands rows, DEFER(DG-160) for the bundle.

### DG-138 beside then across routes (prepared, not committed: waiting for OwnFeetClearanceTests)

New `scripts/content/foot_routes.py`: solver-r9's `crossLane` (agent-notes/solver-r9.md) ported to Python and
written as authored via points with collect off, applied by each step script before it writes (author_steps.py,
author_steps_sacada.py, author_steps_ballroom.py). ROUTES lists per step id the (role, movement) pairs it routes,
with options: `gap` (lane width), `beside` (pass the ankle even when both marks are on one side lengthwise),
`points` (explicit points in the standing foot's frame). With ROUTES empty the shipped JSON is byte identical.

Measured on a clean export of HEAD (925506c) with the routes generated and the nine rows taken out of throughToday:

| Movement | before (throughToday) | after | route |
|---|---|---|---|
| rock.turn leader 0 | 0.012 | 0.051 | lane |
| rock.turn follower 0 | 0.012 | 0.051 | lane |
| rock.turn follower 1 | 0.013 | 0.054 | lane |
| walks leader 1 | 0.000 | 0.055 | lane |
| walks leader 5 | 0.006 | 0.061 | one point (-0.29, -0.05) |
| walks follower 1 | 0.000 | 0.054 | lane |
| promenade leader 3 | 0.007 | 0.061 | one point (-0.29, -0.05) |
| open.reverse.turn follower 2 | 0.011 | 0.070 | lane, beside |
| sacada follower 1 | 0.000 | 0.051 | lane |

Legs unchanged where it matters: rock.turn 0.0649 (exempt, as before), walks 0.0876, promenade 0.1068, ORT 0.0776,
sacada 0.1209. Full kit suite: 266 tests, 0 failed, 0 skipped. Falsified: the same export with ROUTES emptied and
the nine rows still out fails OwnFeetClearanceTests with exactly those nine (gaps 0.000 to 0.013).

What the plain lane broke and how it was fixed:
- promenade leader 3 and walks leader 5 (the same closed promenade step): the lane's sideways entry behind the
  heel made SolverPelvisRateTests fail, ballroom 0.196 m per beat against 0.12 (seed 2 beat 52.47, seed 7 beat
  36.47). Points tried: behind the heel at 0.10 to 0.20 m crossed the foot (the free toe reaches the standing
  heel); two point lanes kept the kink (0.148 to 0.258); a single point 0.29 m behind and 0.04 to 0.065 m to the
  side passed all three (0.05: gap 0.061, pelvis 0.096 on the figure alone, collect under 0.15).
- open.reverse.turn follower 2: the lane missed freeFootComesInBesideTheStandingFoot (closest 0.246); `beside`
  brings it to the ankle.

Left out, DEFER(DG-138):
- tango.sacada follower 5: legs 0.050 (lane 0.08), 0.054 (0.065), 0.027 and 0.0545 with explicit points, all
  under the 0.072 m margin; her lane runs along his right leg.
- tango.ocho.cortado follower 2: its JSON has no authoring script (8231dc0 added it by hand), so a route needs the
  figure moved into a script first. Needs new ID or DG-138.

To commit once the file is handed over: regenerate with the three scripts, run
`python3 DerivedData/content-r10-throughtoday.py Packages/DanceGuruKit/Tests/DanceGuruKitTests/Steps/OwnFeetClearanceTests.swift`,
rerun the kit suite, commit scripts, JSON and the table together.

DG-138 routes committed after the own feet table was handed over: regenerated, the nine rows dropped, full kit
suite on a clean export of ed7edad plus these files 267 tests, 0 failed, 0 skipped. Still DEFER(DG-138):
tango.sacada follower 5 (legs 0.027 to 0.054 m on every route tried, margin 0.072) and tango.ocho.cortado
follower 2 (hand written JSON, the figure needs moving into an authoring script before it can be routed).

After path-r10's FootPath commit (569c516) the nine routed movements measure the same: 0.051, 0.051, 0.054, 0.055,
0.061, 0.054, 0.061, 0.070, 0.051 (sacada follower 1 beat 2.56 instead of 2.55); kit 269 tests, 0 failed.

tango.ocho.cortado moved into author_steps.py (beb4628, JSON byte identical; author_steps.py's dump now writes via
and collect). Follower 2 routed with the plain lane: gap 0.064 m (was 0.000), legs 0.0609 m unchanged (the figure's
existing exemption), pelvis rate 0.025 on the figure alone, no collect miss. Kit on a clean export of HEAD plus the
change: 269 tests, 0 failed, 0 skipped. Falsified: HEAD's unrouted JSON with the row gone fails exactly
`tango.ocho.cortado follower 2` (0.000 m at beat 4.51). Other shapes tried: lane 0.065 (0.065), crossing ahead of
her right toe (0.055 but legs 0.0465), single or two points beside the ankle (crossed, 0.001).
Still DEFER(DG-138): tango.sacada follower 5 (legs 0.027 to 0.054 m, margin 0.072).

### DG-138 rest of cross-room (2026-12-05)

Cross-room list from DerivedData/solver-r9-cross.txt (23, plus milonga.baldosa 2 and 4 which share the tango
baldosa's geometry). Cleared this round, each one commit with its rows: side.step leader 0 (lane, gap 0.058) and 1
(lane with `beside`, 0.046; the plain lane missed the collect rule, 0.212); tango.baldosa leader 4 and milonga.baldosa
leader 4 (`beside`, 0.066; plain lane 0.109 but collect 0.223). Legs unchanged (side step 0.092, baldosa 0.093).
Kit on a clean export of f5b57f9 plus all three: 270 tests, 0 failed, 0 skipped. Falsified together: the same
export with the three figures' routes removed fails exactly those four rows (0.000 to 0.005 m).

Still held, DEFER(DG-138):
- promenade follower 3, walks follower 5 (her left across in the closed promenade): lane 0.038 to 0.040 m; one point
  (0.30 behind, 0.03 right) clears at 0.058 m but FeetMotionTests.ballroomTangoHoldsItsLevel then fails, her drawn
  pelvis 0.051 m against pins of 0.038 and 0.041 (path-r10's file, not edited). Needs a ruling on the pin or a
  route that keeps her level.
- side.step leader 2 (0.045 at best, fails) and leader 3 (legs 0.023 to 0.024 m).
- partner's legs in the lane (0.001 to 0.012 m): tango.baldosa, milonga.baldosa and basic8 leader 2, basic8
  follower 4 and 6, cruzada follower 2, salida.cruzada follower 5 and 7. basic8 leader 4 clears (0.103, legs
  0.0736) but basic8 is hand written JSON: needs moving into a script first, like the ocho cortado.
- tango.sacada follower 5 (legs 0.027 to 0.054).
- basic8 moved into author_steps.py (34fb614; same values, the file now in the script's layout, kit 270 of 270)
  and leader 4 (count 5, his right closing on the inside) routed with the plain lane: gap 0.103 m, legs 0.0736 m.
  Kit 270 tests, 0 failed, 0 skipped. Falsified: HEAD's unrouted basic8 with the row gone fails exactly
  `tango.basic8 leader 4` (0.004 m at beat 8.65).

More cross-room tried (not cleared, DEFER(DG-138)): baldosa leader 2 with points in front of his toe: (0.25, 0.12)
gives own feet 0.056 but legs 0.0629 (margin 0.072) and collect 0.276; other shapes 0.020 to 0.047 legs or a
cross. side.step leader 3 with a three point lane, own feet 0.061 but legs 0.024. side.step leader 2 at gap 0.07,
0.038. These all come down to the partner standing where the lane runs: a chart change (his step further outside)
or an exemption, both rulings.

### DG-138 marks class: stopped, needs a ruling

The ballroom marks (back.corte 1 and 2, ORT 0 and 1 both roles, promenade 0 and 1 both roles, walks 2 and 3 both
roles) are all the CBMP step that lands on the standing foot's line, a short distance ahead or behind (ORT 0.21 m,
link step 1 0.13 m ahead of the leading foot; follower ORT back 0.295 m). Sources: de Boer and Dance Central chart
"LF fwd in CBMP", CBMP being "on or across the line of the supporting foot" (DG-99); Dance Central calls link
step 1 a "small step". Two ways to give 0.045 m between centrelines, both measured on a clean export of 0234dac:
- across the line (still CBMP by the definition): LINK1_ACROSS and STEP1_CROSS at 0.05, 0.06 and 0.08 m. Nothing
  clears: the mark is then on the far side and the step becomes a cross through the standing foot (promenade
  leader 0 0.000 to 0.004, ORT 0.000 to 0.002, walks link the same), and a lane cannot route a step that lands
  less than 0.30 m ahead (the free foot's heel would meet the standing toe).
- longer (charts give no length): ORT STEP1_FORWARD 0.25, 0.27, 0.30 with STEP1_BACK 0.26, 0.28, 0.30. At 0.27 /
  0.28 and above ORT leader 0 and follower 0 clear, but the legs fall to 0.062 to 0.069 m (ORT is held to the
  0.072 m margin) and the following pivot movements (leader 1, follower 1) still cross. The link's "small step"
  cannot be lengthened that far without going against Dance Central.
So the ballroom marks need either a ruling to accept a longer CBMP step with a lower leg margin, or the solver's
cross-short timing (collect, pivot, then step out), which is the remaining DG-138 solver work. Not touched:
parada follower 4 and 5 and sanguchito (the sacada family's foot contact; no source says her own feet touch, so
left as they are per the lead's rule).

### Round 10 close: rulings and parada classified

Lead rulings (2026-12-05): promenade follower 3 and walks follower 5 stay held (the follower level pins are
deliberate, DG-117); partner legs in the lane stay held, no chart change without a source and no new exemptions;
the ballroom marks go to the solver's collect, pivot, then step out timing (a later solver worker). All DG-138.

tango.parada follower 4 and 5 (scripts/content/author_steps_sacada.py, parada): class **mark**, not route and not
contact. On 4 she stands on her right facing 90 and steps her left "forward past his foot" (cue) to (0.06, 0.35)
already turned to face him (180): in her standing foot's frame the mark is 0.184 m ahead and 0.046 m to the side
with the foot turned 90 degrees, so its centreline lies across her standing toe. On 5 her right leaves from beside
that mark and closes. The partner contact in this figure is his right against her right foot (teaching note 1),
not her own feet, so the contact rule does not apply. Fix options, both later: land the left unturned and pivot
after the weight arrives (the same collect, pivot, then step out timing), or a mark at least 0.295 m ahead, for
which the sources give no distance. DEFER(DG-138).

Round 10 totals for DG-138: 15 movements cleared from throughToday (rock.turn 3, walks 3, promenade 1, ORT 1,
sacada 1, ocho.cortado 1, side.step 2, tango.baldosa 1, milonga.baldosa 1, basic8 1); an earlier report to the
lead said 16, which was a miscount. ocho.cortado and basic8 moved into author_steps.py.
