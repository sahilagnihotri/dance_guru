"""Authoring aid for the ballroom (International) tango figures, DG-66.
Usage: python3 scripts/content/author_steps_ballroom.py Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps
The JSON files are the source of truth; rerun this only when changing these figures, then run the DanceGuruKit tests.
Facts and sources: agent-notes/ballroom-research.md.

Frame: the leader faces +y at angle 0 (diagonal to wall, DW), the follower faces them at 180, +x is the leader's
right, angles grow counterclockwise, so a turn to the left is positive. A foot facing angle a points along
(-sin a, cos a); the dancer's right is (cos a, sin a).

Hold: closed and offset. Each partner's right foot sits between the partner's feet, so the follower stands
0.06 m to the leader's right and 0.32 m in front, closer than the 0.35 m of the Argentine close embrace. With the
feet closed the leader's right is CLOSE_BACK behind the left and the follower's left the same in front of the
right (see the constants below for sources).

Partnering rule: in a closed hold the leader's left foot is paired with the follower's right and the leader's right
with the follower's left. Each follower foot is placed from its paired leader foot in the couple frame (the leader's
facing), so the two always step together and the shape follows the leader through a turn. In promenade position
the follower faces a quarter turn to the leader's left and the pair offsets change."""
import json, math, os, sys

import foot_routes


def r3(v):
    v = round(v, 3)
    return 0.0 if v == 0 else v


def foot(p, a):
    return {"pos": [r3(p[0]), r3(p[1])], "angle": r3(a)}


def fw(a):
    """The unit vector a foot facing angle a points along."""
    r = math.radians(a)
    return (-math.sin(r), math.cos(r))


def rt(a):
    """The dancer's right when facing angle a."""
    r = math.radians(a)
    return (math.cos(r), math.sin(r))


def add(p, *terms):
    """p plus each (scale, vector) term."""
    x, y = p
    for s, v in terms:
        x += s * v[0]
        y += s * v[1]
    return (x, y)


def local(p, a, side, ahead):
    """The point `side` metres to the right of p and `ahead` metres in front, for a dancer facing a."""
    return add(p, (side, rt(a)), (ahead, fw(a)))


# Closed position, tango stance: the leader's right foot closes slightly behind the left and the follower's left
# slightly in front of the right (de Boer, rock turn step 7: "RF closes to LF, slightly behind" and "LF closes to
# RF, slightly in front", http://dance.djurredeboer.nl/standard/tango/rock_turn.html), the ball of the right at
# the instep of the left (https://rounddancing.net/dance/articles/guest/finch/advancedtango.html). Garza gives the
# number: "right foot 2-3 inches back, so toe of right foot is level with middle of left foot"
# (https://rounddancing.net/dance/articles/guest/garza/tango.html), 0.051 to 0.076 m. Toe of the right level with
# the middle of the left, on ANSUR II foot lengths (ball of foot at 0.741 of the length, mid foot at 0.5), is 0.071 m
# for the leader's 0.293 m foot and 0.066 m for the follower's 0.276 m foot (agent-notes/distance-research.md).
# 0.065 m sits inside both. The follower's paired left follows the leader's right, so it lands the same 0.065 m in
# front of their right. A teacher check is still welcome (DG-87).
CLOSE_BACK = 0.065
# Closed hold, follower's foot from the leader's opposite foot. OX is source derived: each partner's right foot
# sits between the partner's feet (https://en.wikipedia.org/wiki/Close_embrace, and "the bodies are also offset
# about a half body width", https://en.wikipedia.org/wiki/Glossary_of_partner_dance_terms), and with the feet
# 0.12 m apart that puts the follower's feet 0.06 m to the leader's right of his.
# D: the sources put real partners closer. Thighs and pelvis touch
# (https://frontiersin.org/articles/10.3389/fspor.2022.941042/full, and "their knees and thighs are touching",
# https://rounddancing.net/dance/articles/guest/hilton/tango.html), which on ANSUR II waist depths gives about
# 0.25 m between pelvis centres on this rig, so D near 0.26 to 0.28 m. This rig cannot take that under the 0.06 m
# leg clearance rule (LegClearanceTests): measured on 2026-12-04, D 0.28 brings the closest leg approach to 0.027 m
# (rock turn) and 0.031 m (promenade link), and D 0.30 to 0.046 m (promenade link) and 0.047 m (rock turn close).
# So D stays 0.32 m, the closest the rule allows, until Sahil decides whether ballroom may break the rule
# (thighs that touch) or a teacher checks it (DG-87).
OX, D = 0.06, 0.32
# Promenade: follower's left from the leader's right, leader frame at angle 0. Moved out from (0.14, 0.34) when the
# link's quarter turn was finished on link step 2 (DG-88): with the follower's feet already at 90 there, their left
# knee came to 0.054 m of the leader's right thigh mid step. At (0.17, 0.36) the closest approach is 0.061 m.
# Sources give only a loose bound: the leader's right hip and the follower's left hip touch at the point of the V
# (https://en.wikipedia.org/wiki/Promenade_position), which puts his right foot and her left foot about 0.10 to
# 0.20 m apart. PP_L is 0.40 m apart and cannot come closer under the 0.06 m leg clearance rule, see D above. PP_R
# is unsourced beyond "slightly open" (same page) and stays wider than PP_L. Teacher check (DG-87).
PP_L = (0.17, 0.36)
PP_R = (0.26, 0.33)                # promenade: follower's right from the leader's left


class Couple:
    """Tracks both dancers' feet. Each move steps the free feet; the weighted foot only ever pivots."""

    def __init__(self):
        self.m = {"left": (-0.06, 0.0), "right": (0.06, -CLOSE_BACK)}
        self.f = {}
        self.ma = {"left": 0.0, "right": 0.0}
        self.fa = {"left": 180.0, "right": 180.0}
        self.mw, self.fw = "right", "left"
        self.mt, self.ft = 0.0, 180.0
        self.pa = 0.0                      # the couple frame the follower's feet were last paired in
        self.f["left"] = self.partner("right", 0)
        self.f["right"] = self.partner("left", 0)
        self.moves = []
        self.start = self.poses()

    def partner(self, leader_foot, a, pp=False):
        """Where the follower's paired foot goes for the leader's foot, with the couple facing a."""
        p = self.m[leader_foot]
        if pp:
            off = PP_L if leader_foot == "right" else PP_R
            return local(p, a, off[0], off[1])
        return local(p, a, OX, D)

    def poses(self, mpivot=0.0, fpivot=0.0):
        return ({"left": foot(self.m["left"], self.ma["left"]), "right": foot(self.m["right"], self.ma["right"]),
                 "weight": self.mw, "torso": r3(self.mt), "pivot": r3(mpivot)},
                {"left": foot(self.f["left"], self.fa["left"]), "right": foot(self.f["right"], self.fa["right"]),
                 "weight": self.fw, "torso": r3(self.ft), "pivot": r3(fpivot)})

    def move(self, beats, leader_to=None, a=0.0, weight=True, torso=None, follower_angle=None, follower_torso=None,
             pp=False, pair_a=None, follower_to=None, cue=("", ""), via=None, collect=None):
        """The leader's free foot steps to leader_to (or stays where it is when None) with the couple facing a.
        The follower's paired foot follows by the partnering rule, in the couple frame pair_a when given (a turn
        the follower takes ahead of the leader), or at follower_to when given (a figure such as the open reverse
        turn that places each foot from the couple's centre). Both standing feet pivot to the new facing.
        `via` and `collect` are the movement's optional foot routes, {"leader": ..., "follower": ...} with
        either key left out: floor points the moving foot passes through in order, and False to skip the
        collect point beside the standing foot (Movement.via and Movement.collect in Step.swift, DG-96)."""
        mfree = "left" if self.mw == "right" else "right"
        ffree = "left" if self.fw == "right" else "right"
        mstand, fstand = self.mw, self.fw
        fa = (a + 180) if follower_angle is None else follower_angle
        mpivot = a - self.ma[mstand]
        fpivot = fa - self.fa[fstand]
        if leader_to is not None:
            self.m[mfree] = leader_to
        self.ma = {"left": a, "right": a}
        self.fa = {"left": fa, "right": fa}
        if follower_to is not None:
            self.f[ffree] = follower_to
        else:
            self.f[ffree] = self.partner(mfree, a if pair_a is None else pair_a, pp)
        self.pa = a if pair_a is None else pair_a
        if weight:
            self.mw, self.fw = mfree, ffree
        self.mt = a if torso is None else torso
        self.ft = fa if follower_torso is None else follower_torso
        l, f = self.poses(mpivot, fpivot)
        self.moves.append((beats, l, f, cue[0], cue[1], via, collect))

    def check_free_foot_is_paired(self):
        assert self.m["left"] != self.m["right"]


def step(id, level, name, notes, couple, turned=None):
    beat = 0
    movements = []
    for beats, l, f, cl, cf, via, collect in couple.moves:
        m = {"start_beat": beat, "beats": beats, "leader": l, "follower": f, "cue": {"leader": cl, "follower": cf}}
        if via:
            m["via"] = {role: [[r3(x), r3(y)] for x, y in pts] for role, pts in via.items()}
        if collect:
            m["collect"] = dict(collect)
        movements.append(m)
        beat += beats
    s = {"schema_version": 1, "id": id, "dance": "ballroom", "style": "ballroom.tango", "level": level,
         "name": name, "embrace": "close", "reviewed": False, "teaching_notes": notes,
         "start": {"leader": couple.start[0], "follower": couple.start[1]}, "movements": movements}
    if turned is not None:
        s["ends_turned_by"] = turned
    return s


def dump(obj):
    # One pose per line, like author_steps.py.
    def p(x):
        return json.dumps(x, ensure_ascii=False)
    lines = ["{"]
    for k in ["schema_version", "id", "dance", "style", "level", "name", "embrace", "ends_turned_by", "reviewed"]:
        if k in obj:
            lines.append(f'  "{k}": {p(obj[k])},')
    lines.append('  "teaching_notes": [')
    lines.append(",\n".join(f"    {p(n)}" for n in obj["teaching_notes"]))
    lines.append("  ],")
    lines.append('  "start": {')
    lines.append(f'    "leader":   {p(obj["start"]["leader"])},')
    lines.append(f'    "follower": {p(obj["start"]["follower"])}')
    lines.append("  },")
    lines.append('  "movements": [')
    ms = []
    for m in obj["movements"]:
        ms.append("\n".join([
            f'    {{"start_beat": {p(m["start_beat"])}, "beats": {p(m["beats"])},',
            f'     "leader":   {p(m["leader"])},',
            f'     "follower": {p(m["follower"])},',
            f'     "cue": {p(m["cue"])}'] + [f'     "{k}": {p(m[k])}' for k in ["via", "collect"] if k in m]
        ).replace("\n     \"via\"", ",\n     \"via\"").replace("\n     \"collect\"", ",\n     \"collect\"") + "}")
    lines.append(",\n".join(ms))
    lines.append("  ]")
    lines.append("}")
    return "\n".join(lines) + "\n"


S, Q = 2, 1                        # slow and quick in app beats (4/4 reading: slow 2 beats, quick 1)
# Stride of a tango walk, ankle to ankle at landing. Not sourced as a number: tango is compact with "no big steps"
# (https://www.rounddancing.net/dance/articles/guest/blackford/dancingtango.html). Bounds only: a normal walking
# step is 0.41 to 0.45 of stature, 0.78 to 0.86 m for the leader
# (https://www.scientificamerican.com/article/bring-science-home-estimating-height-walk/), and a waltz step at its
# widest is 76 to 103 % of leg length (https://frontiersin.org/articles/10.3389/fspor.2022.941042/full). 0.30 m is
# 0.31 of the leader's leg, well under both. Teacher check (DG-87). Step length is measured ankle to ankle (same
# Frontiers paper), so the first walk from closed feet travels WALK minus CLOSE_BACK and lands the same 0.30 m step.
WALK = 0.30
LOD = fw(45)                       # line of dance from a DW facing: diagonally forward to the leader's left


def side_of(p, a):
    """How far p lies to the right, for a dancer facing a (from the origin)."""
    v = rt(a)
    return p[0] * v[0] + p[1] * v[1]


def ahead_of(p, a):
    """How far p lies ahead, for a dancer facing a (from the origin)."""
    v = fw(a)
    return p[0] * v[0] + p[1] * v[1]


def frame_point(a, side, ahead):
    """The point with these frame coordinates, facing a."""
    return add((0.0, 0.0), (side, rt(a)), (ahead, fw(a)))


def stride_to(stand, track, a, sign):
    """Where a walk lands that goes WALK from the standing foot, ankle to ankle, on the moving foot's own track
    (its distance to the side, facing a): sign 1 for a forward walk, -1 for a backward one (DG-117)."""
    s = side_of(track, a) - side_of(stand, a)
    return frame_point(a, side_of(track, a), ahead_of(stand, a) + sign * math.sqrt(WALK * WALK - s * s))


def about_centre(c, p, a):
    """The leader's landing p moved so that a turn of the hold to the couple frame a goes about the couple's
    centre: the leader takes half the change in the (OX, D) offset one way and the follower's paired foot the
    other half. The turn is measured from the frame the follower was last paired in (Couple.pa)."""
    was, now = local((0.0, 0.0), c.pa, OX, D), local((0.0, 0.0), a, OX, D)
    return add(p, (0.5, (was[0] - now[0], was[1] - now[1])))


# Walks curve left (DG-97): de Boer's LF walk faces LOD after "1/8 to L before step 1", and "Over consecutive LF
# and RF Walks, more or less gradual turn may be made" (http://dance.djurredeboer.nl/standard/tango/walk_LF.html).
# Dance Central's progressive link: "Walks naturally curve to left", so after two walks begun facing DW the man's
# feet point along LOD (https://www.dancecentral.info/ballroom/international-style/tango/progressive-link/).
# The eighth is spread over the two walks, half on each.
WALK_CURVE = (22.5, 45.0)


def walks(c):
    """LF walk and RF walk, slow slow, curving an eighth to the left from DW to LOD.

    The LF walk is "LF fwd in CBMP", lady "RF back in CBMP" (de Boer, walk_LF.html above, DG-99): his left lands
    on his right foot's line in the new facing, and the hold is not turned on this step (pair_a stays the start's
    frame), so her right lands on her left foot's line the same way. Turning the hold here as well swung her right
    0.145 m to her right of that line. On the RF walk each partner steps WALK on their own track (below)."""
    a = WALK_CURVE[0]
    r = c.m["right"]
    c.move(S, frame_point(a, side_of(r, a), ahead_of(r, a) + WALK), a=a, pair_a=c.pa, cue=("Walk forward with your left, heel first, curving left",
                                               "Walk back with your right, ball then heel, curving left"))
    # The RF walk: his right goes WALK forward from his left and her left WALK back from her right, ankle to
    # ankle, each on its own track in the new facing. "The backward stride of the follower will perfectly match
    # the forward stride of partner" (Fisher, https://www.rounddancing.net/dance/articles/guest/fisher/anintroductionleadandfollow.html,
    # ruling in agent-notes/research-ballroom.md, DG-117). Turning the hold about the couple's centre here, as
    # before, gave him 0.265 m and her 0.38 m, and her pelvis rose and fell about twice as much as his. Placed
    # this way her left lands exactly where the start's (OX, D) offset puts it from his right, so the hold has not
    # turned (pair_a stays the start's frame) and the paired feet stay 0.326 m apart, as before. The hold's eighth
    # is taken on link step 2, where the follower's feet go to their promenade places in any case; link step 1 is
    # in CBMP and keeps the frame, so her right lands on her left's line as his left lands on his right's.
    a = WALK_CURVE[1]
    c.move(S, stride_to(c.m["left"], c.m["right"], a, 1), a=a, pair_a=c.pa,
           follower_to=stride_to(c.f["right"], c.f["left"], a + 180, -1),
           cue=("Walk forward with your right, right side leading, finishing the curve to the left",
                "Walk back with your left, left side leading"))


# Link step 1, (how far his left lands past his right foot's line, 0 being on it; how far ahead of his leading
# foot), by where the link starts (DG-138). Neither size is sourced: de Boer gives "LF fwd in CBMP", and CBMP is
# "on or across" the standing foot's line (de Boer side_step.html). Measured with the solver (OwnFeetClearanceTests,
# 0.045 m between centrelines; ClearanceMarginTests, 0.072 m) on 2026-12-05:
# - after the RF walk (the walks figure) his left comes from behind his right. On the line at 0.13 ahead it ended
#   with its heel 0.12 m over his right toe (0.000 m). 0.06 m across clears it (and the follower's paired right);
#   the legs stay 0.0886 m. 0.03 to 0.12 m ahead makes no difference there.
# - from closed feet (the closed promenade figure) his left starts beside his right, so any crossing puts its path
#   through his right toe (0.000 to 0.003 m at 0.03 and 0.06 across). On the line it has to land clear of the toe
#   lengthwise: 0.30 m ahead gave 0.0714 m to her legs, 0.32 m 0.0807 m and cleared both partners' link steps 1
#   and 2, 0.35 m 0.0599 m. But at 0.32 his pelvis moved 0.140 m over the figure (FeetMotionTests pins 0.042) and
#   the move aside on link 2 jerked, so it stays 0.13 on the line, a held OwnFeetClearanceTests row. DEFER(DG-138)
LINK1_AFTER_WALK = (0.06, 0.13)
LINK1_FROM_CLOSED = (0.0, 0.13)
# Link step 2 is placed from where step 1 would land this far ahead (the same 0.13 for both, so step 2 is where it
# was before link1 had two sizes).
LINK2_FROM = 0.13


def link_and_promenade(c, link1):
    """Progressive link (QQ) into promenade position, then the closed promenade (SQQS) back to closed."""
    # Link 1 keeps the facing the couple has (no turn, de Boer and Dance Central), LOD after the curving walks.
    # "LF fwd in CBMP", lady "RF back in CBMP" (de Boer progressive_link.html, DG-99): measured in that frame the
    # left lands on or across the standing right foot's line (it was 0.10 m to the left of it), `link1` ahead of
    # the leading foot (with the feet closed the right is CLOSE_BACK behind the left): see LINK1_AFTER_WALK. The
    # hold keeps its frame, so the follower's right lands on or across her left foot's line too.
    a1 = c.ma[c.mw]
    l1 = frame_point(a1, side_of(c.m["right"], a1) + link1[0],
                     max(ahead_of(c.m["left"], a1), ahead_of(c.m["right"], a1)) + link1[1])
    c.move(Q, l1, a=a1, pair_a=c.pa, cue=("Small step forward with your left across your body",
                             "Small step back with your right across your body"))
    # Link 2: the leader's right goes to the side and a little back; the follower's left goes to the side and a
    # little back, so the couple opens into promenade position. The follower's quarter turn right is complete on
    # this step (de Boer, http://dance.djurredeboer.nl/standard/tango/progressive_link.html: a quarter turn
    # between 1 and 2), so their feet face 90 here, not the 135 of a turn still in progress.
    # Facing DW (angle 0) on link 2, so after the walks the leader's feet turn the eighth back to the right here
    # (Dance Central: step 2 "Facing DW"). The right lands 0.18 m to the right of the left and 0.08 m behind it.
    l1_link2 = frame_point(a1, side_of(c.m["right"], a1) + link1[0], ahead_of(l1, a1) - link1[1] + LINK2_FROM)
    c.move(Q, local(l1_link2, 0, 0.18, -0.08), torso=-15, follower_angle=90, follower_torso=110, pp=True,
           cue=("Right foot to the side and a little back, turn your body right to open",
                "Start turning right into promenade, left foot to the side and a little back"))
    closed_promenade_steps(c, 0, add(c.m["left"], (0.30, LOD)))


def closed_promenade_steps(c, base, l1, follower_to=None, route=None, across=None):
    """The closed promenade (S Q Q S) from promenade position with the leader's feet facing `base`: his left to
    the side in PP to l1, right forward and across, left to the side and a little forward as the follower turns
    a quarter left to face him, right closes. Every placement is the one the walks and the closed promenade
    figure have always used, turned by `base` (0 for them, so their JSON is unchanged). `route(c, k)` gives step
    k's (via, collect), or None for the solver's own route. `across`, when given, places step 2's right from his
    left (to his right, ahead) instead of 0.25 m along the line of dance."""
    r = route or (lambda c, k: (None, None))
    lod = fw(base + 45)
    v, k = r(c, 0)
    c.move(S, l1, a=base, torso=base - 20, follower_angle=base + 90, follower_torso=base + 110, pp=True,
           follower_to=follower_to, via=v, collect=k,
           cue=("Left foot to the side in promenade, travelling forward and to your left",
                "Right foot to the side in promenade, travelling with your partner"))
    l = c.m["left"]
    v, k = r(c, 1)
    c.move(Q, add(l, (0.25, lod)) if across is None else local(l, base, *across), a=base, torso=base - 20,
           follower_angle=base + 90, follower_torso=base + 110, pp=True, via=v, collect=k,
           cue=("Right foot forward and across in promenade", "Left foot forward and across in promenade"))
    r_ = c.m["right"]
    v, k = r(c, 2)
    c.move(Q, add(r_, (-0.20, rt(base)), (0.04, fw(base))), a=float(base), via=v, collect=k,
           cue=("Left foot to the side and a little forward, square up", "Turn a quarter left to face your partner, right foot to the side"))
    l = c.m["left"]
    v, k = r(c, 3)
    c.move(S, local(l, base, 0.12, -CLOSE_BACK), a=float(base), via=v, collect=k,
           cue=("Close your right foot to your left, flat", "Close your left foot to your right, flat"))


# Rock turn steps 4 and 5 (DG-111 probes): RT4 (back, her pairing frame from base, his left from his right to the
# side or None to step back from where the left is) and RT5 (his right from his left to his right, back, her
# pairing frame from base). The values are the bundled ones, see the comments in rock_turn.
RT4 = (0.12, -55, None)
RT5 = (0.12, 0.04, -50)


def rock_turn(c, base=0.0, track=None, via6_from_right=None, finish=True):
    """Rock turn from weight on the left: S QQ S QQ S, a quarter turn right then a quarter turn left.

    Shape from de Boer's chart (http://dance.djurredeboer.nl/standard/tango/rock_turn.html). The follower's
    foot is placed in a couple frame of its own (pair_a) on steps 2 to 5, because the follower turns at a
    different moment from the leader: the leader's feet turn the rock's eighth on step 3, but the follower's
    right on step 2 must already land forward and a little to their side, and their left on the rock must move
    only as far as a weight change carries it. The leader's quarter turn back to the start comes between
    steps 5 and 6, as the chart gives it, so step 5 still faces -90.

    Every angle is measured from `base`, the facing the rock turn begins in: DW (0) after a LF walk, and an
    eighth left of that (45) after the progressive side step at a corner, which ends "Facing DW of new LOD"
    (de Boer, http://dance.djurredeboer.nl/standard/tango/side_step.html, DG-98)."""
    l = c.m["left"]
    # Step 1 "RF fwd", straight (de Boer; Dance Central: "This step is straight"), on a track ROCK1_TRACK to the
    # right of his left foot. Dance Central's lady step 1: "Need to keep wide enough tracks so Man has enough room to
    # step." At 0.12 m his right shin came to 0.062 m of her standing right shin. `track` overrides it when her
    # right does not stand where the pairing puts it (the progressive side step, SIDE_STEP_EASE).
    r1 = local(l, base, ROCK1_TRACK if track is None else track, WALK)
    c.move(S, r1, a=base - 22.5, cue=("Right foot forward, start turning right", "Left foot back, start turning right"))
    a = base - 45
    # Follower step 2 in the -65 frame: their right lands about 0.07 m to their right and 0.09 m ahead of their
    # left. In the -80 frame it landed straight ahead of it (0.00 to the side), which is a walk, not the chart's
    # "forward and slightly to side".
    c.move(Q, add(r1, (-0.30, rt(a)), (-0.05, fw(a))), a=a, torso=a, pair_a=base - 65,
           cue=("Left foot to the side and a little back", "Right foot forward and a little to the side"))
    a = base - 90
    # The rock: the follower's left is paired in the -60 frame, so it moves 0.21 m. Paired in the rock's own -90
    # frame, the eighth of a turn about the leader's standing right swung it 0.36 m.
    c.move(Q, None, a=a, torso=a, pair_a=base - 60, cue=("Rock back onto your right, right side leading",
                                                   "Rock back onto your left, left side leading"))
    # The turn on the rock has already left the left foot about 0.2 m behind the right, so the small step back
    # is taken from where the left foot is, not from the right foot: it travels 0.12 m further back. The
    # follower's right is paired in the -75 frame so their small step forward stays mostly forward (0.11 m
    # ahead, 0.06 m to the side) after the -65 placement on step 2. DG-100 moved it to the -55 frame (0.05 m to
    # the side, 0.14 m ahead, still a small step forward) so that her right is nearer where the wider step 6
    # needs it.
    l4 = add(c.m["left"], (-RT4[0], fw(a))) if RT4[2] is None else add(c.m["right"], (RT4[2], rt(a)), (-RT4[0], fw(a)))
    c.move(S, l4, a=a, torso=a - 20, follower_torso=a + 180 - 20, pair_a=base + RT4[1],
           cue=("Small step back with your left, shoulders turn right", "Small step forward with your right"))
    # DEFER(DG-111): step 5 is not in CBMP. Dance Central (rock turn) gives man "RF back in CBMP" and lady "LF fwd
    # in CBMP"; de Boer (rock_turn) gives only "RF back" and "LF fwd". His RF lands 0.12 m short of his LF line
    # and her LF 0.094 m short of hers. A geometry grid (December 2026, scratch only) put step 5 on the line with
    # the partners 0.27 to 0.40 m apart, freed her step 4 pairing frame (-90 to +30) and placed steps 6 and 7 by
    # the hold about any centre within 0.5 m. No case kept her step 5 and step 6 under 0.6 m (the reach the ORT
    # tests hold) with her close above 0.15 m and below 0.35 m: the best had her step 6 at 0.576 m and her close
    # at 0.347 m (now 0.40 m), with her step 5 at 0.591 m. Steps 3 and 4 leave each partner's feet about 0.37 m
    # apart along the line, and the quarter turn swings that offset round. Fixing it means reshaping steps 3
    # and 4, which the chart tests pin.
    # Step 5 keeps facing -90: the quarter turn left is between 5 and 6, with the body turning less (torso -80).
    # The right lands 0.04 m behind the left (0.14 before DG-100); from where it stood it is still a 0.41 m step
    # back, and it leaves the follower's step 6 0.05 m shorter. Her left is paired in the -50 frame (it was -80):
    # still a forward step (0.43 m ahead, 0.11 m to the side), and it leaves her feet 0.54 m apart after step 6
    # instead of 0.65, so her right thigh clears his left shin and her close is 0.40 m, not 0.51.
    c.move(Q, add(l4, (RT5[0], rt(a)), (-RT5[1], fw(a))), a=a, torso=a + 10, pair_a=base + RT5[2],
           cue=("Right foot back, start turning left", "Left foot forward, start turning left"))
    r = c.m["right"]
    # Step 6, man "LF to side & slightly fwd", lady "RF to side & slightly back", then step 7 "RF closes to LF,
    # slightly behind" (de Boer, DG-100). The left lands 0.28 m to the left of the right and 0.03 m forward, so
    # the close moves his right a visible 0.16 m; at 0.10 m it moved 0.05 m and could not be seen. The
    # follower's right must pair in the new facing (the close checks the end shape), so the quarter turn of the
    # hold carries it 0.56 m on this quick, with steps 4 and 5 above set to keep it under 0.6 m.
    c.move(Q, add(r, (-0.28, rt(base)), (0.03, fw(base))), a=base, torso=base - 20,
           cue=("Left foot to the side and a little forward, now facing your start",
                "Right foot to the side and a little back"), via=None if via6_from_right is None
           else {"leader": [add(c.m["right"], (1.0, via6_from_right))]},
           collect=None if via6_from_right is None else {"leader": False})
    if not finish:
        return  # step 7 is the caller's (the open finish, outside_swivel_figure)
    l = c.m["left"]
    c.move(S, local(l, base, 0.12, -CLOSE_BACK), a=base, cue=("Close your right foot to your left, flat", "Close your left foot to your right, flat"))

# The closed hold measured from the couple's centre (the mean of the four feet) in the couple frame, with the
# leader facing ahead: (to the leader's right, ahead). This is the start shape above, so a figure that places
# its last two steps here ends in the start shape turned by the frame's angle.
def _hold():
    c = Couple().start
    feet = {"leader left": c[0]["left"]["pos"], "leader right": c[0]["right"]["pos"],
            "follower right": c[1]["right"]["pos"], "follower left": c[1]["left"]["pos"]}
    cx = sum(p[0] for p in feet.values()) / 4
    cy = sum(p[1] for p in feet.values()) / 4
    return {k: (p[0] - cx, p[1] - cy) for k, p in feet.items()}, (cx, cy)


HOLD, HOLD_CENTRE = _hold()


def held(centre, a, who, side=0.0, ahead=0.0):
    """Where `who` stands in the closed hold about `centre` with the couple facing a, moved `side` metres to the
    leader's right and `ahead` metres along the leader's facing."""
    s, h = HOLD[who]
    return local(centre, a, s + side, h + ahead)


def _ort_steps_1_2(c, C, A):
    """Open reverse turn steps 1 and 2, the same in both versions (de Boer and Dance Central, below)."""
    # 1 Q: LF forward in CBMP (across the body toward the right), commence turning left. Lady RF back in CBMP.
    # CBMP puts the moving foot on the standing foot's line: his left lands straight in front of his right, her
    # right straight behind her left, each STEP1_CROSS past that line toward the other side.
    l1 = add(c.m["right"], (STEP1_FORWARD + CLOSE_BACK, fw(0)), (STEP1_CROSS, rt(0)))
    f1 = add(c.f["left"], (-STEP1_BACK - CLOSE_BACK, fw(180)), (-STEP1_FCROSS, rt(180)))
    c.move(Q, l1, a=0, torso=20, follower_angle=180, follower_torso=200, follower_to=f1,
           cue=("Left foot forward across your body, start turning left", "Right foot back across your body, start turning left"))
    # 2 Q: RF to side, a quarter turn between 1 and 2, backing DW. Lady LF to side and slightly forward, 3/8 turn,
    # pointing LOD, body turns less.
    c.move(Q, held(C[2], A[2], "leader right", *L2_OFFSET), a=90, torso=90, follower_angle=315, follower_torso=290,
           follower_to=held(C[2], A[2], "follower left", *F2_OFFSET),
           cue=("Right foot to the side, turning left to back the way you came", "Left foot to the side and a little forward, turning left"))


def open_reverse_turn(c, centres, frames):
    """Open reverse turn, lady in line, closed finish: Q Q S Q Q S, three quarters of a turn to the left.

    Chart: de Boer, http://dance.djurredeboer.nl/standard/tango/open_reverse_turn.html, and Dance Central,
    https://www.dancecentral.info/ballroom/international-style/tango/open-reverse-turn-lady-outside/. The man
    commences facing DC, which is angle 0 in this figure's frame, so his alignments map to: backing DW 90,
    backing LOD 135, pointing and facing DW 270 (DW is DC turned 3/4 left). The lady's: backing DC 180, pointing
    and facing LOD 315, facing DC 360, backing DW 450. Angles are written unwrapped (270, not -90) because the
    solver interpolates them linearly, so a foot turns the way the chart turns it.

    Each foot is placed from the couple's centre and the couple's frame (`centres`, `frames`, one per step)
    rather than from the partner's paired foot: through three quarters of a turn the partners travel round each
    other, and pairing to the partner's foot would drag one of them a metre on a quick."""
    C, A = centres, frames
    _ort_steps_1_2(c, C, A)
    # 3 S: LF back, an eighth more, backing LOD, body turns less. This is the chart's lady in line variant, which
    # drops the outside partner and the CBMP: the lady's RF forward, facing LOD, in line in front of him. Lady
    # outside is open_reverse_turn_outside below, not written out yet. DEFER(DG-96)
    l3 = held(C[3], A[3], "leader left", 0.04, -0.06)
    c.move(S, l3, a=135, torso=125, follower_angle=315, follower_torso=305,
           follower_to=local(l3, IN_LINE_FRAME, 0.06, IN_LINE_AHEAD),
           cue=("Left foot back with the turn, your partner in line in front of you",
                "Right foot forward in line with your partner, facing the way you are travelling"))
    # 4 Q: RF back, body completes the turn, still backing LOD: a straight back step from the left foot, a little
    # to the right of its track. Lady LF forward, facing DC, back in line in front of him, paired with his right.
    r4 = add(l3, (-BACK4, fw(135)), (0.06, rt(135)))
    c.move(Q, r4, a=135, torso=135, follower_angle=360, follower_torso=330,
           follower_to=local(r4, L4_FRAME, 0.06, L4_AHEAD),
           cue=("Right foot back, start turning left", "Left foot forward, back in line with your partner"))
    # The couple turns its last three eighths about the point between the partners, so on 5 he steps round to
    # his left as she steps round to her right, and the closed finish's hold is placed about that point.
    feet = [c.m["left"], c.m["right"], c.f["left"], c.f["right"]]
    between = (sum(p[0] for p in feet) / 4, sum(p[1] for p in feet) / 4)
    rs, rh = HOLD["leader right"]
    on_r4 = local(c.m["right"], 270, -rs, -rh)  # the centre that would leave his right foot where it is
    finish = add(on_r4, (FINISH_MIX, between), (-FINISH_MIX, on_r4))
    # 5 Q: LF to side and slightly forward, 3/8 turn between 4 and 5, pointing DW, body turns less. Lady RF to
    # side and slightly back, backing DW. From here the feet are in the closed hold, so the figure ends in it.
    c.move(Q, held(finish, 270, "leader left"), a=270, torso=260, follower_angle=450, follower_torso=440,
           follower_to=held(finish, 270, "follower right"),
           cue=("Left foot to the side and a little forward, completing three quarters of a turn to the left", "Right foot to the side and a little back"),
           via={"follower": [add(c.f["left"], (1.0, ORT5_VIA_FROM_LEFT))]})
    # 6 S: RF closes to LF slightly behind, facing DW. Lady LF closes slightly in front.
    c.move(S, held(finish, 270, "leader right"), a=270, torso=270, follower_angle=450, follower_torso=450,
           follower_to=held(finish, 270, "follower left"),
           cue=("Close your right foot to your left, flat", "Close your left foot to your right, flat"))


# The couple frame after steps 1 to 3 (index 0 is the start), and the couple centre's travel on steps 1 to 3:
# along DC (+y here) on 1 and 2, then along LOD, fw(-45) in this frame, on 3. Steps 4 to 6 are placed from the
# leader's feet: a back step of BACK4, then the closed finish's hold about the point between the partners,
# which moves FINISH_TRAVEL along LOD.
ORT_FRAMES = [0, 30, 90, 135]
ORT_TRAVEL = [(0.06, (0, 1)), (0.06, (0, 1)), (0.16, fw(-45))]
BACK4, FINISH_MIX, L4_FRAME = 0.22, 0.7, 160
IN_LINE_AHEAD, L4_AHEAD = 0.32, 0.40
# DG-184: her step 2 sits 0.04 m nearer her standing right than it did (F2_OFFSET was (-0.06, 0.04)). With the T8
# step 1 her pelvis dropped 0.050 m between steps 2 and 3 (FeetMotionTests pins 0.042), the feet that far apart;
# here 0.039 m. Unsourced, like the offset it replaces: the chart says only "LF to side & slightly fwd".
L2_OFFSET, F2_OFFSET = (0.0, -0.04), (-0.06, 0.0)
# Step 3 pairs her right foot with his left in this frame, and step 4 her left with his right in L4_FRAME:
# his feet point 135 on both, and she stands a little round to his left of his foot, so the pair is far enough
# apart on 4 for the 135 degrees both turn on 5. IN_LINE_AHEAD and L4_AHEAD are how far ahead of his foot.
IN_LINE_FRAME = 150
# Step 5: her right travels 0.56 m from in line in front of him round to her side, past his left as it steps
# round from his right. Drawn straight out of the collect point her right thigh came to 0.062 m of his left thigh
# (beat 5.70, solver at d9721b0). One via point ORT5_VIA_FROM_LEFT from her standing left (in the couple frame,
# which is her facing turned 90 degrees here) keeps her right on her own side of that path for the DG-108 foot
# path change: 0.075 m then. With the staccato ballroom foot (DG-108 rank 9) the figure measures 0.086 m without
# the via point and 0.095 m with it.
# The chart gives where the foot lands, "RF to side and slightly back", not its route. Taking both feet, or his
# alone, straight to their marks without the collect point brought the legs to 0.002 and 0.009 m.
# The via point moved from 0.19 to 0.28 m for DG-118, a clearance adjustment: with one Catmull Rom curve through
# the collect point her right thigh came to 0.064 m of his left thigh at 0.19 (beat 5.60) and 0.079 m at 0.28.
# The curve is in the solver since 6d8318d, so the via point now matters. Before it the figure measured 0.096 m
# either way.
ORT5_VIA_FROM_LEFT = (0.28, 0.0)
# Step 1: how far his left lands in front of where it started, how far her right lands behind where it
# started, and how far his and hers cross past the standing foot's line (0 is on the line).
# DG-138, round 14 ruling T8 (agent-notes/research-r14.md): step 1 is a walk in CBMP, on the standing foot's line
# ("placed on the line of the right foot", https://delta.dance/2021/11/complex-simplicity-of-tango/), and a tango walk
# is a big step ("Don't cut it short", https://www.dancecentral.info/ballroom/international-style/tango/tango-technique).
# On the line it must be at least 0.297 m ankle to ankle so heel and toe do not overlap (0.295 left her heel 1 mm
# under the 0.046 m own feet gap). With the feet closed CLOSE_BACK apart that is 0.232 m from where each starts, for
# him (was 0.145, 0.21 ankle to ankle, under a foot) and for her (was 0.23, 0.295).
# DG-184: her right goes 0.04 m across her left foot's line, still CBMP, which is "on or across" the standing foot's
# line (de Boer, http://dance.djurredeboer.nl/standard/tango/side_step.html; agent-notes/research-r14.md T8). On the
# line her free left on step 2 passed 0.032 m into her standing right at beat 1.48 (OwnFeetClearanceTests, ORT follower
# 1); across, it passes 0.004 m clear. The 0.04 is unsourced. His stays on the line. His left lands beside her
# standing left, legs 0.066 m apart at beat 1.20, under the 0.072 margin (ClearanceMarginTests).
STEP1_FORWARD, STEP1_BACK, STEP1_CROSS, STEP1_FCROSS = 0.232, 0.232, 0.0, 0.04


def open_reverse_turn_outside(c, centres, frames):
    """Open reverse turn, lady outside, closed finish: Q Q S Q Q S, three quarters of a turn to the left (DG-96).

    The chart's own version (de Boer, http://dance.djurredeboer.nl/standard/tango/open_reverse_turn.html, lady
    step 3 "RF fwd in CBMP", position OP; Dance Central,
    https://www.dancecentral.info/ballroom/international-style/tango/open-reverse-turn-lady-outside/). Steps 1
    and 2 are the lady in line version's. On 3 the man steps LF back in CBMP and the lady RF forward in CBMP
    outside him, on his right. On 4 he steps RF straight back and she steps LF forward into line with him (Dance
    Central: "Step straight forward, through Man, big strong step", staying well to her left of him). On 5 her
    RF has to come round from outside him to the side in front of him, past his left foot, which steps to the
    side at the same time. A straight path took the two feet through each other, so her RF draws in and then
    follows a via point (Movement.via) round beside her own left foot, clear of his. The OUT_* constants below
    record what keeps the legs clear and what still fails, so main() does not write this figure yet. DEFER(DG-96)"""
    C, A = centres, frames
    _ort_steps_1_2(c, C, A)
    # 3 S: LF back in CBMP backing LOD, as in the lady in line version. Lady RF forward in CBMP, outside partner,
    # facing LOD: on or across her left foot's line, ahead of it, well to his right.
    l3 = held(C[3], A[3], "leader left", 0.04, -0.06)
    f3 = local(c.f["left"], 315, OUT3_SIDE, OUT3_AHEAD) if OUT3_OP is None else local(l3, 135, OX + OUT3_OP, D)
    c.move(S, l3, a=135, torso=OUT3_TORSO[0], follower_angle=315, follower_torso=OUT3_TORSO[1], follower_to=f3,
           cue=("Left foot back with the turn, across your body, your partner outside on your right",
                "Right foot forward across your body, outside your partner on their right"))
    # 4 Q: RF straight back (Dance Central: a side step would get in her way). Lady LF forward, facing DC, back
    # into line, paired with his right foot.
    r4 = add(l3, (-OUT_BACK4, fw(135)), (OUT4_RIGHT, rt(135)))
    via4 = {"leader": [local(l3, 135, sx, sy) for sx, sy in OUT4_VIA]} if OUT4_VIA else None
    c.move(Q, r4, a=135, torso=OUT4_TORSO[0], follower_angle=360, follower_torso=OUT4_TORSO[1],
           follower_to=local(r4, OUT4_FRAME, OUT4_SIDE, OUT4_AHEAD), via=via4,
           collect={"leader": False} if OUT4_VIA else None,
           cue=("Right foot back, start turning left", "Left foot forward through your partner, back in line"))
    feet = [c.m["left"], c.m["right"], c.f["left"], c.f["right"]]
    between = (sum(p[0] for p in feet) / 4, sum(p[1] for p in feet) / 4)
    rs, rh = HOLD["leader right"]
    on_r4 = local(c.m["right"], 270, -rs, -rh)
    finish = local(add(on_r4, (OUT_FINISH_MIX, between), (-OUT_FINISH_MIX, on_r4)), 270, *OUT_FINISH_SHIFT)
    # 5 Q: LF to side and slightly forward, pointing DW. Lady RF to side and slightly back, backing DW: round in
    # front of her left foot through OUT5_VIA (her left foot's frame, facing DC), not across his left.
    fl = c.f["left"]
    via5 = [local(fl, 360, sx, sy) for sx, sy in OUT5_VIA]
    c.move(Q, held(finish, 270, "leader left"), a=270, torso=260, follower_angle=450, follower_torso=440,
           follower_to=held(finish, 270, "follower right"), via={"follower": via5},
           collect={"follower": False} if not OUT5_COLLECT else None,
           cue=("Left foot to the side and a little forward, completing three quarters of a turn to the left",
                "Right foot round to the side and a little back"))
    # 6 S: the closed finish's close, as in the lady in line version.
    c.move(S, held(finish, 270, "leader right"), a=270, torso=270, follower_angle=450, follower_torso=450,
           follower_to=held(finish, 270, "follower left"),
           cue=("Close your right foot to your left, flat", "Close your left foot to your right, flat"))


# Lady outside (DG-96). OUT3: her RF from her LF in her LOD facing (to her right, ahead); CBMP is 0 or less to
# the side. OUT_BACK4 and OUT4_RIGHT: his straight back step 4 from his LF. OUT4: her LF from his RF in his
# 135 facing (to his right, ahead). OUT5_VIA: her RF's via points on 5 from her standing LF, facing DC (to her
# right, ahead); OUT5_COLLECT False skips the draw in. OUT4_VIA: his RF's via points on 4 from his LF, facing
# 135, with no draw in. OUT4_FRAME: the facing OUT4 is measured in. OUT3_TORSO and OUT4_TORSO (his, hers): turned
# off square so the joined hands keep their palms facing while she is outside. OUT_FINISH_MIX places the closed
# finish as FINISH_MIX does and OUT_FINISH_SHIFT moves it (his right, ahead) in the finish facing.
# Step 4 takes the lady in line version's geometry (BACK4, L4_FRAME, L4_AHEAD) with her left a little further to
# his right, and the closed finish is placed as in that version. None of the numbers is sourced: the chart gives
# directions, not distances. Measured 2026-12-04 on the solver at 4b4bbf6 (staccato foot, body carry, free foot
# round the standing ankle), sampled every 0.05 beat after refit:
#   earlier values (OUT3_SIDE -0.14, OUT_BACK4 0.26, OUT4 (0.18, 0.36, 135), two via points on 5 with no draw
#   in, his RF via (0.03, 0) on 4, finish shifted 0.10 to his left): 0.004 m at beat 5.65, his left thigh to
#   her right thigh, her pelvis sweeping across his on 5.
#   these values: 0.077 m at beat 4.55, his right thigh to her right thigh; step 5 0.082 m.
# What moved it: her RF further outside on 3 (OUT3_SIDE -0.14 to -0.26; -0.22 gave 0.070, -0.18 gave 0.046), her
# RF drawn in to the collect point on 5 and then round through one via point beside her left, and the finish
# placed without the sideways shift. A via point on his RF on 4 needs collect off, which collectsAtFortyPercent
# rejects on a 0.22 m step, so his RF goes straight back.
# Written into a clean copy of the kit at 4b4bbf6 with the tests extended to it, these values fail four other
# checks, so the figure is still not written out (DEFER(DG-96)):
#   travelCuesMoveTheFootThatWay: her RF on 3 ("Right foot forward across your body") travels 0.095 m ahead and
#     0.250 m to the side. With her step 2 shared with the lady in line version, her RF already stands level with
#     his left, so getting outside him is mostly sideways. A forward step 3 needs her step 2 to change.
#   openReverseTurnTurnsThreeQuartersLeftIntoTheClosedFinish (reach): her RF travels 0.622 m on 5, a quick,
#     against 0.6.
#   HumanRigTests.joinedHandsMeetPalmToPalm ("joined hands cramped at the leader's shoulder") and
#     backArmsWrapRoundThePartner ("a forearm passes through the partner").
#   CouplePoseSolverTests.continuousAcrossStepBoundaries: once the figure is in the library, the follower jumps
#     more than 0.05 m in 0.01 beat at beats 4.29, 4.34, 10.29 and 10.34 of generated sequences (which sequence
#     and which joint not traced).
OUT3_SIDE, OUT3_AHEAD = -0.26, 0.47
# OUT3_OP: when set, her RF on 3 is paired with his LF as the five step's step 3 paired it before DG-172 (that much
# outside the closed hold's pairing) instead of travelling from her left by OUT3_SIDE and OUT3_AHEAD. Measured 2026-12-05 on
# 3fc53b0 (agent-notes/content-r12.md, DG-96): OUT3_OP 0.06, OUT3_TORSO (115, 295) and OUT_FINISH_SHIFT (0.12,
# -0.08) pass every hand, leg (0.0844 m), pelvis and grounding check, and its own feet failures are exactly the
# lady in line version's held rows; but her RF on 3, cued forward, then travels 0.25 m BACK, because steps 1 and
# 2 (shared with the lady in line version) already leave it beside him. Not bundled. DEFER(DG-96)
OUT3_OP = None
OUT_BACK4, OUT4_RIGHT = BACK4, 0.06
OUT4_SIDE, OUT4_AHEAD, OUT4_FRAME = 0.12, L4_AHEAD, L4_FRAME
OUT5_VIA = [(0.25, 0.0)]
OUT5_COLLECT = True
OUT4_VIA = []
OUT3_TORSO, OUT4_TORSO = (90, 270), (110, 300)
OUT_FINISH_MIX = 0.5
OUT_FINISH_SHIFT = (0.0, 0.0)


def ort_centres():
    cs = [HOLD_CENTRE]
    for term in ORT_TRAVEL:
        cs.append(add(cs[-1], term))
    return cs


# A practice sequence chains any figure after any other and turns it by what came before (DG-103), so a figure
# does not start in the room alignment it is charted from. Cues therefore name turns and directions relative to
# the dancer, never the room. A teaching note that names a room alignment says it is the charted one, and the
# figure also carries SEQUENCE_NOTE (DG-115, BallroomNoteAlignmentTests).
SEQUENCE_NOTE = ("In a practice sequence the figure starts wherever the one before it ended, so follow the turn "
                 "rather than the room.")


def open_reverse():
    c = Couple()
    open_reverse_turn(c, ort_centres(), ORT_FRAMES)
    notes = [
        "The open reverse turn turns three quarters to the left: quick, quick, slow, then the closed finish, quick, quick, slow.",
        "As charted it starts facing diagonally to the centre and ends facing diagonally to the wall. Here the start is the figure's own forward.",
        SEQUENCE_NOTE,
        "On the slow the leader steps back and the follower steps forward in line in front of them, the lady in line version of the figure.",
        "The leader turns a quarter on step 2 and an eighth on step 3; the follower turns three eighths on step 2. Both turn three eighths more into the closed finish.",
    ]
    return step("ballroom.tango.open.reverse.turn", "intermediate", "Open reverse turn", notes, c, turned=270)


def open_reverse_outside():
    c = Couple()
    open_reverse_turn_outside(c, ort_centres(), ORT_FRAMES)
    notes = [
        "The open reverse turn with the lady outside, the version the chart gives first: quick, quick, slow, then the closed finish, quick, quick, slow, three quarters to the left.",
        "On the slow the leader steps back across the body and the follower steps forward across the body outside them, on the leader's right. On the next quick the follower steps forward into line again.",
        SEQUENCE_NOTE,
        "Coming out of the outside position the follower's right foot travels round in front of the left foot to the side, clear of the leader's left foot.",
        "The leader turns a quarter on step 2 and an eighth on step 3; the follower turns three eighths on step 2. Both turn three eighths more into the closed finish.",
    ]
    return step("ballroom.tango.open.reverse.turn.outside", "intermediate", "Open reverse turn, lady outside", notes, c,
                turned=270)


def five_step(c):
    """Five step, Q Q Q Q S, then the closed promenade, S Q Q S: a quarter turn to the left in all (DG-123).

    Chart: de Boer, http://dance.djurredeboer.nl/standard/tango/five_step.html (fetched 2026-12-04, a Gold figure,
    agent-notes/content-r9.md). Man: 1 LF fwd in CBMP, commence to turn L, facing DW, Q; 2 RF to side and slightly
    back, 1/4 between 1 and 2, backing DW against LOD, Q; 3 LF back in CBMP, OP, Q; 4 RF back and slightly
    rightward, Q; 5 place LF to side in PP without weight, body turn to R, facing DW of new LOD, S. Lady: 1 RF back
    in CBMP; 2 LF side and slightly fwd; 3 RF fwd in CBMP, OP; 4 LF fwd and slightly leftward; 5 RF to side in PP
    without weight, 1/4 R, body turns less. Angles are the figure's own, his DW as 0, so backing DW against LOD is
    facing 90, and DW of the new LOD is 90 too: his feet do not turn after step 2. Her 1/4 R on 5 brings her to
    promenade, a quarter left of his facing (180), so she faces 270 on 2 to 4: she turns the quarter with him on 2.

    Step 5 leaves both free feet placed without weight, so the closed promenade follows in the same figure: a
    library figure has to end in the closed hold (the walks figure ends the same way). Its first step puts the
    weight onto the pointed foot as it travels on.

    Where this departs from the chart, for the own feet rule (OwnFeetClearanceTests: a low free foot's centreline
    at least 0.045 m from the standing foot's) and the partners' leg rules, all measured on 2026-12-05 against the
    solver at 05a5cbf and recorded in agent-notes/content-r10.md:
    - Step 1 lands FIVE_STEP1 to the side of the standing foot's line, not on it (CBMP): on the line, a 0.21 m step
      lands the left heel over the right toe (gap 0.000), and the 0.30 m that clears it puts his left beside her
      left, which then has no way round it on step 2 (legs 0.050 m).
    - Step 2 pairs her left with his right in a frame FIVE_PAIR2 turned only part way, not the full quarter: in the
      turned closed hold her left had to pass between his left foot and her own right (own feet 0.000, legs 0.050).
      So after step 2 she stands a little round to his right, which step 3 takes on into outside partner.
    - On step 2 both torsos turn only FIVE_TORSO2 of the feet's quarter, the body turning less than the feet:
      with her round to his right, torsos at the full 90 put his right forearm through her chest and kept the
      joined hands from crossing (HumanRigTests, measured 2026-12-05, agent-notes/content-r11.md).
    - Step 3 her right lands FIVE_F3 from her left, 0.18 m ahead and 0.08 m to its right, not on its line (CBMP):
      on the line a step this short lands the right heel over the left toe. Measured 2026-12-05
      (agent-notes/content-r12.md, DG-172): (0.22, 0.06) put his right forearm through her chest at beat 3.48
      (HumanRigTests.backArmsWrapRoundThePartner), and her step 5 point then needs collect off (it turned straight
      back at the collect point). Her left on step 4 goes FIVE_F4 further
      to her left so that it passes her right, not through it. Until DG-172 she was paired with him 0.10 m outside
      the closed hold, which put her right 0.089 m ahead and 0.147 m to the side of her left: a step to the side,
      not forward (BallroomFigureTests.forwardAndBackCuesLandThatWayOfTheStandingFoot). The
      departure from the CBMP line stays open: DEFER(DG-172).
    - The closed promenade's forward and across step lands FIVE_ACROSS from his left (ahead 0.32 m, 0.06 m across)
      rather than 0.25 m along the line of dance, so his right heel is past his left toe as it crosses.
    - Every via point in FIVE_VIA is a clearance route, not a sourced one."""
    # 1 Q: LF forward, commence to turn left; she steps RF back. See the docstring for why not on the line.
    r, fl = c.m["right"], c.f["left"]
    l1 = frame_point(0, side_of(r, 0) + FIVE_STEP1[1], ahead_of(r, 0) + FIVE_STEP1[0])
    f1 = frame_point(180, side_of(fl, 180) - FIVE_STEP1[1], ahead_of(fl, 180) - FIVE_STEP1[0])
    c.move(Q, l1, a=0, torso=20, follower_angle=180, follower_torso=200, follower_to=f1,
           via=five_via(c, 0), collect=FIVE_COLLECT.get(0),
           cue=("Left foot forward, start turning left", "Right foot back, start turning left"))
    # 2 Q: RF to side and slightly back, a quarter turn between 1 and 2; she places LF to the side, paired with his
    # right in the FIVE_PAIR2 frame.
    r2 = local(l1, FIVE_PAIR2, FIVE_SIDE2[0], -FIVE_SIDE2[1])
    c.move(Q, r2, a=90, torso=FIVE_TORSO2, follower_angle=270, follower_torso=FIVE_TORSO2 + 180,
           follower_to=local(r2, FIVE_PAIR2, OX, D),
           via=five_via(c, 1), collect=FIVE_COLLECT.get(1),
           cue=("Right foot to the side and a little back, turning a quarter left", "Left foot to the side, turning a quarter left"))
    # 3 Q: LF back in CBMP, on his right foot's line. She steps RF forward outside him, FIVE_F3 from her standing
    # LF (DG-172).
    l3 = frame_point(90, side_of(r2, 90), ahead_of(r2, 90) - FIVE_BACK[0])
    c.move(Q, l3, a=90, torso=90 + FIVE_TORSO3, follower_angle=270, follower_torso=270 + FIVE_TORSO3,
           follower_to=local(c.f["left"], 270, FIVE_F3[1], FIVE_F3[0]), via=five_via(c, 2), collect=FIVE_COLLECT.get(2),
           cue=("Left foot back across your body, your partner outside on your right", "Right foot forward, outside your partner"))
    # 4 Q: RF back and slightly rightward; she steps LF forward and slightly leftward, FIVE_F4 further to his right
    # than promenade position puts it from his right (PP_L), so on 5 she only turns on it.
    r4 = local(l3, 90, FIVE_BACK[2], -FIVE_BACK[1])
    c.move(Q, r4, a=90, torso=90, follower_angle=270, follower_torso=270,
           follower_to=local(r4, 90, PP_L[0] + FIVE_F4, PP_L[1]),
           via=five_via(c, 3), collect=FIVE_COLLECT.get(3),
           cue=("Right foot back and a little to the right", "Left foot forward and a little to the left"))
    # 5 S: LF to the side in promenade without weight, body turns right; she turns a quarter right on her left and
    # places her RF to her side without weight, a little forward, in her new facing (180).
    fl = c.f["left"]
    c.move(S, local(r4, 90, -FIVE_POINT[0], FIVE_POINT[1]), a=90, weight=False, torso=75,
           follower_angle=180, follower_torso=200, pp=True,
           follower_to=None if FIVE_FPOINT is None else local(fl, 180, FIVE_FPOINT[0], FIVE_FPOINT[1]),
           via=five_via(c, 4), collect=FIVE_COLLECT.get(4),
           cue=("Point your left foot to the side in promenade, no weight, turn your body right",
                "Turn a quarter right into promenade, point your right foot to the side, no weight"))
    # The closed promenade: his left travels on from where it was placed and takes the weight; her right travels on
    # with it.
    closed_promenade_steps(c, 90, add(c.m["left"], (FIVE_PROM1, fw(135))),
                           follower_to=None if FIVE_FPAIRED else add(c.f["right"], (FIVE_PROM1, fw(135))),
                           route=lambda c, k: (five_via(c, 5 + k), FIVE_COLLECT.get(5 + k)), across=FIVE_ACROSS)


# Five step sizes. None is sourced: the chart gives directions, not distances, and the stride sizes are of the
# same order as WALK. FIVE_STEP1: step 1's length ankle to ankle and how far to the side of the standing foot's line
# (his left of it, her right of hers). FIVE_PAIR2: the couple frame her left is paired with his right in on step 2
# (0 is the start's, 90 the full quarter). FIVE_SIDE2: his step 2 from his left in that frame (to his right, back).
# FIVE_BACK: step 3's back step from his right along his facing, then step 4's back step from his left and how far
# it goes to his right. A CBMP step on the standing foot's line has to be at least 0.295 m long ankle to ankle for
# its heel to clear the standing toe by 0.045 m (a foot is 0.25 m heel to toe on this measure). FIVE_F3: her
# right on 3 from her left (ahead, to her right), measured 2026-12-05 (agent-notes/content-r12.md, DG-172). FIVE_TORSO3: both torsos turned off the feet on 3 while she is
# outside. FIVE_F4: see step 4; 0 leaves her square to him in promenade position, 0.03 lets her left pass her right
# after FIVE_F3 (DG-172), and the 0.11 tried first left her
# hands 8 to 13 cm out of the close hold's reach on 7 and 8. FIVE_POINT: his left on 5 from his right (to his left, ahead); FIVE_FPOINT: her right
# from her left in her new facing (to her right, ahead). FIVE_PROM1: how far the pointed feet travel on along the
# line of dance as they take the weight. FIVE_FPAIRED: her steps of the closed promenade are paired with his in
# promenade position rather than travelled on from her pointed foot, which kept her too far round to reach. FIVE_ACROSS: the closed promenade's step 2, see the docstring. FIVE_VIA
# and FIVE_COLLECT: foot routes by movement index (Movement.via and Movement.collect, see five_via), each a
# clearance adjustment measured against the rules above, not a sourced route.
FIVE_STEP1 = (0.21, -0.05)
FIVE_PAIR2, FIVE_SIDE2 = 30, (0.25, 0.05)
# FIVE_TORSO2: both torsos on step 2 (his; hers is opposite), see the docstring. 75 passed the hands checks by 0.009,
# 60 by 0.13 (lean) and 0.06 (forearm), on 2026-12-05.
FIVE_TORSO2 = 60
FIVE_BACK = (0.30, 0.30, 0.08)
FIVE_F3 = (0.18, 0.08)
FIVE_TORSO3 = -20
FIVE_F4 = 0.03
FIVE_POINT = (0.18, 0.08)
FIVE_FPOINT = (0.25, 0.05)
FIVE_PROM1 = 0.12
FIVE_FPAIRED = True
FIVE_ACROSS = (-0.06, 0.32)
_NO_COLLECT = {"leader": False, "follower": False}
# DG-69: her step 2 via point is 0.03 m further out than it was (-0.14, 0.12): in the court shoe and sandal overlay
# (DerivedData/content-r13-probe/shod.patch) her left passed 0.002 m into her standing right at beat 1.60; at -0.17 it
# clears by 0.004 m shod and 0.005 m bare (agent-notes/ballroom-r15.md). A clearance route, unsourced like the rest.
FIVE_VIA = {
    1: {"follower": [(-0.17, 0.12)]},
    2: {"leader": [(-0.08, -0.27)]},
    3: {"leader": [(0.08, 0.27), (0.08, -0.27)]},
    6: {"leader": [(0.10, 0.0), (0.08, 0.32)], "follower": [(-0.05, 0.30)]},
    7: {"leader": [(0.06, -0.32), (-0.12, -0.25), (-0.14, -0.05)]},
}
# Leader m1 has no route since the solver collects a free foot beside a pivoting standing foot (0397e60): own feet
# 0.047, closest to the ankle 0.078 (agent-notes/solver-r11.md). Follower m7 (her right round her pivoting left in
# the closed promenade) is a true cross with no route that clears without a pelvis kink: it is held like the
# promenade's identical step, a throughToday row in OwnFeetClearanceTests. DEFER(DG-138)
FIVE_COLLECT = {1: {"leader": True, "follower": False}, 2: _NO_COLLECT, 3: {"leader": False, "follower": True}, 4: {"follower": False},
                6: _NO_COLLECT, 7: {"leader": False, "follower": True}}


def five_via(c, i, table=None):
    """FIVE_VIA[i] (or table[i]) as floor points: each role's via points are written (to the right, ahead) of that
    role's standing foot as the movement starts, in that foot's facing."""
    table = FIVE_VIA if table is None else table
    if i not in table:
        return None
    out = {}
    for role, pts in table[i].items():
        feet, ang, w = (c.m, c.ma, c.mw) if role == "leader" else (c.f, c.fa, c.fw)
        out[role] = [local(feet[w], ang[w], sx, sy) for sx, sy in pts]
    return out


def five_step_figure():
    c = Couple()
    five_step(c)
    notes = [
        "The five step is quick, quick, quick, quick, slow, then the closed promenade, slow, quick, quick, slow. It is a Gold figure in de Boer's tango charts.",
        "The leader goes forward with the left and turns a quarter left, back with the left across the body with the follower outside on the right, back with the right, and points the left to the side in promenade without weight as the body turns right.",
        "The follower mirrors it, and on the last quick turns a quarter right into promenade, pointing the right foot without weight.",
        SEQUENCE_NOTE,
        "Here the closed promenade follows so that the figure ends in the closed hold. Its first step takes the weight onto the pointed foot as it travels on.",
        "Choices made, not from the chart: the first step lands just beside the line of the standing foot rather than across it, the follower stands a little round to the leader's right after the second step, her third step is outside but not across her body, and the step lengths are estimates.",
    ]
    return step("ballroom.tango.five.step", "advanced", "Five step and closed promenade", notes, c, turned=90)


WALK_NOTES = [
    "Ballroom tango is staccato: each foot arrives sharply on its count and the body travels smoothly between, with no rise and fall and no sway.",
    "A slow takes two beats and a quick one. Forward walks lead with the heel, backward walks go ball then heel.",
    "Each left walk forward is taken slightly across the body, in contra body movement position, and the walks curve gently to the left.",
]


def walks_link():
    c = Couple()
    walks(c)
    link_and_promenade(c, LINK1_AFTER_WALK)
    notes = [
        "Two tango walks, a left and a right, then the progressive link, which opens the couple into promenade position. Slow, slow, quick, quick.",
        "The walks curve an eighth to the left, charted from diagonal to wall to facing the line of dance. The link's second step turns the leader's feet the eighth back to the right as the follower turns a quarter into promenade.",
        SEQUENCE_NOTE,
        "A figure here has to end in the closed hold, so the closed promenade (slow, quick, quick, slow) follows the link, as it usually does on the floor.",
    ] + WALK_NOTES
    return step("ballroom.tango.walks", "beginner", "Walks and progressive link", notes, c)


def closed_promenade():
    c = Couple()
    link_and_promenade(c, LINK1_FROM_CLOSED)
    notes = [
        "The progressive link (quick, quick) opens the couple into promenade position: the leader's body turns right and the follower turns a quarter right, so they face the same way in a V.",
        "In promenade both step to the side on a slow, charted along the line of dance, then forward and across on a quick.",
        SEQUENCE_NOTE,
        "On the next quick the follower turns a quarter left back to face the leader, and on the last slow both close.",
        "The leader closes the right foot level with the arch of the left, otherwise it is in the follower's way.",
    ]
    return step("ballroom.tango.promenade", "beginner", "Closed promenade", notes, c)


SIDE_STEP_CROSS = 0.04
# Room for the DG-108 foot path change (agent-notes/content.md, 2026-12-04). On steps 1 and 3 his left crosses
# this much less, 0.04 m across his right foot's line after the centre shift instead of 0.08 m, still CBMP ("on or
# across", de Boer side_step.html). With 0.08 m his left shin came to 0.062 m (step 1) and 0.063 m (step 3) of her
# standing left shin. Her right is placed where the pairing would have put it, so her step stays in CBMP on her
# left foot's line; that leaves her right 0.04 m further right of his left than the pairing does, and the rock
# turn that follows widens his step 1 track by the same amount. Shortening step 3 instead made it travel more to
# the side than forward (travelCuesMoveTheFootThatWay). Stride and track sizes are unsourced (WALK).
SIDE_STEP_EASE = (0.04, 0.04)
ROCK1_TRACK = 0.16
# Room for the DG-118 foot curve (6d8318d), a clearance adjustment and not a sourced route. After the curve the
# progressive side step's closest approach was 0.0721 m (beat 11.55, his left thigh to her right thigh, during the
# rock turn's step 6, "LF to side & slightly fwd"), 0.0001 m over the 0.072 m content margin (ClearanceMarginTests);
# it was 0.093 m before the curve. One via point for his left on that step, ROCK6_VIA_FROM_RIGHT from his standing
# right foot (world axes, x then y, metres), bends the left foot's path away from her before it reaches its mark,
# and the step skips the collect point (collect false for him), so the curve runs start, via, mark. The mark is
# not touched: the chart's landing square (de Boer rock_turn.html) is as before.
# DG-127: the first via, (0.05, 0.0), sat on the far side of his standing right foot and swung his free left round
# behind his right heel, 0.000 m centreline to centreline at beat 11.46 with the sole 2.5 cm up (OwnFeetClearanceTests;
# 0.059 m with no via). This one is on the near side, between the standing foot and the mark. Measured on
# 2026-12-04 with the solver, figure partner minimum (every 0.05 beat after the refit, as ClearanceMarginTests) and
# his own feet gap on that step, as (x, y, collect): (0.05, 0, on) 0.0922 / 0.000; no via 0.0721 / 0.059; (-0.10,
# -0.10, on) 0.0922 / 0.044; (-0.12, -0.12, off) 0.0922 / 0.058; (-0.14, -0.14, on) 0.0922 / 0.051; (-0.14, -0.14,
# off) 0.0922 / 0.065; (-0.16, -0.16, off) 0.0922 / 0.071; (-0.14, -0.10, off) 0.0821 / 0.073; (-0.06, 0.06, off)
# 0.0709 / 0.064. (-0.14, -0.14, off) keeps the figure floor at the 6.30 beat (right shin to right shin) and clears
# his own feet by 0.02 m over OwnFeetClearanceTests.minimumGap. The via only applies to this figure: the rock turn
# after a left walk (walk_rock) keeps its straight route.
ROCK6_VIA_FROM_RIGHT = (-0.14, -0.14)


def side_step_rock():
    # de Boer (http://dance.djurredeboer.nl/standard/tango/side_step.html): "1/8 to L gradually over 1-3", facing
    # between DW and LOD on 1 and 2 and LOD on 3; at a corner it ends "Facing DW of new LOD" and the rock turn
    # follows. The eighth is spread evenly, 15 degrees a step, and each foot lands where it did when the figure
    # had no turn, measured from the standing foot in the step's own frame: step 1 0.09 m left of the right foot
    # and 0.315 m ahead, step 2 0.23 m right of the left and 0.05 m back, step 3 0.12 m left and 0.30 m ahead.
    # Steps 1 and 3 are "LF fwd in CBMP", lady "RF back in CBMP" (DG-99). The hold turns 15 degrees on each step
    # about the couple's centre, which carries her right 0.08 m to her right of where his foot's placement would
    # put it, so his left is placed 0.04 m across his right foot's line and would land 0.08 m across it after the
    # centre shift (SIDE_STEP_EASE takes it back to 0.04 m), and her right lands on her left foot's line. Before DG-99 his left landed 0.09 and 0.12 m short
    # of the line and her right 0.13 and 0.16 m. Step 2 went 0.23 m to the side: with the left now crossing, step
    # 3 then moved more to the side than forward (0.27 against 0.20), so step 2 is 0.18 m to the side, 0.22 m
    # after the centre shift. Her step 2 is 0.14 m to her side (it was 0.155).
    c = Couple()
    for a, (side, ahead), beats, cue, ease in [
            (15.0, (SIDE_STEP_CROSS, 0.315), Q, ("Left foot forward across your body", "Right foot back across your body"), SIDE_STEP_EASE[0]),
            (30.0, (0.18, -0.05), Q, ("Right foot to the side and a little back", "Left foot to the side and a little forward"), None),
            (45.0, (SIDE_STEP_CROSS, 0.30), S, ("Left foot forward across your body, a full walk", "Right foot back across your body, a full walk"), SIDE_STEP_EASE[1])]:
        to = about_centre(c, local(c.m[c.mw], a, side, ahead), a)
        if ease:
            # His left crosses less than the pairing would want; her right still lands where the pairing puts it,
            # on her left foot's line (see SIDE_STEP_EASE).
            c.move(beats, add(to, (-ease, rt(a))), a=a, follower_to=local(to, a, OX, D), cue=cue)
        else:
            c.move(beats, to, a=a, cue=cue)
    # Her right stands SIDE_STEP_EASE[1] further right of his left than the pairing puts it, so his right keeps the
    # same track from her right.
    rock_turn(c, base=45.0, track=ROCK1_TRACK + SIDE_STEP_EASE[1], via6_from_right=ROCK6_VIA_FROM_RIGHT)
    notes = [
        "The progressive side step is quick, quick, slow: the leader goes forward with the left, side with the right, forward with the left; the follower mirrors it backward.",
        "The follower's second step is a rocking side action rather than a travelling one; the third step is a full tango walk.",
        "It ends on the leader's left foot, so the rock turn follows: slow, quick, quick, slow, quick, quick, slow.",
        "The rock turn turns a quarter to the right on the rock, then the closed finish turns a quarter back to the left.",
        "The side step curves an eighth to the left. As charted at a corner, the couple ends facing diagonal to wall of the new line of dance and the rock turn is danced from there.",
        SEQUENCE_NOTE,
    ]
    return step("ballroom.tango.side.step", "beginner", "Progressive side step and rock turn", notes, c, turned=45)


def walk_rock():
    c = Couple()
    l, r = c.m["left"], c.m["right"]
    # "LF fwd in CBMP", lady "RF back in CBMP" (de Boer walk_LF.html, DG-99): on the right foot's line.
    c.move(S, (r[0], r[1] + WALK), cue=("Walk forward with your left, heel first", "Walk back with your right, ball then heel"))
    rock_turn(c)
    notes = [
        "A left walk, then the rock turn: slow, then slow, quick, quick, slow, quick, quick, slow.",
        "The leader steps forward on the right and turns right, rocks to the side and back onto the right, then takes a small step back with the left as the shoulders turn right.",
        "The closed finish: right back, left to the side and a little forward as the couple turns a quarter left, right closes.",
        "Rock steps stay small. Keep the hold still and let the turn come from the body.",
    ]
    return step("ballroom.tango.rock.turn", "beginner", "Rock turn", notes, c)


def outside_swivel(c, base=0.0):
    """Rock turn open finish step 7, then the outside swivel ending in PP (DG-163).

    Open finish: de Boer, http://dance.djurredeboer.nl/standard/tango/rock_turn.html note 2, "To end with an Open
    Finish (Bronze), dance step 7 fwd in CBMP, OP, without body turn, moving DW", lady "step 7 back in CBMP". Its
    following figures list the Outside Swivel (Silver).
    Outside swivel: de Boer, http://dance.djurredeboer.nl/standard/tango/outside_swivel.html (fetched 2026-12-05).
    Man: 1 LF back in CBMP, toe turned in, RF held in front in CBMP, 1/8 to R before 1, S, OP; 2 RF fwd & across in
    CBMP, 1/8 to L between 1 and 2, body turns less, Q, PP; 3 place LF to side without weight, Q. Lady: 1 RF fwd in
    CBMP, then close LF slightly behind without weight, S, OP; 2 LF fwd & across in CBMP, 3/8 to R between 1 and 2,
    Q, PP; 3 place RF to side without weight. Note 4: "All turn may be omitted after achieving PP to end in PP
    ready to move DW", and the figures listed after an outside swivel ended in PP start with the Closed Promenade,
    which this figure appends so that it ends in the closed hold (as the five step does).
    The lady's slow on step 1 holds two actions (her RF forward with weight, then her LF closing without weight as
    she swivels), so it is written as two movements of a beat each; the leader holds still on the second.
    Every distance below (the OS_* constants) is a choice measured against the app's clearance rules, not sourced."""
    # Open finish step 7: his RF forward in CBMP, across his left foot's line, outside her; her LF back in CBMP.
    l, fr = c.m["left"], c.f["right"]
    c.move(S, local(l, base, -OS7_CROSS, WALK), a=base, torso=base, follower_to=local(fr, base, OS7_F[0], OS7_F[1]),
           cue=("Right foot forward across your body, outside your partner", "Left foot back across your body, your partner outside you"))
    # Swivel 1, first beat: his LF back in CBMP behind his right, a turn of 1/8 to the right; her RF forward in CBMP
    # outside him, on his right.
    a1 = base - 45
    r, fl = c.m["right"], c.f["left"]
    l1 = local(r, base, OS1_L[0], -OS1_L[1])
    c.move(Q, l1, a=a1, torso=a1, follower_angle=base + 180, follower_torso=base + 180 + OS1_FTURN,
           follower_to=local(fl, base, OS1_F[0], -OS1_F[1]) if OS1_F is not None else local(l1, base, *OS1_FPP),
           cue=("Left foot back across your body, hold your right foot in front", "Right foot forward across your body, outside your partner"),
           # His LF goes straight to its mark: through the collect point beside his right it turned back 160.9
           # degrees without slowing (FeetMotionTests, 0.448 where a turn back over 160 wants under 0.15), measured
           # 2026-12-05 with the figure bundled in an export (agent-notes/content-r12.md, DG-163).
           collect={"leader": False})
    # Swivel 1, second beat: he holds; she closes her LF slightly behind without weight and swivels 3/8 right on her RF.
    fr = c.f["right"]
    c.move(Q, None, a=a1, torso=a1, weight=False, follower_angle=base + 45, follower_torso=base + 45 + OS_FBODY,
           follower_to=local(fr, base + 45, OS1_CLOSE[0], OS1_CLOSE[1]),
           cue=("Hold, feel your partner swivel", "Close your left foot behind, no weight, swivel three eighths right"))
    # Swivel 2: his RF forward and across in PP, an eighth back to the left; her LF forward and across in PP.
    r2 = local(c.m["right"], base, OS2[0], OS2[1])
    c.move(Q, r2, a=base, torso=base + OS2_TORSO, follower_angle=base + 45, follower_torso=base + 45 + OS_FBODY,
           follower_to=local(r2, base, OS2_F[0], OS2_F[1]),
           cue=("Right foot forward and across in promenade", "Left foot forward and across in promenade"),
           # Straight to its mark: with OS2's shorter step the collect point turned it back 162.6 degrees without
           # slowing (FeetMotionTests, 0.321; agent-notes/content-r12.md, DG-163).
           collect={"leader": False})
    # Swivel 3, all turn omitted: both place the free foot to the side in PP without weight (as five step step 5).
    fl = c.f["left"]
    c.move(Q, local(r2, base, -OS3[0], OS3[1]), a=base, weight=False, torso=base - 15,
           follower_angle=base + 90, follower_torso=base + 110, pp=True,
           follower_to=local(fl, base + 90, OS3_F[0], OS3_F[1]),
           cue=("Point your left foot to the side in promenade, no weight", "Point your right foot to the side in promenade, no weight"))
    closed_promenade_steps(c, base, add(c.m["left"], (OS_PROM1, fw(base + 45))), across=OS_ACROSS,
                           route=lambda c, k: (five_via(c, k, OS_VIA), OS_COLLECT.get(k)))


# OS1_FTURN: her torso on swivel step 1 turned off her feet. -45 (her body with his CBMP turn of an eighth) cleared
# PoseDetailHeadTests (turn out 45 at beat 12), handsRestOnThePartnersBack and ballroomHoldIsTheBallroomFrame on
# 3fc53b0; 0 fails all three (agent-notes/content-r12.md).
OS1_FTURN = -45
# Outside swivel sizes, none sourced (the charts give directions only), see outside_swivel. OS7_CROSS: how far his
# RF lands across his LF's line on the open finish; OS7_F: her LF from her RF (his right, ahead in his facing).
# OS1_L: his LF from his RF (to his right, back); OS1_F: her RF from her LF (his right, back toward him, his facing).
# OS1_CLOSE: her LF from her RF in her swivelled facing (her right, ahead). OS_FBODY: her body off
# her feet, see below. OS2: his RF from where it was held (his right, ahead); OS2_F: her LF from his RF (his right, ahead), PP_L
# as in promenade position. OS3: his LF from his RF (to his left,
# ahead); OS3_F: her RF from her LF in her facing (her right, ahead). OS_PROM1 and OS_ACROSS as FIVE_PROM1 and
# FIVE_ACROSS.
# OS_TRACK: the rock turn's step 1 track (ROCK1_TRACK in the rock turn figure).
OS_TRACK = ROCK1_TRACK
OS7_CROSS = 0.18
OS7_F = (0.0, 0.30)
OS1_L = (0.04, 0.30)
OS1_F = None
# OS1_FPP: when OS1_F is None, her RF on swivel 1 from his LF (his right, ahead), the promenade's PP_R.
OS1_FPP = PP_R
OS1_CLOSE = (0.06, -0.08)
# OS_FBODY and OS2_TORSO, the swivel's end in PP (m9 and m10). de Boer outside_swivel.html (fetched 2026-12-05):
# man step 2 "Pointing DW", "1/8 to L between 1-2, body turns less", having commenced "body facing Wall"; lady step
# 2 "Facing LOD", PP, with no "body turns less" for her. So her body faces LOD with her feet (base + 45, OS_FBODY
# 0) and his body stays between Wall (base - 45) and DW (base): OS2_TORSO -30, a choice inside that range, not a
# sourced number. The V between the bodies is then 75 degrees. At OS_FBODY -20 and OS2_TORSO -20 (a V of 45)
# the joined hands came 0.008 m out past his left shoulder (HumanRigTests.joinedHandsMeetPalmToPalm wants 0.06);
# at 0 and -20, 0.036; at 0 and -30, 0.068; at 0 and -45, 0.068 (agent-notes/content-r12.md, DG-163).
OS_FBODY = 0
OS2_TORSO = -30
# OS2 ahead was 0.20: his stance after it was 0.535 m, the widest of any ballroom figure, and drawing his left up
# from 0.5 m behind on the point (m11) bent the pelvis height's rate 0.333 m per beat (SolverPelvisRateTests
# bounds ballroom at 0.12; agent-notes/solver-r12.md). Measured alone (agent-notes/content-r12.md, 2026-12-05):
# 0.20 gives 0.201 to 0.333 by route, 0.12 gives 0.144 to 0.217, 0.10 gives 0.127 to 0.152, 0.08 gives 0.116 with
# any route, the lane kept (a route forward first came 0.167 m from his ankle, CouplePoseSolverTests wants 0.15). The chart gives "fwd and across" without a size.
# Unsourced. de Boer's note 1 ("Steps 2-3 are steps 2-3 of the Promenade Link") was checked in round 13 (R4,
# agent-notes/content-r13.md) and fixes no length here: the app's same step, the closed promenade's "RF forward
# and across", lands 0.25 m from his LF and travels 0.737 m from behind, but in the swivel his LF is already 0.30 m
# behind the held RF, so its landing would be a step back and its travel a stride 3 to 4 times this one.
OS2 = (-0.15, 0.08)
OS2_F = PP_L
OS3 = (0.18, 0.08)
OS3_F = (0.25, 0.05)
OS_PROM1 = 0.12
OS_ACROSS = (-0.06, 0.32)
# Routes for the closed promenade's steps by index (0 to 3), as FIVE_VIA and FIVE_COLLECT give the five step's.
OS_VIA = {k - 5: v for k, v in FIVE_VIA.items() if k >= 5}
OS_COLLECT = {k - 5: v for k, v in FIVE_COLLECT.items() if k >= 5}


def outside_swivel_figure():
    """Not written by main() yet: own feet, hands and pelvis rate checks still fail, measured in
    agent-notes/content-r12.md. DEFER(DG-163)

    When it is bundled, BallroomFigureTests.timing takes the row
    "ballroom.tango.outside.swivel": [2, 2, 1, 1, 2, 1, 1, 2, 1, 1, 1, 1, 2, 1, 1, 2]: the LF walk S, the rock turn
    S Q Q S Q Q, the open finish S, the outside swivel S (her step and swivel, a beat each) Q Q, then the closed
    promenade S Q Q S. ClearanceMarginTests.exempt takes 0.0649 for the rock turn's LF walk (beat 1.50, the same
    shin pair as the exempt ballroom.tango.rock.turn)."""
    c = Couple()
    l, r = c.m["left"], c.m["right"]
    c.move(S, (r[0], r[1] + WALK), cue=("Walk forward with your left, heel first", "Walk back with your right, ball then heel"))
    rock_turn(c, finish=False, track=OS_TRACK)
    outside_swivel(c)
    notes = [
        "A left walk, the rock turn with the open finish, the outside swivel, then the closed promenade. The outside swivel is a Silver figure in de Boer's tango charts.",
        "Open finish: instead of closing, the leader steps forward with the right across the body, outside the follower, and she steps back with the left.",
        "Outside swivel: the leader steps back with the left across the body and holds the right foot in front; the follower steps forward with the right outside him, closes the left behind without weight and swivels three eighths to the right into promenade.",
        "Then both step forward and across in promenade and point the other foot to the side without weight, and the closed promenade takes the weight onto it.",
        SEQUENCE_NOTE,
        "Choices made, not from the chart: the follower's slow on the swivel is shown as a step and then the swivel, the outside swivel ends in promenade (the chart allows all turn to be omitted), and the step lengths are estimates.",
    ]
    return step("ballroom.tango.outside.swivel", "advanced", "Rock turn, outside swivel and closed promenade", notes, c)


def back_corte():
    """Back corte, S Q Q S, three eighths of a turn to the left (DG-85).

    Chart: agent-notes/ballroom-research.md, from the ISTD book wording and de Boer
    (http://dance.djurredeboer.nl/standard/tango.html, the corte chart) and Dance Central
    (https://www.dancecentral.info/ballroom/international-style/tango/back-corte/). The man commences backing LOD, which is angle 0
    in this figure's frame (he faces against LOD), so his alignments map to: backing DC 45 on step 2, pointing
    and facing DW 135 on 3 and 4. The lady's: 180, 225, then backing DW 315. Steps 3 and 4 are the closed finish,
    placed in the closed hold about the point between the partners, as in the open reverse turn."""
    c = Couple()
    l = c.m["left"]
    # 1 S: LF back, L side leading, moving down LOD, shoulders wind to the right. Lady RF forward.
    c.move(S, (l[0], l[1] - WALK), torso=-25, follower_torso=155,
           cue=("Left foot back, left side leading, shoulders wind to the right",
                "Right foot forward, right side leading"))
    # 2 Q: RF back in CBMP, backing DC: the feet turn an eighth to the left, the body unwinds. Lady LF forward in
    # CBMP, facing DC.
    l = c.m["left"]
    r2 = add(l, (-BC_BACK2, fw(45)), (BC_SIDE2, rt(45)))
    c.move(Q, r2, a=45, torso=25, follower_torso=205, pair_a=BC_PAIR2,
           cue=("Right foot back across your body, unwind to the left",
                "Left foot forward across your body"))
    # 3 Q: LF to side and slightly forward, a quarter turn between 2 and 3, pointing DW, body turns less. Lady RF
    # to side and slightly back, backing DW. From here the feet are in the closed hold.
    feet = [c.m["left"], c.m["right"], c.f["left"], c.f["right"]]
    between = (sum(p[0] for p in feet) / 4, sum(p[1] for p in feet) / 4)
    rs, rh = HOLD["leader right"]
    on_r2 = local(c.m["right"], 135, -rs, -rh)  # the centre that would leave his right foot where it is
    finish = add(on_r2, (BC_MIX, between), (-BC_MIX, on_r2))
    c.move(Q, held(finish, 135, "leader left"), a=135, torso=125, follower_angle=315, follower_torso=305,
           follower_to=held(finish, 135, "follower right"),
           cue=("Left foot to the side and a little forward, completing three eighths of a turn to the left",
                "Right foot to the side and a little back"))
    # 4 S: RF closes to LF slightly back, facing DW. Lady LF closes slightly forward.
    c.move(S, held(finish, 135, "leader right"), a=135, follower_angle=315,
           follower_to=held(finish, 135, "follower left"),
           cue=("Close your right foot to your left, flat", "Close your left foot to your right, flat"),
           # Her left closes straight to its mark: since step 2 is 0.30 m (DG-138) the collect point beside her
           # right lies past the mark, and the way through it turned back 164.7 degrees, a hairpin the foot path
           # did not slow enough for (FeetMotionTests, 0.178 where a turn back over 160 degrees wants under 0.15).
           collect={"follower": False})
    notes = [
        "The back corte travels backward for the leader: left back with the shoulders winding right, right back across the body, then the closed finish. Slow, quick, quick, slow.",
        "It turns three eighths to the left: an eighth on the second step, then a quarter into the closed finish. As charted it starts backing the line of dance and ends facing diagonally to the wall.",
        SEQUENCE_NOTE,
        "The follower walks forward: right, left across the body, right to the side, left closes.",
    ]
    return step("ballroom.tango.back.corte", "intermediate", "Back corte", notes, c, turned=135)


# Back corte step 2: the right foot's back step from the left foot along the 45 facing, how far it lands to his
# right of that line, and the couple frame the follower's left is paired in. BC_MIX places the closed finish
# between the partners, as FINISH_MIX does for the open reverse turn.
# DG-138: at 0.25 m back on the line his right toe stopped on his left heel (0.000 m between centrelines,
# OwnFeetClearanceTests wants 0.045). A foot is 0.25 m from heel to toe in the solver, so on the line the step has
# to be 0.30 m to clear (0.30 to 0.32 all clear). With the follower paired in the 45 frame his left shin came to
# 0.0655 m (0.29 back) and 0.0605 m (0.31) of her legs (ClearanceMarginTests, 0.072); the 42 frame gives
# 0.0787 m, 40 0.0890 and 38 0.0882, but at 40 and 38 her standing right's grounded pitch jumped 5.5 and 7.5
# degrees in a practice sequence (FeetMotionTests.ballroomGroundingNeverJumps, at most 4; seed 5 beat 29.6) and at
# 42 it does not. Measured with the solver 2026-12-05. Unsourced sizes, as before.
BC_BACK2, BC_SIDE2, BC_PAIR2, BC_MIX = 0.30, 0.0, 42, 0.7


def pause():
    c = Couple()
    c.move(S, None, weight=False, cue=("Hold still on your right, feet together", "Hold still on your left, feet together"))
    notes = [
        "Nothing moves for a slow. Stay on the right foot (follower on the left) in the closed hold and listen to the music.",
        "Not a syllabus figure: it lets a practice phrase fill out to whole bars.",
    ]
    return step("ballroom.tango.pause", "beginner", "Pause", notes, c)


def main():
    out = os.path.join(sys.argv[1], "ballroom")
    os.makedirs(out, exist_ok=True)
    # open_reverse_outside() is left out: its legs now clear, but four other checks fail, see the note above
    # OUT3_SIDE. DEFER(DG-96)
    # outside_swivel_figure() is left out too, see its docstring. DEFER(DG-163)
    # five_step_figure() is advanced: release 1 ships advanced ballroom figures that pass every suite (DG-160,
    # BundledStepsTests.advancedContentOnlyInDancesThatNeedNoLegPath).
    figures = [walks_link(), closed_promenade(), side_step_rock(), walk_rock(), back_corte(), pause(), open_reverse(),
               five_step_figure()]
    for s in figures:
        foot_routes.apply(s)
        with open(os.path.join(out, s["id"] + ".json"), "w") as fh:
            fh.write(dump(s))
        print(s["id"], sum(m["beats"] for m in s["movements"]), "beats")


if __name__ == "__main__":
    main()
