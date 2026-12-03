# Ballroom shape notes

## ballroom-shape 2026-12-03

### DG-88, rock turn shape and the link's quarter turn

Sources:
* de Boer, rock turn: http://dance.djurredeboer.nl/standard/tango/rock_turn.html
* de Boer, progressive link: http://dance.djurredeboer.nl/standard/tango/progressive_link.html

Measured on the bundled JSON before and after (rock turn steps numbered 1 to 7 after the walk in; the same
figure sits inside ballroom.tango.side.step after its Q Q S):

| Fact | Before | After | Chart |
|---|---|---|---|
| Follower step 2, right lands from their left (to their right, ahead) | 0.000, 0.141 | 0.067, 0.088 | forward and slightly to side |
| Follower step 3, the rock, left foot travel | 0.362 m | 0.209 m | a weight change back onto the left |
| Follower step 6, right foot travel on one quick | 0.762 m | 0.540 m | side and slightly back |
| Leader feet on step 5 | -45 | -90 | quarter turn left between 5 and 6 |
| Leader feet on step 6 | 0 | 0 | facing the start |
| Follower standing foot on link step 2 | 135 | 90 | quarter turn right between 1 and 2 |

Also changed: follower step 4 still moves mostly forward (0.11 m ahead, 0.06 m to the side), leader step 5 back
0.14 m from the left instead of 0.22 m, leader step 6 lands 0.10 m left of the right foot and 0.02 m forward
(was 0.22 m and 0.04 m). The narrower step 6 is what brought the follower's right from 0.76 m to 0.54 m.

How: the follower's paired foot on rock turn steps 2, 3, 4 and 5 is placed in its own couple frame through
`pair_a` (-65, -60, -75, -80). The leader's feet are unchanged on steps 1 to 4. A first attempt reparametrised
the whole figure around the couple's centre and could not pass leg clearance (0.001 to 0.045 m in five
variants), so it was dropped in favour of these targeted edits to the figure that already passed.

Link: with the follower's feet at 90 on link step 2 their left knee came to 0.054 m of the leader's right thigh
(promenade beat 1.40, walks beat 5.40). PP_L moved from (0.14, 0.34) to (0.17, 0.36), which gives 0.061 m.

Leg clearance after (minimum 0.06 m): rock.turn 0.062 (beat 4.05), side.step 0.062 (beat 6.05), promenade
0.061 (beat 1.40), walks 0.061 (beat 5.40), back.corte 0.064. Hands reach: all within 3 cm, worst 0.016 m
(an Argentine figure, unchanged).

Tests:
* New `rockTurnStepsTakeTheShapeTheChartGives` pins the four rock turn facts above in both figures.
* `linkOpensIntoPromenadeAndTheFigureClosesAgain` now expects [180, 90, 90, 90, 180, 180].
* Falsified: restoring the three committed JSON files (rock.turn, side.step, promenade) made both tests fail
  with 9 issues: step 2 side -1.4e-17, rock 0.362, step 6 0.762, step 5 feet -45 (each in both figures), and
  link feet [180, 135, ...]. Restoring the new JSON made them pass.
* Kit suite: 181 tests, 0 failures, 0 skipped.

Trade offs left in: on step 7 the follower's left closes 0.422 m (was 0.346 m), and the leader's right closes
only 0.028 m, because the narrower step 6 leaves their right foot almost beside their left already. Deferred
below.

### Deferrals

* DG-88 follow up: rock turn step 7 close is 0.028 m for the leader and 0.422 m for the follower; rebalance
  step 6 and 7 so both close a visible amount without dragging the follower's right past 0.6 m on step 6.
  Proposed TODO: "Ballroom rock turn closed finish: give the leader a visible close on step 7 and keep the
  follower's step 6 under 0.6 m (agent-notes/ballroom-shape.md)."
* DG-88 follow up: the bounds in `rockTurnStepsTakeTheShapeTheChartGives` (step 2 at least 0.04 m to the side,
  rock under 0.25 m, step 6 under 0.6 m) are read from the chart's words, not its numbers; the chart gives no
  lengths. Proposed TODO: "Teacher check of the ballroom rock turn foot placements against a live demonstration."
