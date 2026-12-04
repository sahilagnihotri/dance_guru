# research-ballroom: web research rulings (2026-12-04)

Sahil asked for best guesses from internet research in place of a teacher. Read only; no code changed.
Every quote below was fetched on 2026-12-04. Confidence is mine.

## DG-149 rock turn, leader movement 1

What the app does: the preceding LF walk lands on the right foot's line (walk_rock, "LF fwd in CBMP"), so his
RF starts 5 cm behind the LF heel on the same track and step 1 goes to a track 0.16 m right of the LF.

Sources:
- Dance Central, tango walk: "Man: In Tango Walk, LF steps in line of RF, in CBMP (not across RF)."
  https://www.dancecentral.info/ballroom/international-style/tango/walk/
- ballroomdancers.com (walk to promenade): "When curving to the left, a typical error is to place the left foot
  walk across the track of the right foot." Also: "delaying the moving foot from below the knee for as long as the
  music will allow," "thus requiring a quicker movement of the foot into position."
  https://ballroomdancers.com/Dances/info.asp?sid=260
- Dance Central, rock turn: prep "S (1 walk) on LF fwd", step 1 "S: RF fwd | DW | H | slight CBM", "This step is
  straight." https://www.dancecentral.info/ballroom/international-style/tango/rock-turn/
- The 0.5 staccato bound is the movement audit's own choice (agent-notes/movement-audit.md item 9), not a number
  from any source; the sources only say "delay, then move quickly".

Ruling: keep the start mark (it is sourced: LF in line with RF, not across). Allow the clock ease and a moving
fraction up to 0.52 for rock.turn leader movement 1 only (0.510 measured). A 1 percent change in the moving share
is not visible; the 3.90 mm acceleration spike is. Confidence medium.

## DG-138 crosses: lift over or not

Sources:
- Hilton (ballroom tango): "Dancers generally keep their feet close to the floor as they walk, the ankles and
  knees brushing as one leg passes the other." "Each foot is picked up and placed deliberately."
  https://rounddancing.net/dance/articles/guest/hilton/tango.html
- Dance Central walk: "Don't lift too high, too much." "Just need to break contact and lift."
- ballroomdancers.com: "the feet are liftend [sic] slightly off the floor".
- Argentine: "let your free leg hang loose, foot touching the floor"; "Collection is the bringing together of the
  two feet, side by side." https://www.argentinetangosoutheast.co.uk/tango-lexicon.html
- Front ocho: "Followers should keep their feet and legs together as they pivot." "the free foot should
  immediately be brought next to the working leg." The front cross is across "the line between the partners",
  not the standing foot. https://fredosaurus.com/tango/front-ocho/
- Cruzada end: "Position with follower left locked in front of right with weight on left."
  https://fredosaurus.com/?p=83
- Ordinary walking: minimum toe clearance about 1.29 cm (Winter, cited secondhand), 0.85 to 3.5 cm across
  studies (search summary only, not opened).

Ruling: no higher lift while crossing. Keep feetLiftPerStyle (0.015 Argentine, 0.03 ballroom); a 0.05 m lift over
the standing foot has no support. Real feet pass side by side, ankles brushing, then pivot or step. Fix the path:
the free foot goes beside the standing foot (centreline gap at least 0.045, ankles touching is about 0.09) and
crosses the standing foot's line only once its heel is past the standing toe (forward) or its toe past the
standing heel (back). Where the foot ends locked in a charted cross (cruzada, the back corte or sanguchito
marks), real feet do touch: keep those landings as named exemptions with that reason, but the route in must still
come from beside. For the 19 "marks" movements, move the mark to touching distance (gap 0.045 to 0.06) unless it
is a charted lock. Confidence medium for "no lift over"; low for the exact geometry.

## DG-150 follower's toe release in the backward walk

Sources:
- Dance Central walk: "Lady: when stepping back on either foot, do toe release for front foot." "LF front toe
  lifted (toe release) when weight is fully on RF." "Heel goes down as front foot passes."
- Foot floor angle at initial contact in typical gait: 18.7 +/- 2.8 deg (children; Foot 2018, PubMed 30326414,
  search summary only).
- No source gives a degree value for a tango toe release.

Ruling: 15 deg, accept up to 20. A toe release only lifts the toe off the floor; 25 deg is more than an ordinary
walking heel strike and reads as a show heel. Fix her level by her stride (DG-117) first, then lower the toe room.
Confidence low.

## DG-119 CBM torso timing

Sources:
- "The body and the leg must move at the same time, and not one after the other."
  https://en.wikipedia.org/wiki/Contra_body_movement
- "Because the rotation is set up as the step is taken, CBM gives a turn its momentum before the turn even
  begins." "Late rotation kills the turn's momentum." https://www.ballroompages.com/glossary/cbm/
- Garza: "Footwork is staccato (sharp), body is legato (fluid)."
  https://rounddancing.net/dance/articles/guest/garza/tango.html
- Finch: "In smooth dances, turns occur between feet." https://rounddancing.net/dance/articles/guest/finch/turns.html

Ruling: keep f91ef00 (torso 0.18 / 0.47 against body floor 0.19 / 0.50). The torso follows the legato body, not
the staccato foot. Drop the 35 percent target. Test instead: the torso's share of the turn within 0.10 of the body
floor share at t 0.25 and 0.5. Confidence medium.

## DG-120 ballroom pivot timing

Sources: Finch above ("turns occur between feet" in smooth dances); Dance Central rock turn gives turns "between
1-3" and "between 4-6". Argentine: pivot on the weighted foot, then step (agent-notes/feet.md sources).

Ruling: ballroom keeps turning the foot with the weight shift (no early pivotEnds). Argentine keeps pivotEnds 0.3.
Head angles and the 0.25 beat snap: no source found, still open. Confidence medium for ballroom pivot.

## DG-117 stride, leader forward against follower backward

Source: "Thus the person moving backward, whether lady or man, steps slightly later then the person moving
forward," "and as this is accomplished the backward stride of the follower will perfectly match the forward
stride of partner." https://www.rounddancing.net/dance/articles/guest/fisher/anintroductionleadandfollow.html

Ruling: ratio 1.0. Her backward step equals his forward step (WALK 0.30 m, within 0.02 m) on every walk; her walks
mv1 0.38 m should drop to about 0.30. Confidence medium high.

## DG-140 and DG-141 heel and toe angles, pitch rate

- Forward steps are heel leads (Hilton, Finch: "beginning with the heel and then the edge of the ball of foot
  rolling onto the whole foot"). Dance Central: "Extend foot, heel comes down gradually ... do not drop heel too
  quickly."
- No source gives degrees for tango heel leads or toe releases. Gait reference: about 19 deg foot floor angle at
  initial contact (above). Suggest heel lead and toe release at most 20 deg; the -25 deg heel room on the trailing
  ball is inside ordinary walking push off, keep it. Confidence low.
- Pitch rate: no source found with a number. The 4 deg per 0.01 beat bound is about 870 deg/s at 130 bpm. Keep it
  as a pin and label it unsourced. Confidence low.

## DG-143 partner leg spacing

Sources:
- Hilton (ballroom tango hold): "their knees and thighs are touching, or at least very close to each other."
- Close embrace: "each has their right foot in between the feet of their partner", "chest-to-chest in full or
  partial body contact." https://en.wikipedia.org/wiki/Close_embrace

Ruling: keep them exempt; do not move marks. Real legs come closer than 6 to 7 cm (they touch), so the 0.072 m
margin is a render safety margin, not a dance rule. All five are above the 0.06 m rule. Confidence medium.
