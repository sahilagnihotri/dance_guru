# verify-dance: is the dancing right

## 2026-12-03: ballroom tango (DG-66) and milonga traspie box and back (DG-65)

Read only review. Nothing in the step content was changed.

### What I ran

- `python3 -I scripts/content/author_steps_ballroom.py <tmp>`: all six ballroom JSON files regenerate byte identical to the committed ones, so the script is the true source.
- `swift test --package-path Packages/DanceGuruKit`: 171 tests in 22 suites passed, no failures, no skips reported. `--filter Ballroom`: 7 tests in 1 suite passed. Leg clearance lines match the worker's report (walks 0.065, promenade 0.069, side step 0.062, rock turn 0.062, back corte 0.064, traspie box and back 0.072).
- A scratch Python walker (scratchpad, not committed) printed, per movement and per role, which foot moved, where it ended relative to the standing foot in the dancer's own facing, how far it travelled, the weight and the facing.
- Web check: de Boer rock turn page (dance.djurredeboer.nl/standard/tango/rock_turn.html), rounddancing.net closed promenade and back corte articles, Dance Central back corte page, Yang Ningyuan's milonga page via search summary for the rock traspie.

### Confirmed right

- Meter 4/4, two counts of two beats, slow 2 beats and quick 1, tempo 124 to 132 app beats. Matches the research and ballroomdancers.com (128 to 132 in 4/4).
- Rhythm of every figure: walks S S Q Q S Q Q S (12), promenade Q Q S Q Q S (8), side step Q Q S then S Q Q S Q Q S (14), rock turn S then S Q Q S Q Q S (12), back corte S Q Q S (6), pause S.
- Foot used and weight on every step, both roles, alternate correctly. The only step with no foot travel for the leader is the rock onto the right, as the syllabus has it.
- Closed hold offset: the follower's right sits between the leader's feet (x 0.00 against -0.06 and 0.06), and the leader's right between hers.
- Back corte against de Boer, rounddancing.net and Dance Central: LF back with the left side leading (S), RF back (Q), LF side and slightly forward (Q), RF close (S); the lady forward R, L, side R, close L. Correct apart from the dropped turn, which the worker reported.
- Rock turn alignments against de Boer: facing DW, backing centre (-45), facing DW against LOD (-90), backing DC (-90), pointing DW (0), facing DW. Feet and roles match.
- Progressive link and closed promenade: LF forward small, RF side and slightly back, open to promenade with the follower facing DC (+90); in promenade LF side along LOD, RF forward and across, LF side and slightly forward as the follower turns a quarter left, RF close. Matches rounddancing.net (S Q Q S, man's feet stay DW, lady folds back to closed on step 3).
- Milonga traspie back matches the rock traspie as Yang describes it: extend with half weight (Q), push back to the standing leg (Q), push all the weight onto the extended leg (S). The added close is declared in the notes.

### Findings

1. Medium. Rock turn step 4 (leader "Small step back with your left") moves his left foot 0.06 m forward, not back. It was already 0.21 m behind after the 1/8 turn on the rock, and the step puts it 0.15 m behind. His weight does go back 0.15 m. The follower's matching "small step forward with your right" moves her right foot 0.29 m mostly sideways and 0.11 m backward in her own facing. Same data in both ballroom.tango.rock.turn (movement 5) and ballroom.tango.side.step (movement 8). Cause: `rock_turn()` places l4 from the right foot in the -90 frame without checking where the left already is. Fix: place l4 behind its previous position, or make the rock (step 3) turn less so step 4 has room to go back.
2. Low. Rock turn step 3: the follower's "LF back and slightly leftward" ends 0.39 m to her left and 0.26 m back, more side than back, a 0.36 m step on a quick while the leader's feet do not move.
3. Low. Rock turn step 5: the leader turns 45 degrees on "RF back, start turning left"; de Boer keeps him backing DC on step 5 and puts the 1/4 between 5 and 6.
4. Low. Closed finish, step 7: the follower's right travels 0.76 m on one quick and ends 0.43 m to the side of her left. Large for a compact dance.
5. Low. Every close (promenade, rock turn, back corte) puts the right level with the left. Sources say "slightly back" (man) and "slightly forward" (lady). The promenade note says "level with the arch of the left", which the data does not do.
6. Low. In the link the follower ends at 135, not 90; the sources finish her quarter turn on link step 2. Reported by the worker.
7. Low. milonga.traspie.back teaching note says "rocks forward with him". Brief asks for they/them.
8. Low. milonga.traspie.box: the slow closes the left back to the right instead of taking full weight on the extended left, so it is a side rock and close, not the rock traspie onto the side. Declared as a choice in the notes; reviewed is false. A teacher should confirm.
9. Low. Back corte is intermediate here; de Boer lists it PreBronze, ballroomdancers.com intermediate bronze. Defensible either way.

No wrong foot, wrong timing or misnamed figure found.
