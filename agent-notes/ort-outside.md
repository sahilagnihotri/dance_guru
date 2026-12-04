# ort-outside (DG-96 content)

## 2026-12-04: open reverse turn, lady outside

Sources:
- de Boer, http://dance.djurredeboer.nl/standard/tango/open_reverse_turn.html. Lady step 3 is "RF fwd in CBMP", position OP. Step 5 is "RF to side & slightly back". Note 2 gives the lady in line variant.
- Dance Central, https://www.dancecentral.info/ballroom/international-style/tango/open-reverse-turn-lady-outside/. Man step 4 is straight back. Lady step 4 is "Step straight forward, through Man, big strong step".

What landed:
- `Couple.move` in `scripts/content/author_steps_ballroom.py` takes `via` and `collect` and writes them per role.
- Steps 1 and 2 are shared as `_ort_steps_1_2`.
- `open_reverse_turn_outside` and `open_reverse_outside` build the figure, but `main()` does not write it out. The JSON for the other seven figures regenerates byte for byte the same.

Why it is parked (DEFER(DG-96)):
- Joined hands failed in the outside position, with finger dot products of 0.02 to 0.08 at beats 3.3 to 4.3 against a 0.3 floor. Turning the torsos to (90, 270) on step 3 and (110, 300) on step 4 fixed that.
- Leg clearance never reached 0.06 m.

| Configuration | Worst leg clearance |
|---|---|
| First straight path version | 0.011 m at beat 4.65 |
| Her step 4 back in line (side 0.06, frame 160) | 0.009 m at 4.55, shins, plus 0.020 m thighs at 3.60 |
| Her step 4 in line, side 0.11 | 0.000 m at 4.20, thighs |
| Her step 4 just right of him (0.10, frame 135) | 0.007 m at 5.70, plus 0.015 m at 4.15 |
| Outside on 4 (0.18, 0.36, frame 135), her RF via round her LF, no draw in, finish shift (-0.10, 0) | Steps 3 and 4 clear. 0.006 m at 5.85, his left thigh to her right thigh |
| Same with finish shift (-0.16, 0) and a wider via | 0.001 m at 5.85 |

- Cause, from the trace: on step 5 her pelvis moves from x 0.23 to 0.63 while his moves from 0.42 to 0.31, in trace coordinates. The bodies pass through each other while she comes back in front of him.
- Foot via points cannot fix this, because her pelvis follows her moving foot. A fix needs her back in line before step 5 without the step 4 collision, or a body path the solver does not have yet.
- The lady in line figure is unchanged at 0.062 m at beat 5.70.

Also deferred:
- Her sideways steps 1 and 3 in the lady in line version are not touched. On step 3 her RF moves 0.214 m to the side for 0.121 m forward. That is placement, not path, so via points do not help.
