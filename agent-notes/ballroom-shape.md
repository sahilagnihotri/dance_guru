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

### DG-87, sourced hold and the tango close

Sources:
* de Boer, rock turn step 7: man "RF closes to LF, slightly behind", lady "LF closes to RF, slightly in front":
  http://dance.djurredeboer.nl/standard/tango/rock_turn.html
* Finch, advanced tango: "each turns 1/8 to the left, which slips the right foot slightly back" and "the ball of
  the right foot is at the instep of the left foot"; "When feet close, they will be offset to allow for the
  flexed knees": https://rounddancing.net/dance/articles/guest/finch/advancedtango.html
* Wikipedia, Close embrace (right foot between the partner's feet): https://en.wikipedia.org/wiki/Close_embrace
* Wikipedia, Glossary of partner dance terms, Closed position ("offset about a half body width", "in tango, the
  offset is somewhat larger"): https://en.wikipedia.org/wiki/Glossary_of_partner_dance_terms
* Blackford, Dancing Tango ("no big steps"): https://www.rounddancing.net/dance/articles/guest/blackford/dancingtango.html

What changed:
* New `CLOSE_BACK = 0.05`. Closed feet now have the leader's right 0.05 m behind the left. The follower's paired
  left therefore lands 0.05 m in front of their right. This applies to the start pose of every ballroom figure
  and to the closes in the rock turn, the promenade (and walks) and the back corte. The number is a judgement of
  ball to instep: no source gives metres, and I could not open a foot length table (ANSUR summary report blocked,
  HTTP 403), so no foot length figure is quoted.
* OX is now commented as source derived: with each right foot between the partner's feet and the feet 0.12 m
  apart, the offset is 0.06 m. D (0.32), PP_L, PP_R and WALK (0.30) are commented as not sourced, with what the
  sources do say, and carry the teacher check below.
* The link now measures from the leading foot (`max` of both feet's y), so the link's first step is unchanged in
  the standalone figure.
* Side effect: a walk lands WALK ahead of the standing foot, so the first walk from the closed feet moves the left
  0.25 m instead of 0.30 m (the stride between the feet is still 0.30 m).
* The module docstring said 0.30 m in front; it now says 0.32 m, which is D.

Measured after:
* Last close, leader right / follower left travel: rock.turn and side.step 0.036 / 0.383 m (was 0.028 / 0.422),
  promenade and walks 0.081 / 0.196 m, back.corte 0.100 / 0.100 m.
* Leg clearance (minimum 0.06 m): back.corte 0.073 (was 0.064), promenade 0.061, rock.turn 0.062, side.step
  0.062, walks 0.061, pause 0.210. Hand reach: worst 0.016 m, all within 3 cm (unchanged).

Tests:
* New `closedFeetFollowTheTangoClose`: at the start and end of every ballroom figure the leader's right is 0.03 to
  0.08 m behind the left and the follower's left 0.03 to 0.08 m in front of the right, along each dancer's facing.
* Falsified: regenerating with `CLOSE_BACK = 0.0` from a scratch copy of the script (which reproduces the HEAD
  JSON byte for byte) made the test fail with 24 issues (6 figures, start and end, both roles). Regenerating with
  the real script made it pass.
* The first run with the new start pose failed `travelCuesMoveTheFootThatWay` (link step 1 moved only 0.05 m),
  which is what led to the `max` fix above.
* Kit suite: 182 tests, 0 failures, 0 skipped.
* App unit suite (DanceGuruTests, run once with the test slot, after a1419d6): 239 tests in 38 suites passed;
  the summary reports no failures or skips.

### Deferrals

* DG-88 follow up: rock turn step 7 close is 0.028 m for the leader and 0.422 m for the follower; rebalance
  step 6 and 7 so both close a visible amount without dragging the follower's right past 0.6 m on step 6.
  Proposed TODO: "Ballroom rock turn closed finish: give the leader a visible close on step 7 and keep the
  follower's step 6 under 0.6 m (agent-notes/ballroom-shape.md)."
* DG-88 follow up: the bounds in `rockTurnStepsTakeTheShapeTheChartGives` (step 2 at least 0.04 m to the side,
  rock under 0.25 m, step 6 under 0.6 m) are read from the chart's words, not its numbers; the chart gives no
  lengths. Proposed TODO: "Teacher check of the ballroom rock turn foot placements against a live demonstration."
* DG-87 follow up: CLOSE_BACK (0.05), D (0.32), PP_L, PP_R and WALK (0.30) are not sourced numbers; the sources
  give only words ("slightly behind", "no big steps"). The test band 0.03 to 0.08 m is also a judgement.
  Proposed TODO: "Teacher check of the ballroom tango hold distance, promenade offsets, walk stride and the 0.05 m
  close (scripts/content/author_steps_ballroom.py, agent-notes/ballroom-shape.md)."
* DG-87 follow up: the hold offset is modelled at the feet only (OX 0.06 m). The sources' "half a body width,
  larger in tango" offset at the torso is not represented by any torso shift. Proposed TODO: "Ballroom tango hold:
  decide whether the half body width torso offset needs its own parameter beyond the 0.06 m foot offset."
