# Crosswalk agent notes

## 2026-12-03: three tracks, the follower makes no adjustments

### The change

The task was to keep the follower on her ordinary track with no extra moves and have the leader make all the room. Round 3 had her collect her right on the entry beat and close her left early on the exit; both are removed. Her cues are now plain walks, two holds (the leader's entry and exit beats) and a close without weight on the last count.

The leader floor plan, in metres from his start (his right starts at x 0.06):

| Movement | Leader | Foot lands at | Purpose |
|---|---|---|---|
| m0 (0, 2) | right forward, a little to his right | (0.18, 0.35) | moves him onto the outside track |
| m1 (2, 1) | left closes beside it, weight left | (0.06, 0.35) | entry to cross system; both feet now 0.12 m right of home |
| m2 (3, 2) | right | (0.18, 0.70) | cross walk |
| m3 (5, 2) | left | (0.06, 1.05) | cross walk |
| m4 (7, 2) | right, 0.63 m against 0.7 m, 0.04 m back toward his track | (0.14, 1.33) | last cross walk, makes the exit room |
| m5 (9, 1) | left back to his own track, weight left | (-0.06, 1.40) | exit to parallel |
| m6 (10, 2) | right closes without weight | (0.06, 1.40) | end, collected |

The teaching notes state "Choice made:" for the three tracks, say that either side is danced (which side depends on the leader and his teacher, the sources disagree and give no rule, and the right was chosen), and say that the shorter last step depends on keeping the legs apart in the model.

### Why the last step is shorter and drifts back

The solver takes every moving foot through a collect point 0.08 m beside the standing foot (CouplePoseSolver collectGap, reached at t 0.4). On the exit, his left foot passes 0.08 m to the left of his standing right. With his right at full length on the outside track, at (0.18, 1.40) level with her free forward left at (0.06, 1.40), that collect point falls on her foot, and the trace showed his left foot at (0.06, 1.33).

### Measurements (LegClearanceTests.partnersLegsNeverMeet minimum, LEG_TRACE windows)

Every row uses her ordinary walk with no adjustments and the entry R (0.18, 0.35), L (0.06, 0.35). The hand column is the HumanRigTests worst crosswalk embrace miss, with a 3 cm limit.

| Last R (m4 and m5) | Leg minimum | Where | Hands |
|---|---|---|---|
| (0.18, 1.40), full length on track | 0.019 m at 9.60 | exit, his left shin to her left shin | |
| (0.14, 1.40) | 0.019 m at 9.40 | exit, left shin to left shin | pass |
| (0.18, 1.35) | 0.051 m at 9.65 | exit | |
| (0.16, 1.35) | 0.056 m at 9.60 | exit, left shin to left shin | pass |
| (0.18, 1.30) | 0.060 m at 11.00 | final close | FAIL: follower left 0.053 m, leader right 0.034 m at beat 8.90 |
| (0.18, 1.25) | 0.060 m at 11.00 | final close | not measured |
| (0.14, 1.35) | 0.060 m at 11.00 | final close | pass, but his right lands 0.094 m from her left, under the 0.1 m landing rule |
| (0.14, 1.33), chosen | 0.060 m at 11.00 | final close, his right thigh to her left thigh | pass, worst 0.005 m at 8.90; landing 0.106 m |

Other measurements:
- Window minima on the (0.18, 1.30) trace: entry 0.096 at 2.75, cross walks 0.083 at 7.00, exit 0.075 at 9.70, final close 0.060 at 11.00.
- The final close at 0.060 m matches the closed hold floor that tango.walk lesson, side, rock and rebote also sit on.
- Before this change, with the follower's collect removed and no leader offset change, the minimum was 0.005 m at 3.00 (agent-notes/steps.md, round 3).
- Shortening the last step to 0.6 m (y 1.30) left the pelvises about 0.45 m apart at 8.90, too far for the embrace hands to reach.

### Tests

- New tests are in Packages/DanceGuruKit/Tests/DanceGuruKitTests/Steps/CrosswalkTests.swift (suite "Cross system walk").
  - `followerWalksHerOrdinaryTrackWithNoAdjustments` checks that:
    - her feet keep their start x
    - she moves one foot at most per movement
    - every move before the end takes weight one 0.35 m stride behind her other foot
    - the end is a close without weight that finishes collected
    - there are exactly two holds
  - `leaderWalksOneTrackToHisRightInCrossSystem` checks that:
    - on m1 to m4 both of his feet are 0.12 m right of home, except the last right, which must sit more than half a track out and no more than one track out
    - on m6 he is back home
- The existing `crosswalkIsSameFootAndTheLeaderNeverLandsOnHerFoot` (same foot pairing and the 0.1 m landing rule) is unchanged and passes.
- Falsification:
  - Against the HEAD (round 3) file, the follower test fails. It records 6 issues: m1 moves her right without weight with a 0.0 m stride, m5 likewise, the final close fails, and holds is 0. The leader test fails on m1 and m2 with a 0.0 m offset.
  - A mutant with the last right at x 0.06 (his own track) fails the leader test: "the last cross system step is 0.0 m off his track".
  - With the final file restored, both tests pass.
- Full package: 146 tests in 18 suites pass. No skips and no known issues are recorded.

### Open question for Sahil or a teacher

Is it realistic for the leader to shorten his last cross system step and drift back toward his track before the exit? Or does a real follower ease her free foot in, the way round 3 modelled it? The sources say the follower does nothing to adjust, but none describe how the leader's exit clears her forward leg.

## round 5

### The change (DG-59)

The invented exit is gone (last cross system step cut to 0.63 m and drifting 0.04 m back). The step now uses the taught walking exit and a side step entry. It is still 12 beats and 7 movements. Leader floor plan, in metres from his start:

| Movement | Leader | Foot lands at | Follower |
|---|---|---|---|
| m0 (0, 2) | right side step, 0.42 m | (0.48, 0) | left side step 0.30 m to (0.36, 0.35) |
| m1 (2, 1) | left closes beside it, weight left | (0.36, 0) | holds on her left |
| m2 (3, 2) | right, cross system | (0.48, 0.35) | right back to (0.24, 0.70) |
| m3 (5, 2) | left, cross system, full length, on his track | (0.36, 0.70) | left back to (0.36, 1.05) |
| m4 (7, 1) | right closes beside it, feet together on his track, weight right | (0.48, 0.70) | holds on her left |
| m5 (8, 2) | left forward, back in front of her | (0.24, 1.05) | right back to (0.24, 1.40) |
| m6 (10, 2) | right closes without weight | (0.36, 1.05) | left closes without weight |

### What was measured (LegClearanceTests.partnersLegsNeverMeet minimum for tango.crosswalk)

| Floor plan | Leg minimum | Where | Other |
|---|---|---|---|
| Task as written: forward entry, THREE cross steps, last right full length at (0.18, 1.40), left closes beside it at (0.06, 1.40), then right forward | 0.005 m at 10.00 | leader left shin to follower left shin | his closing left lands on the mark of her forward left foot (0.06, 1.40): landing distance 0 m, so the 0.1 m landing rule fails too |
| Forward entry, TWO cross steps, right closes on his track, left forward in front of her | 0.060 m at 11.00 | final close, leader right thigh to follower left thigh | |
| Side step entry, TWO cross steps (chosen) | 0.060 m at 11.00 | final close, leader right thigh to follower left thigh | validator clean, HumanRigTests pass |
| Side step entry, FOUR cross steps, 16 beats | 0.060 m at 15.00 | final close | validator clean, embrace hand tests pass |

Not measured: forward entry with four cross steps.

Trace of the chosen plan (LEG_TRACE, frames under 0.1 m): nothing under 0.1 m before beat 6.70, so the side step, the entry weight change and the first cross system step are all clear by more than 0.1 m. The last cross system step bottoms at 0.080 m at 6.90 to 6.95 (leader left thigh to follower right thigh). The first parallel step reads 0.094 m at 9.65 and 0.089 m at 9.70. The trace lines from about 9.75 to 11.20 were cut from the output I could read, so I have no window minimum for the exit beyond the step minimum of 0.060 m at 11.00, which is the closed hold floor that tango.walk lesson, side, rock and rebote also sit on.

### Why the count of cross system steps changed from three to two

Last round's 0.019 m was blamed on the solver's collect point. The real cause is in the floor plan and does not go away with the taught exit. On three tracks the two left feet share the middle track. After an odd number of cross system steps his weight is on his right and her free left foot is forward on that middle track, level with his right. "Feet together on his own track" then puts his left exactly on her left foot mark. After an even number the roles swap: his closing foot is his right, on the outside track, 0.24 m from her nearest foot. So the full length last step and the walking exit are both kept exactly as sourced, and the only thing changed is the number of steps. It is stated in the JSON as "Choice made:" and named as the app's own constraint. Two was chosen over four because the sources describe the closed side as held for a couple of steps and it keeps the step at 12 beats.

### Entry

Side step to his right (Solis, Tango-L), his 0.12 m longer than hers (Fredosaurus: the leader takes a longer or shorter side step depending on the side). It validates and clears, so the unsourced forward step drifting right is gone. The 0.30 m and 0.42 m lengths are the app's numbers (0.30 m is what tango.basic8 uses for its side step).

### Tests

- CrosswalkTests.swift now has three tests.
  - `followerWalksHerOrdinaryTrackWithNoAdjustments`: one side step left, then only holds (exactly two) or one stride straight back with weight, each foot on its own line carried over by the side step, close without weight at the end.
  - `leaderEntersWithASideStepAndWalksOneTrackToHisRight`: the entry does not travel forward, goes 0.12 m further than hers, and both his feet stay on that line through the exit weight change.
  - `lastCrossSystemStepIsFullLengthOnHisTrackThenAWalkingExit`: the last cross system step travels 0.70 m, lands 0.35 m ahead of his other foot, with no sideways drift, on his track; then feet together with a weight change on that track while she holds; then a parallel step one stride on, on the line of her moving foot.
- `crosswalkIsSameFootAndTheLeaderNeverLandsOnHerFoot` in StepTechniqueTests.swift: two cross system steps on the same foot, and opposite feet on movements 4 to 6. The 0.1 m landing rule and the validator check are unchanged.
- Falsification, against the round 4 floor plan put back in place: all four fail.
  - Exit test, 5 issues: travels 0.631 m against 0.7 m; lands 0.28 m ahead; drifts 0.04 m sideways; lands 0.08 m off his start line against a 0.12 m track; the movements after it are not weight change, step, close.
  - Leader test, 4 issues: the entry travels 0.35 m forward; movement 4 right is 0.08 m off; movement 5 both feet off his line.
  - Follower test: her side step goes 0.0 m.
  - Technique test: movement 4 is still in cross system.
  - With the round 5 file restored all four pass.
- Full package with the round 5 file: 148 tests in 19 suites pass, no skips, no known issues. tango.crosswalk 0.060 m. (One earlier filtered run showed tango.basic8 at 0.002 m, a sibling's file mid edit; it read 0.072 m in the full run.)

### Open questions for Sahil or a teacher

1. Is an even number of cross system steps acceptable on the closed side, and is two the right length, or should it be four (16 beats, also measured at 0.060 m)? With three steps the taught feet together exit puts his left on her left foot in this model.
2. With an odd count, would a teacher have him hook his left behind his right for the weight change (Ladas mentions hooked behind) and is that worth modelling?
3. Is the side step entry how you would teach getting onto the closed side, and should his side step be longer than hers or should he shift on the closing step?
4. The sideways return: here the weight change stays on his track and the whole 0.12 m return is on the first parallel step and the close. Sources do not say how the shift is split between the two beats.
5. Timing of the weight changes: one full beat each here. Sources disagree between on the beat and on the half beat.
