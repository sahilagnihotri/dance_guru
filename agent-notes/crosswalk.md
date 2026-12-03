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
