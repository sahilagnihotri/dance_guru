# distance-research notes

## 2026-12-04 distance-research: DG-87 ballroom tango distances from web sources

Sahil said to use the internet in place of a teacher for now. Read only: no code edited. Every number below is
either quoted from a source, derived from a quoted proportion (arithmetic shown), or marked unsourced.

### The repo's dancers (measured from the code)

- HumanRig.leader: thigh 0.429 + shin 0.459 + ankleHeight 0.086 = hip joint height 0.974 m.
- HumanRig.follower: 0.410 + 0.466 + 0.071 = 0.947 m.
- BodyDimensions.default (the solver): thigh 0.45 + shin 0.43 + ankleHeight 0.08 = 0.96 m, pelvisHeight 0.95.
- Stature is not stored. Estimated from ANSUR II trochanterion height / stature (computed below):
  leader 0.974 / 0.5128 = 1.90 m, follower 0.947 / 0.5190 = 1.82 m. Tall dancers (Quaternius superhero models).

### Anthropometry measured from ANSUR II (US Army 2012, public CSVs)

Downloaded https://tools.openlab.psu.edu/publicData/ANSUR_II_MALE_Public.csv (4082 rows) and
..._FEMALE_Public.csv (1986 rows) into $TMPDIR and computed means with python3 (pstdev in brackets), mm:

| measure | male | female |
|---|---|---|
| stature | 1756 (69) | 1628 (64) |
| waistdepth | 238 (35) | 213 (31) |
| buttockdepth | 246 (26) | 233 (24) |
| chestdepth | 254 (26) | 247 (27) |
| footlength | 271 (13) | 246 (12) |
| balloffootlength (heel to ball) | 201 (10) | 182 (10) |
| trochanterionheight | 901 (49) | 845 (45) |
| hipbreadth | 346 (24) | 354 (27) |
| bideltoidbreadth | 510 (33) | 450 (29) |
| foot / stature (mean ratio) | 0.1544 | 0.1513 |
| trochanterion / stature | 0.5128 | 0.5190 |
| ball of foot / foot length | 0.741 | 0.739 |

Scaled to the rig: leader foot 0.1544 x 1.90 = 0.293 m, follower 0.1513 x 1.82 = 0.276 m.

### Ballroom sources found (quoted)

- [G] Garza, rounddancing.net, https://rounddancing.net/dance/articles/guest/garza/tango.html :
  "Feet are flat, with right foot 2-3 inches back, so toe of right foot is level with middle of left foot."
  "Feet are turned 1/8 to the left."
- [H] Hilton, rounddancing.net, https://rounddancing.net/dance/articles/guest/hilton/tango.html :
  "The right foot is placed a few inches back so that the right toe is level with the left instep".
  "The hold is very compact with the woman further into the man's right side." "It will also put the partners
  into a position where their knees and thighs are touching". "In tango, there is somewhat of a wider base
  because the weight is between the feet."
- [F] Finch, https://rounddancing.net/dance/articles/guest/finch/advancedtango.html : "the ball of the right foot
  is at the instep of the left foot." "The hold is more compact, with Lady slightly more to Man's right side."
  No step sizes.
- [P] Pytlik, Delta Dance, https://delta.dance/2021/11/complex-simplicity-of-tango/ : "a Tango close is to place
  the ball of the right foot into the curve of the instep of the left foot", "roughly 2cm (1 inch) from the left
  foot" (reads as the gap between the feet, not the fore and aft offset). Moore as cited: "allow the ball of the
  moving foot to skim the floor until it passes the standing foot." No step length.
- [B] Blackford, https://www.rounddancing.net/dance/articles/guest/blackford/dancingtango.html : "tango is danced
  more compact and small and reduces the stride -- no big steps." "The right foot should close slightly back for
  both the man and the woman". "The woman is slightly more to the right side of the man." "The man has the woman
  well between his knees."
- [Y] Yoshida et al. 2022, Frontiers in Sports and Active Living, champion waltz couple,
  https://frontiersin.org/articles/10.3389/fspor.2022.941042/full : closed hold "with overlapping of only the right
  half of the body; the pelvis, thighs, arms, and hands of male and female partners remain in contact." Step length
  is "the distance between the right and left ankle positions on a horizontal plane" at its maximum. Waltz, control
  males (173.4 cm): 0.66 to 0.91 m, 75.9 to 103.3 % of leg length; control females (161.2 cm): 0.57 to 0.95 m;
  champion male (183 cm): 0.65 to 1.11 m. Waltz only, no tango.
- [W1] Wikipedia, Glossary of partner dance terms, https://en.wikipedia.org/wiki/Glossary_of_partner_dance_terms :
  "the bodies are also offset about a half body width such that each person has their partner on their right side".
- [W2] Wikipedia, Promenade position, https://en.wikipedia.org/wiki/Promenade_position : "the leader's right hip and
  the follower's left hip in contact at the point of the "V"" and "the leader's left side and the follower's right
  side slightly open."
- [C] CSULB (via search summary only, PDF not opened): partners offset "so their right foot is between their
  partner's feet". https://home.csulb.edu/~kwest/wido/latins/cha-partner.pdf
- [D] de Boer charts: rock turn http://dance.djurredeboer.nl/standard/tango/rock_turn.html man "LF to side &
  slightly back", "LF back, small step, turning shoulders strongly to R", "RF closes to LF, slightly behind";
  lady "RF fwd, small step, R side leading". Progressive link
  http://dance.djurredeboer.nl/standard/tango/progressive_link.html "RF to side & slightly back". No metres.
- [S] Scientific American / Science Buddies, https://www.scientificamerican.com/article/bring-science-home-estimating-height-walk/ :
  "if you divide a person's step length by their height, the ratio value you get is about 0.4" (range "about 0.41
  to 0.45"). Normal walking, not dance.

Not found: any ISTD, WDSF, Moore, Howard, Hearn or de Boer number in metres or inches for walk length, hold
distance or promenade offsets. The ISTD and Moore texts are not online (Scribd copy truncated, two roundalab and
CSULB PDFs came back as binary through WebFetch, and curl to those hosts failed TLS verification in the sandbox).

### Per constant

Rig figures: leader leg 0.974 m, stature about 1.90 m, foot 0.293 m; follower 0.947, 1.82, 0.276.

| constant | current | sourced or derived (m) | source | confidence | recommendation |
|---|---|---|---|---|---|
| CLOSE_BACK | 0.05 | 0.051 to 0.076 (2 to 3 in). Ball to instep derived: (0.741 minus 0.5) x foot = 0.071 leader, 0.066 follower; 0.065 / 0.059 for ANSUR mean feet | [G] number; [H][F][P] proportion | sourced number | Raise to 0.06 to 0.065: the middle of the sourced 2 to 3 in and of the ball to instep derivation. 0.05 is at the bottom edge. |
| close test band 0.03 to 0.08 | 0.03 to 0.08 | 0.051 to 0.076 | [G] | sourced number | Tighten the lower bound to 0.045 (2 in less rounding); keep 0.08 as the top. 0.03 admits a close the sources call a plain close. |
| hold D (fore and aft, paired feet) | 0.32 | pelvis centre separation at front contact = (waist depth M + F)/2 = 0.226 ANSUR, 0.248 scaled to the rig (x1.082, x1.118); buttock depth gives 0.240 / 0.26 | [Y][H][B] contact; ANSUR proportion | derived from proportion | Real hold has pelvis and thighs touching, so 0.32 is 7 to 9 cm wider than contact. Try 0.26 to 0.28; the 0.06 m leg clearance rule is stricter than real dancers, whose thighs touch, so whether to loosen it near the hold is a decision for Sahil. |
| OX (feet offset) | 0.06 | must stay under the stance width (feet 0.12 apart here) for "right foot between partner's feet"; 0 < OX < 0.12 | [C] rule | sourced rule, no number | Keep 0.06 (the midpoint of what the rule allows). |
| hold torso offset (DG-72) | none, bodies follow feet (0.06) | "half a body width": half hip breadth 0.173 M / 0.177 F (ANSUR), 0.187 / 0.198 scaled; half bideltoid 0.255 / 0.225 | [W1], tango "more to the right" [F][H][B] | derived from proportion | Yes, give it its own parameter: a half body width offset of about 0.15 to 0.19 m cannot come from the feet without breaking the feet-between rule. Start at 0.15 and check the hands. |
| PP_L (follower L from leader R) | (0.17, 0.36), 0.40 apart | hips touch at the point of the V, so his right foot and her left foot sit under touching hips: about hip joint gap 0.10 to 0.20 apart | [W2] | derived from proportion, loose | The sources put these feet much closer than 0.40. Tighten only as far as leg clearance allows; teacher check stays. |
| PP_R (follower R from leader L) | (0.26, 0.33), 0.42 apart | open side "slightly open"; no number | [W2] | unsourced | Keep. Keep PP_R wider than PP_L, which the open side needs. |
| WALK | 0.30 (ankle to ankle at landing) | normal walking step 0.41 to 0.45 x stature = 0.78 to 0.86 leader, 0.75 to 0.82 follower; waltz control 0.66 to 0.91 (75 to 103 % leg); tango "no big steps" | [S][Y][B] | unsourced for tango (bounds only) | 0.30 is 0.31 leg lengths, about 40 % of a normal walking step. Plausible for "compact" but nothing decides it. Keep until a teacher; if it looks shuffled, 0.35 to 0.40 stays well under every bound. |
| first walk from closed feet | LF moves 0.25 | follows WALK and CLOSE_BACK: travel = WALK minus CLOSE_BACK, so the step length is 0.30 like every walk | gait definition [Y] "distance between the right and left ankle" | derived | Keep the definition (measured from the standing foot); it changes only with WALK and CLOSE_BACK. |
| link step 1 (0.10 m forward) | 0.10 | "very small" (ballroom-research [I]); no number | [D], [I] | unsourced | Keep. |
| link step 2 and promenade steps (0.30 side, 0.25 forward and across) | as listed | no number | [D] | unsourced | Keep. Note measured travel on promenade step 4 is 0.74 m for both partners on a quick. |
| rock turn step 2 (side and slightly back), ankle separation 0.30, travel 0.49 | as listed | "slightly back": no number | [D] | unsourced | Keep. |
| rock turn step 4 small step back | 0.12 | "small step"; 0.12 is 0.41 of the rig's foot | [D] | unsourced | Keep. |
| rock turn step 6 side | 0.10 | no number | [D] | unsourced | Keep (DG-100 owns its finish). |
| stance width (implicit, feet 0.12 apart) | 0.12 | tango "somewhat of a wider base"; rig hip joints 0.228 apart | [H] | unsourced | Not a constant today. Note only. |

### Measured step sizes in the generated JSON (python over Resources/steps/ballroom/*.json)

Max foot travel per movement, leader / follower, and ankle separation after it:
- walks: 0.25 / 0.25 (sep 0.32), 0.60 / 0.60 (0.32), link 0.40 / 0.40 (0.14), 0.08 / 0.20, PP 0.30 / 0.22 (sep 0.49 / 0.40),
  0.74 / 0.74, 0.43 / 0.61, close 0.08 / 0.20 (sep 0.13).
- rock turn (after the walk): 0.60 / 0.57, 0.49 / 0.27, 0.00 / 0.21, 0.12 / 0.12, 0.51 / 0.49, 0.26 / 0.54, close 0.04 / 0.38.
- back corte: 0.30 / 0.30, 0.43 / 0.51, 0.22 / 0.54, 0.27 / 0.20.
- open reverse turn: 0.19 / 0.26, 0.39 / 0.27, 0.41 / 0.33, 0.42 / 0.38, 0.14 / 0.55, 0.31 / 0.29.

### Caveats

- The stature of the rig is inferred from hip joint height through the ANSUR trochanterion ratio; the
  trochanterion sits near, not exactly at, the hip joint centre.
- Garza's two clauses disagree on a 0.27 m foot (toe level with the middle would be about 0.13 m back, not 2 to 3
  in). "Toe" there most likely means the ball; I used the inch figure as the number.
- No dance source gives a walk length, hold distance or promenade spacing in units. DG-87 stays open for a teacher
  on those; CLOSE_BACK and the close band are now sourced.
