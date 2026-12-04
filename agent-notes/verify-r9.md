# verify-r9: independent check of round 9 (2026-12-04)

Checked HEAD 4ad0b70 (solver-r9, motion-r9, app-r9, content-r9). Every run was on a clean export under
DerivedData/verify-r9*, never the live tree. Logs: DerivedData/verify-r9-*.log and *-swift-testing.xml.

## 1. Gates

| Suite | Tests | Passed | Failed | Skipped | Known issues |
|---|---|---|---|---|---|
| DanceGuruKit run 1 | 262 | 262 | 0 | 0 | 143 (43.9 s) |
| DanceGuruKit run 2 | 262 | 262 | 0 | 0 | 143 (43.7 s) |
| DanceGuruKit run 3 | 262 | 262 | 0 | 0 | 143 (60.9 s) |
| DanceGuruStore | 18 | 18 | 0 | 0 | 0 |
| DanceGuruAudio (dataset linked into the export) | 69 | 69 | 0 | 0 | 0 (202.6 s) |
| DanceGuruTests on My Mac (export plus the generated project, slot verify-r9) | 278 | 278 | 0 | 0 reported | (40 suites) |
| scripts/dev/tests/test-ui-test.sh (fakes, temporary HOME) | 30 checks | 30 | 0 | | |

There is no separate StepValidator package: StepValidator and its tests are in DanceGuruKit, covered above.
Known issues 136 to 143: plus 1 for the DG-119 target, plus 6 own feet passes inherited by milonga.baldosa
(leader 2, 3, 4, as tango.baldosa) and vals.ochos.back (follower 0, 1, 2, as tango.ochos.back). Pass through lines
in the log: 127 at verify-r8, 133 now.

## 2. Falsification (mutants in clean exports, full kit suite unless stated)

| Item | Mutation | Result |
|---|---|---|
| DG-149 | besideClockGain 1e9 (travel ease always) | rockTurnFirstStepMovesAsideSmoothly FAILS, 3.90 mm. Only that test fails |
| DG-149 | staccatoAllowed emptied (M3) | ballroomTangoFootMovesSharplyThenHolds FAILS (0.510) |
| DG-156 | besideMost 0.05 (M2) | goingRoundTheAnkleTakesNoMoveAside FAILS, 26 of 723. Note: the test calls besidePlan directly, so reverting the skip itself would not fail it; it guards the claim the skip rests on, which is how it was described |
| DG-139 | test hairpin measure off (pieces 1 for hairpins, M2) | footPathBrushesThroughTheCollectPoint FAILS (3 issues), 41 hairpins in 3152 paths |
| DG-137 | append of halfTurnWithoutPivot removed (M2) | halfTurnWithoutPivotIsReported FAILS, 2 issues |
| DG-116 | pull in 2 cm past what the reach needs (M2) | joinedHandsComeInOnlyToKeepTheArmsInReach FAILS (slack 0.045) and joinedHandsMeetPalmToPalm fails |
| DG-150 | ballroom toeRoom 25 (M3) | toesNeverLiftPastAWalkingHeelStrike FAILS (24.3, 356 frames over 20); footworkStaysInsideTheGaitRuling fails too |
| DG-121 | pause settle line removed (M4) | releasedHeelSettlesInAPause FAILS, 17.5 deg half a beat into vals.pause |
| DG-140/141 | ballroom forwardLead 25 (M4) | footworkStaysInsideTheGaitRuling FAILS; toesNeverLift and releasedToesRiseWithTheRelease fail too |
| DG-119 | torso Hermite tangents zeroed (M3) | test PASSES: 11 of 78 apart, worst 0.163. The pins only stop it getting worse, and this mutant is BETTER than HEAD (28, 0.266) |
| DG-119 | torso late, cubic in u (M3b, filtered) | ballroomTorsoTurnsWithTheBody FAILS both pins, 76 apart, worst 0.491 |
| DG-117 | walks JSON from 14ea6f8^ (M5) | backwardWalkStrideMatchesTheForwardWalk FAILS (0.265 / 0.380) and the level pin fails |
| DG-83 | traspie JSON from 67a5901^ (M5) | tangoTraspieChangesWeightThreeTimesInTwoCounts FAILS |
| DG-80 | sanguchito JSON from 1afbd34^ (M5) | sanguchitoLeaderPausesForThePasada FAILS |
| DG-40 | vals.box JSON from 2e3180f^ (M5) | valsBoxIsForwardSideCloseBackSideClose FAILS |
| DG-143 | ocho.cortado dropped from exempt (M5) | everyFigureClearsTheMarginOrIsExempt FAILS, "tango.ocho.cortado 0.0612" |
| DG-142 | embrace from the fitted poses, before grounding (app, HandHoldTests only) | handTargetsFollowTheGroundedBodies FAILS, 5 issues |
| DG-136 | ui-test.sh from e3ce3bc^ under the HEAD self tests | 3 FAIL: TERM and INT to the script alone (30 s), nested claims (rc 137) |

## 3. Look probes, HEAD against verify-r8 (verify-r8's probe files on a HEAD export, DerivedData/verify-r9-probe.log)

1306 of 1488 shared probe lines are identical. Every change traces to a round 9 change:
- Free foot acceleration: rock.turn leader mv1 3.90 to 0.94 mm (PROBE-PATH), aside acc 3.956 to 0.821, jump 7.95 to
  3.84 mm. Worst moved aside now rock.turn leader mv2, 2.196 mm, jump 5.43 mm. 21 movements moved aside (vals.ochos.back
  follower mv3 is new). PROBE-ACC-MAX unchanged (open.reverse.turn follower 1, 24.23). milonga.traspie.side 41.49
  (scaled measure) unchanged: the hairpin solver-r9 reported.
- Toe rise: every PROBE-ROCK-ITEM toes up max is now 15.0 (was up to 25.0 walks follower). DG-150 holds.
- Pelvis ranges: walks follower mannequin 0.076 to 0.035, human 0.085 to 0.041 (DG-117); other rows within 1 mm.
- Grounding jumps: worst pitch 2.97 / 3.04 deg unchanged; pelvis jump 0.0061 to 0.0034 m.
- Knee swing (PROBE-KNEE 0.0343, GKNEE 0.0312 m), own feet minimum (0.065 m side.step leader 11.41), both heels up
  (BOTHDOWN), below floor (none): unchanged.
- Partner clearance: walks 0.0944 to 0.1063 m; new milonga.baldosa 0.0880, vals.ochos.back 0.1537. Minimum still
  tango.ocho.cortado 0.0612 (exempt).
- Foot lift: unchanged rule, 0.025 m ballroom, 0.010 m Argentine, the same while passing the standing foot; new
  figures 0.010.
- Cache: probe V8 kept against fresh over 134228 poses, 0 differ (DG-156 skip changes no pose).
- Hand reach: JOINED-PULL 384 pulled, 204 under 0.2 m out, all pulled, slack 3e-16, over reach 2e-16.

## 4. Research citations

Each applied ruling is cited in code or script comments (DG-149, 150, 119, 117, 140, 141, 143, 121, 116, 83, 80, 40,
82, 43, 44). Fetched and confirmed verbatim on 2026-12-04: Fisher ("steps slightly later then the person moving
forward", "backward stride of the follower will perfectly match"), Hilton ("knees and thighs are touching, or at
least very close", "ankles and knees brushing"), Dance Central walk ("Lady: when stepping back on either foot, do
toe release for front foot.", "LF steps in line of RF, in CBMP (not across RF)"). The PubMed 30326414 figure is
labelled "search summary only" in the code, honestly.

## 5. What a dancer might see

- The two new figures ship with feet passing through the standing foot (6 movements, under DG-138's known issue).
- milonga.baldosa is tango.baldosa at double speed with the same marks: 4 times the foot acceleration (leader mv2
  9.04 against 2.26, scaled measure). Physically consistent, but a milonga box this size at one step per beat may
  look rushed; content notes already flag the size for a teacher.
- 51 bundled movements reverse at full speed at the collect point (solver-r9). Not in TODO.md yet.
- The traspie now holds a full count at count 6, by ruling.

## Issues

- minor: DG-119 pins only bound the gap from above; zeroing the torso tangents makes it better (28 to 11 apart,
  0.266 to 0.163), which is a useful data point for Sahil's DG-119 decision.
- minor: FootAngleTests bounds toes up at 20 (the ruling's tolerance), so a toe room of 20 would pass; 15 is held
  only by the probe, not a test.
- minor: TODO.md still lists DG-139, DG-149, DG-150, DG-151, DG-156, DG-116, DG-117, DG-121, DG-136, DG-137,
  DG-142, DG-143 as open and has no IDs for the hairpin reversal or the remaining speed jump.
- note: the DG-116 test comment says 187 frames under 0.2 m; at HEAD it is 204 (new figures and DG-142 later).
- note: DG-156's test cannot fail by reverting the skip (it tests the premise, not the code path).
