"""Authoring aid: writes release 1 step JSON. Usage: python3 scripts/content/author_steps.py Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps
The JSON files are the source of truth; rerun this only when changing these figures, then run the DanceGuruKit tests."""
import json, math, os, sys

import foot_routes
import open_embrace

def r3(v):
    v = round(v, 3)
    return 0.0 if v == 0 else v

def foot(x, y, a):
    return {"pos": [r3(x), r3(y)], "angle": r3(a)}

def pose(l, r, w, torso, pivot=0):
    return {"left": l, "right": r, "weight": w, "torso": r3(torso), "pivot": r3(pivot)}

def lead(lx, ly, rx, ry, w, torso=0, a=0, pivot=0):
    return pose(foot(lx, ly, a), foot(rx, ry, a), w, torso, pivot)

def foll(lx, ly, rx, ry, w, torso=180, a=180, pivot=0):
    return pose(foot(lx, ly, a), foot(rx, ry, a), w, torso, pivot)

LEAD0 = lead(-0.06, 0, 0.06, 0, "left")
FOLL0 = foll(0.06, 0.35, -0.06, 0.35, "right")

def step(id, style, level, name, embrace, notes, moves, start=None):
    beat = 0
    movements = []
    for beats, l, f, cl, cf in moves:
        movements.append({"start_beat": beat, "beats": beats, "leader": l, "follower": f,
                          "cue": {"leader": cl, "follower": cf}})
        beat += beats
    s = start or {"leader": LEAD0, "follower": FOLL0}
    return {"schema_version": 1, "id": id, "dance": "tango", "style": style, "level": level,
            "name": name, "embrace": embrace, "reviewed": False, "teaching_notes": notes,
            "start": s, "movements": movements}

def walk(id, style, beats, stride, name):
    s = stride
    return step(id, style, "beginner", name, "close",
        ["Three walking steps and a close. Leader walks forward, follower walks back.",
         "Arrive fully on each foot before the next one leaves."],
        [(beats, lead(-0.06, 0, 0.06, s, "right"), foll(0.06, 0.35 + s, -0.06, 0.35, "left"),
          "Walk forward with your right", "Walk back with your left"),
         (beats, lead(-0.06, 2*s, 0.06, s, "left"), foll(0.06, 0.35 + s, -0.06, 0.35 + 2*s, "right"),
          "Walk forward with your left", "Walk back with your right"),
         (beats, lead(-0.06, 2*s, 0.06, 3*s, "right"), foll(0.06, 0.35 + 3*s, -0.06, 0.35 + 2*s, "left"),
          "Walk forward with your right", "Walk back with your left"),
         (beats, lead(-0.06, 3*s, 0.06, 3*s, "left"), foll(0.06, 0.35 + 3*s, -0.06, 0.35 + 3*s, "right"),
          "Close your left foot to your right and change weight", "Close your right foot to your left and change weight")])

def pause(id, style, beats):
    return step(id, style, "beginner", "Pause", "close",
        ["Nothing moves. Stay on the standing foot and listen to the music."],
        [(beats, LEAD0, FOLL0, "Pause on your left and listen", "Wait on your right")])

def rock(id, style, level, name, q, s_beats, notes):
    """Rock forward, back, then close the free foot without weight."""
    return step(id, style, level, name, "close", notes,
        [(q, lead(-0.06, 0, 0.06, 0.25, "right"), foll(0.06, 0.60, -0.06, 0.35, "left"),
          "Rock forward onto your right", "Rock back onto your left"),
         (q, lead(-0.06, 0, 0.06, 0.25, "left"), foll(0.06, 0.60, -0.06, 0.35, "right"),
          "Rock back onto your left without moving your feet", "Rock forward onto your right without moving your feet"),
         (s_beats, lead(-0.06, 0, 0.06, 0, "left"), foll(0.06, 0.35, -0.06, 0.35, "right"),
          "Bring your right foot home without weight", "Bring your left foot home without weight")])

def cruzada():
    return step("tango.cruzada", "tango", "beginner", "Walk to the cruzada", "close",
        ["Two walking steps, then the follower crosses the left foot in front of the right.",
         "The leader closes and changes weight, then steps left as the follower uncrosses, so the couple ends square."],
        [(2, lead(-0.06, 0, 0.06, 0.35, "right"), foll(0.06, 0.70, -0.06, 0.35, "left"),
          "Walk forward with your right", "Walk back with your left"),
         (2, lead(-0.06, 0.70, 0.06, 0.35, "left"), foll(0.06, 0.70, -0.06, 1.05, "right"),
          "Walk forward with your left", "Walk back with your right"),
         (2, lead(-0.06, 0.70, 0.06, 0.70, "right"), foll(-0.14, 0.98, -0.06, 1.05, "left"),
          "Close your right foot to your left and change weight", "Cross your left foot in front of your right"),
         (2, lead(-0.26, 0.63, 0.06, 0.70, "left"), foll(-0.14, 0.98, -0.26, 0.98, "right"),
          "Step to the side with your left as she uncrosses", "Step your right foot out of the cross and close"),
         (2, lead(-0.26, 0.63, -0.14, 0.63, "left"), foll(-0.14, 0.98, -0.26, 0.98, "right"),
          "Close your right foot without weight", "Wait on your right")])

# Forward ochos, her first two steps forward across him (left, then right). They were (-0.10, 0.05) and
# (0.10, -0.25); each now lands 0.02 m shorter so her standing shin keeps clear of his on the beat he steps
# back past it, leaving room for the free foot to pass the collect point at speed (DG-118). This is a
# clearance adjustment, not a sourced size: no source read gives the length of a forward ocho step, and
# Tanguito only says, for the sacada, "Take a large step in your forward ocho".
OCHOS_FWD_LEFT = (-0.10, 0.07)
OCHOS_FWD_RIGHT = (0.10, -0.23)

def ochos(back, style="tango", beats=2):
    """Follower pivots on the standing foot, then steps. Facing angles: 180 is towards the leader.

    style "vals" gives the vals back ochos (DG-40 ruling (c), agent-notes/research-argentine.md): one pivot and
    step per bar, on beat 1, three beats each ("you can dance only the ones", learntodancetango.com/videos/68952772),
    with the tango back ochos' marks: no source gives vals ocho sizes."""
    sgn = 1 if back else -1   # back ochos travel +y (away), forward ochos travel -y (towards)
    y0 = 0.35
    fa = [180 + 45*sgn, 180 - 45*sgn, 180 + 45*sgn, 180]
    piv = [45*sgn, -90*sgn, 90*sgn, -45*sgn]
    fl = [(0.10*sgn if back else -0.10, y0 + 0.30*sgn), None, (0.10*sgn if back else -0.10, y0 + 0.90*sgn), None]
    # Follower foot positions per movement (left, right)
    if back:
        F = [((0.10, 0.65), (-0.06, 0.35)), ((0.10, 0.65), (-0.10, 0.95)),
             ((0.10, 1.25), (-0.10, 0.95)), ((0.10, 1.25), (-0.02, 1.25))]
        Ld = [((-0.06, 0), (0.06, 0.20)), ((-0.06, 0.50), (0.06, 0.20)),
              ((-0.06, 0.50), (0.10, 0.90)), ((-0.02, 0.90), (0.10, 0.90))]
        cues = [("Small step forward with your right, turning your chest to the left", "Pivot and step back with your left"),
                ("Forward with your left, turning your chest to the right", "Pivot and step back with your right"),
                ("Forward with your right, turning your chest to the left", "Pivot and step back with your left"),
                ("Close your left foot and bring your chest back to the middle", "Pivot to face your partner and close your right foot")]
        name, idv = "Back ochos", "tango.ochos.back"
        notes = ["The follower's chest stays facing the leader while the hips pivot.",
                 "Each ocho is a pivot on the standing foot, then a step back."]
    else:
        F = [(OCHOS_FWD_LEFT, (-0.06, 0.35)), (OCHOS_FWD_LEFT, OCHOS_FWD_RIGHT),
             ((0.10, -0.55), OCHOS_FWD_RIGHT), ((0.10, -0.55), (-0.02, -0.55))]
        Ld = [((-0.06, 0), (0.06, -0.30)), ((-0.06, -0.60), (0.06, -0.30)),
              ((-0.06, -0.60), (0.10, -0.90)), ((-0.02, -0.90), (0.10, -0.90))]
        cues = [("Step back with your right, turning your chest to the right", "Pivot and step forward with your left"),
                ("Back with your left, turning your chest to the left", "Pivot and step forward with your right"),
                ("Back with your right, turning your chest to the right", "Pivot and step forward with your left"),
                ("Close your left foot and bring your chest back to the middle", "Pivot to face your partner and close your right foot")]
        name, idv = "Forward ochos", "tango.ochos.forward"
        notes = ["The follower's chest stays facing the leader while the hips pivot.",
                 "Each ocho is a pivot on the standing foot, then a step forward across the leader."]
    torso = [15*sgn, -15*sgn, 15*sgn, 0]
    weights_l = ["right", "left", "right", "left"]
    weights_f = ["left", "right", "left", "right"]
    if style == "vals":
        assert back, "only the vals back ochos are authored"
        cues = [("Beat 1: " + l[0].lower() + l[1:], "Beat 1: " + f[0].lower() + f[1:]) for l, f in cues]
        name, idv = "Vals back ochos", "vals.ochos.back"
        notes = ["The back ochos danced to vals: one pivot and step on beat 1 of each bar, and the rest of the bar goes by on the new foot.",
                 "The follower's chest stays facing the leader while the hips pivot.",
                 "Each ocho is a pivot on the standing foot, then a step back.",
                 "Choice made: stepping only on the ones is one of the vals rhythms teachers use; the step sizes are the tango back ochos'. A teacher should check them."]
    moves = []
    for i in range(4):
        (flx, fly), (frx, fry) = F[i]
        (llx, lly), (lrx, lry) = Ld[i]
        moves.append((beats,
            lead(llx, lly, lrx, lry, weights_l[i], torso=torso[i]),
            foll(flx, fly, frx, fry, weights_f[i], torso=180, a=fa[i], pivot=piv[i]),
            cues[i][0], cues[i][1]))
    # Open embrace distance (DG-179): the first two ochos open it, and the dancer walking forward closes it on the
    # third, him in the back ochos and her in the forward ones.
    return open_embrace.apply(step(idv, style, "intermediate", name, "open", notes, moves),
                              open_moves=[0, 1], closer="leader" if back else "follower")

# Steps per full giro and their lengths (DG-60). Four steps of 90 degrees is the textbook molinete (Fredosaurus,
# Tango E14, Katrin and Jorge, Tanguito, Wartluft, in documentation/research/2026-12-03-tango-geometry-research.json).
# Until round 12 four steps measured 0.054 m between the legs, under the 0.06 m rule, so the giros took eight; on
# the rig at b2154da four steps at the hold radius measure 0.0734 m (left), 0.0662 to 0.0669 m (right) and 0.0692 m (vals
# turn), all over the rule (agent-notes/content-r12.md). Under the 0.072 m margin the right giro is exempt by
# research: in a giro "leg contact is not something to fear" (Paul Yang, close embrace giro, quoted in the research
# file above), ClearanceMarginTests.exempt. Even timing, one step per count (ruling m,
# agent-notes/research-argentine.md: "S S Q Q or even"). The vals turn keeps eight steps: four (beats 1 2 3 2 1)
# put a 0.097 m per beat kink in her pelvis height on the quick side step (SolverPelvisRateTests bounds vals at
# 0.03, seed 7 follower beat 49.73), DEFER(DG-60).
GIRO_STEPS, GIRO_BEATS = 4, [2, 2, 2, 1, 1]

HOLD_RADIUS = math.hypot(0.06, 0.35)  # his standing left foot to her centre in the hold, 0.355 m
# T16 (agent-notes/research-r14.md): the embrace opens a little while she circles (FWF p.174, salon), inside the
# sourced open embrace band (gap 0.025 to 0.15, Keith). 0.04 m is the smallest round step that keeps both giros'
# legs 0.06 m apart in her 7.5 cm sandal; 0.0375 clears giro.right by 1 mm only (agent-notes/luna-r15.md).
GIRO_OPEN = 0.04

# DG-138, rulings T2 to T4 (agent-notes/research-r14.md). In a molinete she collects her free foot beside her standing
# ankle, pivots, and steps straight out from there (R1; Fredosaurus "free foot immediately brought next to the working
# leg", https://fredosaurus.com/?p=28; Solis "move the free foot forward aligned with your lower sagittal plane",
# https://escuelatangoba.com/marcelosolis/argentine-tango-followers-technique-12-forward-ocho/). So each of her feet
# takes the heading of the step that put weight on it, measured from the collect point to the landing mark, and not
# 180 + phi, which pointed both feet at him and made every step a cross in her own frame.
COLLECT_GAP = 0.08  # BodyDimensions.collectGap: one ankle breadth (ANSUR II, R1), the collect point's centreline
# T4: the pelvis turns at most 45 degrees from the standing foot toward the chest (unsourced amount) and the chest at
# most 60 from the pelvis (Myers 2008, elite golfers' torso to pelvis separation 45.6 to 61.8 deg). Whatever is left
# turns her chest off facing him ("chest facing the leader as much as possible", https://fredosaurus.com/tango/giro/).
PELVIS_FROM_FOOT, CHEST_FROM_PELVIS = 45.0, 60.0
# Round 14 ruling U2 (DG-183): in the giro her chest may come square on him, up to the 90 deg chest to pelvis hard
# limit: "Followers must dissociate, keeping their chest facing the leader as much as possible"
# (https://fredosaurus.com/tango/giro/), and the giro asks a "high degree of dissociation"
# (https://yangningyuan.blogspot.com/2017/03/dancing-around-man.html). T4's 60 is a golf figure. The step carries it as
# "chest_from_pelvis" (Step.chestFromPelvis) so the solver's clamp allows it too. Only giro.right uses it: on giro.left
# and vals.turn it changed neither the partner legs (0.0629, 0.0644) nor her back hand (0.064 m behind his chest
# either way), it only straightened her arm (0.887 to 0.945, 0.883 to 0.907 of reach), so they keep the 60
# (agent-notes/giro2-r14.md, 2026-12-08).
GIRO_CHEST = 90.0
# DG-181, rulings U1, U3 and U4 (agent-notes/research-r14.md, round 14 leads research). In the molinete the leader
# stands on one leg (Tangology) and his free foot "stays behind the body"
# (https://en.wikipedia.org/wiki/Figures_of_Argentine_tango, molinete; Fredosaurus leader footwork,
# https://fredosaurus.com/tango/giro/), so his free right is collected beside and behind his standing left, not left at
# the hold spacing, while she crosses in front of him. HIS_COLLECT is that place in his frame (metres to his right,
# metres behind): 0.07 across and 0.10 behind, 0.122 m from his standing ankle, inside
# CouplePoseSolver.collectedWithin (0.125), so his foot stays collected through his pivots. Both numbers are unsourced
# (no source gives a distance); measured on 2026-12-08 (agent-notes/giro2-r14.md). It is set at her side-step
# landings, so his foot is already out of the way when her next step crosses in front of him; set only at her forward
# steps it is still travelling when her leg passes (vals.turn 0.050 m).
HIS_COLLECT = (0.07, 0.10)
# U1: at the giro side-step landing her hips face him (tangoe14 giro teaching notes, mirrored for the giro to the left):
# her feet stay on the step line (T2) and her pelvis turns from them toward her chest by HIPS_TOWARD, the T4 most a
# pelvis turns from the standing foot (DancerPose.pelvisTowardChest; the amount is unsourced). Only at the landings a
# figure names, never global: turning the pelvis 45 toward the chest everywhere broke 39 tests (clamp-r14).
HIPS_TOWARD = 45.0

def wrap180(d):
    return (d + 180) % 360 - 180

def step_heading(stand, mark, kind, moving, near):
    """The heading of a straight step from the collect point to `mark`, wound to the value nearest `near`.
    The collect point is `stand` plus COLLECT_GAP on the free foot's side, so in the step's own frame the mark lies
    COLLECT_GAP to that side and ahead (forward) or behind (back) of the standing ankle, or square to its side
    (side). Frame: forward is (-sin a, cos a), right is (cos a, sin a), as the app reads a foot's angle."""
    vx, vy = mark[0] - stand[0], mark[1] - stand[1]
    beta = math.degrees(math.atan2(vy, vx))  # the world angle of the standing ankle to the mark
    s = 1 if moving == "right" else -1
    if kind == "side":
        h = beta if s > 0 else beta - 180
    else:
        off = math.degrees(math.acos(s * COLLECT_GAP / math.hypot(vx, vy)))
        h = beta - off if kind == "forward" else beta + off
    return min((h + 360 * n for n in range(-4, 5)), key=lambda c: abs(c - near))

def chest_toward(heading, target, chest_from_pelvis=CHEST_FROM_PELVIS):
    """Her pose torso: `target` (square to him), turned back toward the feet' `heading` by as much as the T4 clamp
    asks (PELVIS_FROM_FOOT + `chest_from_pelvis` at most from the feet; the step's own cap, see GIRO_CHEST)."""
    cap = PELVIS_FROM_FOOT + chest_from_pelvis
    return heading + max(-cap, min(cap, wrap180(target - heading)))

def straight_steps(start, moves, kinds, turns, chest_from_pelvis=CHEST_FROM_PELVIS, hips_at=()):
    """Re-author her poses in `moves` (tuples (beats, leader, follower, cue l, cue f)) with straight steps (T2), the
    pivots that follow from them with the turn's sign (T3) and her chest square to him as far as T4 allows.
    `kinds[i]` is "forward", "back", "side" or None (no travel: a weight change or the close), `turns[i]` the sign
    of the hold's turn on that movement, used to wind the heading the turn's way. A movement with no travel keeps
    her heading; the last (the close) keeps its authored feet, square to him as in the hold, and its pivot is the
    exit turn to face him. Marks never move (T1). The pivots are main's geometry from sourced cues, not a quote: the
    giro's +180, +180, 0, 0 (Fredosaurus 'front+pivot, side+pivot, back, side'; FWF book p.150 'pivot of around 90
    degrees' against the partner); the small counter pivots after the back and side steps, and every vals.turn and
    media luna pivot amount, are unsourced (T3)."""
    feet = {"left": tuple(start["left"]["pos"]), "right": tuple(start["right"]["pos"])}
    h = start["left"]["angle"]
    out = []
    for i, (beats, L, F, cl, cf) in enumerate(moves):
        moving = F["weight"]
        standing = "right" if moving == "left" else "left"
        mark = tuple(F[moving]["pos"])
        if i == len(moves) - 1:
            F = dict(F, pivot=r3(F[standing]["angle"] - h))
        else:
            if kinds[i] is not None:
                nh = step_heading(feet[standing], mark, kinds[i], moving, h + 90 * turns[i])
                assert math.hypot(mark[0] - feet[moving][0], mark[1] - feet[moving][1]) > 0.01, (i, "no travel")
            else:
                nh = h
            F = pose({"pos": F["left"]["pos"], "angle": r3(nh)}, {"pos": F["right"]["pos"], "angle": r3(nh)},
                     moving, chest_toward(nh, F["torso"], chest_from_pelvis), pivot=nh - h)
            if i in hips_at:
                assert kinds[i] == "side", (i, "U1 turns her hips toward him at side-step landings only")
                F["pelvis_toward_chest"] = HIPS_TOWARD
            h = nh
        feet[moving] = mark
        out.append((beats, L, F, cl, cf))
    return out

def close_round(s):
    """Her close at the end of a giro walks round her circle instead of across it: her free foot passes the point
    on the circle halfway between where it leaves and where it lands, then her collect point beside her standing
    foot (T2), and lands. The straight chord from her last cross to the close passes his right shin (DG-69)."""
    m = s["movements"][-1]
    before, after = s["movements"][-2]["follower"], m["follower"]
    free = "left" if before["left"]["pos"] != after["left"]["pos"] else "right"
    stand = after["right" if free == "left" else "left"]
    ax, ay = -0.06, 0.0
    a0 = math.atan2(before[free]["pos"][1] - ay, before[free]["pos"][0] - ax)
    a1 = math.atan2(after[free]["pos"][1] - ay, after[free]["pos"][0] - ax)
    mid = a0 + math.remainder(a1 - a0, 2 * math.pi) / 2
    r = HOLD_RADIUS + GIRO_OPEN
    t = math.radians(stand["angle"])
    side = -1 if free == "left" else 1  # her left side is minus her right (cos a, sin a)
    via = [[r3(ax + r * math.cos(mid)), r3(ay + r * math.sin(mid))],
           [r3(stand["pos"][0] + side * COLLECT_GAP * math.cos(t)), r3(stand["pos"][1] + side * COLLECT_GAP * math.sin(t))]]
    m["via"] = {"follower": via}
    m["collect"] = {"follower": False}
    return s

def giro(idv, style, name, notes, *, steps_per_turn, beats, radius=None, first=None, far_side_room=0.0, direction="left",
         straight=False, his_collect=False, hips_at=(), square_chest=True):
    """Follower walks once around the leader, counterclockwise (to the leader's left) or, with
    `direction="right"`, clockwise (to the leader's right, the closed side of the embrace).
    The leader stays on his left foot (x -0.06) and turns on it, the right foot following; that standing
    foot is his axis, and the follower circles it, not the couple's centre (agent-notes/giro.md, DG-42).
    The whole hold turns rigidly about his axis: every movement end is the start hold rotated by the
    turn, so she stays square in front of his chest at a constant distance from his standing foot.
    `steps_per_turn` is 4 or 8 only. 4 is the textbook molinete, one forward, side, back, side cycle of
    90 degrees a step; 8 is two cycles of 45 degrees. Sources name 4, 6 or 8; 8 keeps the cycle whole
    (documentation/research/2026-12-03-tango-geometry-research.json, giro-radius; DG-60).
    `beats` is one number, the length of every movement, or a list of `steps_per_turn + 1` lengths: one
    for each travelling step and one for the close that ends the figure.
    `radius` is the distance from his standing foot to her centre while she circles. None keeps the hold
    distance (HOLD_RADIUS, 0.355 m: her right foot 0.35 m and her left 0.37 m from his axis). Another
    radius is eased: her first step walks in or out from the hold to the circle and her last walks back again,
    so the figure still starts and ends in the normal hold. The tango giros open by GIRO_OPEN (T16). The only sourced figure is 0.15 to 0.30 m foot to
    foot in close embrace.
    `first` is the step the cycle starts on, "forward" or "back". Her first step is always her left, the
    foot that is free in the hold. Turning left: forward, side, back, side or back, side, forward, side;
    the side steps are her right, the foot that leads round the circle, and her left crosses in front or
    behind in turn. Turning right her left is the leading foot, so her first step is a side step and
    `first` names the cross that follows it: side, back, side, forward (the default, Tango Secrets'
    clockwise molinete) or side, forward, side, back; her right crosses behind or in front in turn.
    `far_side_room` is extra distance from his axis halfway round (phi 180), easing in and out so the start
    and end stay in the hold. How much room the far side needs depends on the embrace, the leader, his
    footwork and the tempo; 0 is the taught ideal of equal steps on a round circle.
    The last travelling step lands her right on its start mark and her left closes beside it without
    weight, so she ends on her right, as the hold starts.
    `straight` re-authors her feet, pivots and chest with `straight_steps` (DG-138, T2 to T4); the marks stay.
    `his_collect` puts his free right at HIS_COLLECT at her side-step landings (U1, U4), and `hips_at` names the
    movements whose side-step landing turns her pelvis toward him (U1); both need `straight`."""
    assert steps_per_turn in (4, 8), "sources give 4 or 8 steps per turn (6 would break the cycle)"
    assert direction in ("left", "right")
    first = first or ("forward" if direction == "left" else "back")
    assert first in ("forward", "back")
    sign = 1 if direction == "left" else -1
    lengths = list(beats) if isinstance(beats, (list, tuple)) else [beats] * (steps_per_turn + 1)
    assert len(lengths) == steps_per_turn + 1
    ax, ay = -0.06, 0.0  # the leader's standing left foot
    inset = 0.0 if radius is None else HOLD_RADIUS - radius

    def rot(x, y, phi):
        t = math.radians(phi)
        return (x*math.cos(t) - y*math.sin(t), x*math.sin(t) + y*math.cos(t))

    def room(phi):
        on_circle = 0 < abs(phi) < 360
        return far_side_room * (1 - math.cos(math.radians(phi))) / 2 - (inset if on_circle else 0.0)

    def ffoot(phi, side):
        start = FOLL0[side]["pos"]
        ox, oy = rot(start[0] - ax, start[1] - ay, phi)
        cx, cy = rot(0.0 - ax, 0.35 - ay, phi)  # her centre, from his axis
        n = math.hypot(cx, cy)
        e = room(phi)
        return foot(ax + ox + e*cx/n, ay + oy + e*cy/n, 180 + phi)

    def lfoot_r(phi):
        x, y = rot(0.12, 0.0, phi)
        return foot(ax + x, ay + y, phi)

    step_deg = 360 / steps_per_turn
    fl, fr = ffoot(0, "left"), ffoot(0, "right")
    cross = {"forward": "Forward around your partner with your", "back": "Back around your partner with your"}
    other = "back" if first == "forward" else "forward"
    side = "Side step with your"
    words = [cross[first], side, cross[other], side] if direction == "left" else [side, cross[first], side, cross[other]]
    moves, kinds = [], []
    prev = 0
    for k in range(1, steps_per_turn + 1):
        phi = sign * step_deg * k
        moving = "left" if k % 2 == 1 else "right"
        if moving == "left":
            fl = ffoot(phi, "left")
        else:
            fr = ffoot(phi, "right")
        fl = {"pos": fl["pos"], "angle": r3(180 + phi)}
        fr = {"pos": fr["pos"], "angle": r3(180 + phi)}
        kind = words[(k-1) % 4].split()[0].lower()
        if his_collect and kind == "side":
            hx, hy = rot(HIS_COLLECT[0], -HIS_COLLECT[1], phi)
            his_right = foot(ax + hx, ay + hy, phi)
        else:
            his_right = lfoot_r(phi)
        L = pose(foot(ax, ay, phi), his_right, "left", phi, pivot=phi - prev)
        F = pose(fl, fr, moving, 180 + phi, pivot=phi - prev)
        moves.append((lengths[k-1], L, F, "Stay on your left and turn your chest, letting your right foot follow",
                      f"{words[(k-1) % 4]} {moving}"))
        kinds.append(kind)
        prev = phi
    turn = sign * 360
    L = pose(foot(ax, ay, turn), lfoot_r(turn), "left", turn)
    fl = ffoot(turn, "left")
    fl = {"pos": fl["pos"], "angle": r3(180 + turn)}
    F = pose(fl, fr, "right", 180 + turn)
    moves.append((lengths[-1], L, F, "Finish facing your partner, weight still on your left",
                  "Close your left foot to your right without weight"))
    if straight:
        moves = straight_steps(FOLL0, moves, kinds + [None], [sign] * len(moves), chest_from_pelvis=GIRO_CHEST if square_chest else CHEST_FROM_PELVIS, hips_at=hips_at)
    assert straight or not (his_collect or hips_at)
    s = step(idv, style, "intermediate", name, "close", notes, moves)
    if straight and square_chest:
        s["chest_from_pelvis"] = GIRO_CHEST
    return s

def hold_turned(phi):
    """The start hold turned by `phi` degrees about the leader's standing left foot, his axis.
    Returns (leader left, leader right, follower left, follower right) feet."""
    ax, ay = -0.06, 0.0
    t = math.radians(phi)
    def rot(x, y):
        return (ax + (x - ax)*math.cos(t) - (y - ay)*math.sin(t), ay + (x - ax)*math.sin(t) + (y - ay)*math.cos(t))
    feet = []
    for p, a in ((LEAD0["left"], phi), (LEAD0["right"], phi), (FOLL0["left"], 180 + phi), (FOLL0["right"], 180 + phi)):
        x, y = rot(*p["pos"])
        feet.append(foot(x, y, a))
    return feet

def media_luna(straight=False):
    """Half a giro there and back (Dance Central's media luna; documentation/research/2026-12-03-new-steps-research.json,
    ochos-traspie-etc, 4b). Her left is free in the hold, so she goes to his left first: back left, side right
    across in front of him, forward left round to his left side, a half turn. Then she comes back the same way on
    the other feet, back right, side left, forward right, and closes her left. He turns on his left foot, the right
    following, as in the giro. Steps of 60 degrees, three to the half turn."""
    path = [  # (her angle round his axis, moving foot, beats, leader cue, follower cue)
        (60, "left", 1, "Turn your chest to the left on your left foot, your right foot following", "Quick: back around your partner with your left"),
        (120, "right", 1, "Keep turning to the left", "Quick: side step with your right, across in front of your partner"),
        (180, "left", 2, "Keep turning, half way round, and hold her there", "Slow: forward around your partner with your left, to his left side"),
        (120, "right", 1, "Turn your chest back to the right", "Quick: back around your partner with your right"),
        (60, "left", 1, "Keep turning to the right", "Quick: side step with your left, across in front of your partner"),
        (0, "right", 1, "Finish facing your partner, weight still on your left", "Quick: forward with your right, back in front of your partner"),
    ]
    fl, fr = FOLL0["left"], FOLL0["right"]
    moves, turns = [], []
    prev = 0
    for phi, moving, beats, cl, cf in path:
        ll, lr, nl, nr = hold_turned(phi)
        if moving == "left":
            fl = nl
        else:
            fr = nr
        fl = {"pos": fl["pos"], "angle": r3(180 + phi)}
        fr = {"pos": fr["pos"], "angle": r3(180 + phi)}
        moves.append((beats, pose(ll, lr, "left", phi, pivot=phi - prev), pose(fl, fr, moving, 180 + phi, pivot=phi - prev), cl, cf))
        turns.append(1 if phi > prev else -1)
        prev = phi
    moves.append((1, LEAD0, FOLL0, "Stay on your left", "Quick: close your left foot to your right without weight"))
    if straight:
        # DG-138 (T2 to T4): straight steps from the collect point. Coming back, her right's "back" step lands on the
        # mark it already stands on (both are the hold turned 120 degrees), so it is a weight change without travel;
        # a pre-existing authoring question for DG-4, kept without a source to change it.
        kinds = ["back", "side", "forward", None, "side", "forward", None]
        moves = straight_steps(FOLL0, moves, kinds, turns + [-1])
    notes = [
        "Media luna means half moon. The follower walks half way round the leader and back. Going, she steps back with her left, sideways with her right across in front of him, and forward with her left round to his left side. Coming back she does the same on the other feet: back with her right, side with her left, forward with her right, and closes her left.",
        "The leader turns in place on his left foot, his axis, turning his chest to the left and then back to the right, and keeps her in front of him. She circles his standing foot at the same distance all the way.",
        "Timing: quick, quick, slow going round, then quick, quick, quick and a quick close coming back. Four counts in all.",
        "Choice made: the figure goes there and back, as Dance Central teaches it, so the couple ends facing the line of dance as it started. Most teachers stop after the half turn and walk on from there; the app needs every figure to end where it began.",
        "Choice made: the leader stays on his left foot and pivots, as in this app's giro. Teachers differ: some pivot on both feet, some collect and step back with the right.",
        "Choice made: three steps of 60 degrees to the half turn. Teachers give only back, side, forward and no angle.",
        "Teacher question: the name also covers a leg sweep in some glossaries, and the turn to the leader's right from the cross. This figure is the half giro to his left.",
    ]
    s = step("tango.media.luna", "tango", "intermediate", "Media luna", "close", notes, moves)
    if straight:
        # DG-181: her forward left (movement 2) passes through the collect point beside her standing right and steps
        # out straight along the step line from there (R1, T2: "free foot immediately brought next to the working leg",
        # https://fredosaurus.com/?p=28). Left to the solver, CouplePoseSolver.besideRoute held the free foot in the
        # turning standing foot's frame, so the 54.6 deg pivot swung it round 0.46 m from her ankle, through his feet:
        # her left shin 0.006 m from his right shin. So the route is authored on the floor: in to the collect point as
        # her feet stand before the pivot, on to the collect point as they stand after it, then out to the mark. Legs
        # 0.092 m. The pivot keeps the solver's timing (done by 0.3 of the movement, before the foot is in), as in the
        # figure before straight steps: via points leave CouplePoseSolver.collectedPivot out (agent-notes/luna-r15.md).
        # Her forward right coming back (movement 5) takes the same route beside her standing left: left to the solver
        # it passes 0.004 m into her standing foot in her sandal (DG-69, agent-notes/luna-r15.md).
        for i, standing, side in ((2, "right", -1), (5, "left", 1)):
            before, after = moves[i - 1][2], moves[i][2]
            stand = before[standing]["pos"]
            via = []
            for a in (before[standing]["angle"], after[standing]["angle"]):
                t = math.radians(a)  # her right side is (cos a, sin a), her left minus it
                via.append([r3(stand[0] + side * COLLECT_GAP * math.cos(t)), r3(stand[1] + side * COLLECT_GAP * math.sin(t))])
            s["movements"][i]["via"] = {"follower": via}
            s["movements"][i]["collect"] = {"follower": False}
    return s

def ocho_milonguero(ochos=4, stride=0.25, cross=0.06):
    """Lazy back ochos in close embrace, no hip pivot (documentation/research/2026-12-03-new-steps-research.json,
    ochos-traspie-etc, 1). The entry and exit are the cross system walk's (tango.crosswalk): a side step to his
    right, one foot's width longer than hers, and a weight change of his alone, so they walk on the same feet.
    He then walks straight forward on his two tracks while each of her back steps lands `cross` metres past her
    centre line, behind the foot she stands on, so her feet zigzag and her centre stays on one line. After an
    even number of ochos he changes weight alone again, steps forward with his left back in front of her, and
    both close."""
    assert ochos % 2 == 0, "an odd count leaves him on his right in cross system"
    LL, LR = [0.36, 0.0], [0.48, 0.0]
    FL, FR = [0.36, 0.35], [-0.06, 0.35]
    c = FL[0] + cross  # her centre line: her left foot, still on its side step mark, is already crossed
    moves = [(1, lead(-0.06, 0, *LR, "right"), foll(*FL, *FR, "left"),
              "Side step to your right, one foot's width longer than hers", "Side step to your left"),
             (1, lead(*LL, *LR, "left"), foll(*FL, *FR, "left"),
              "Bring your left foot beside your right and change weight, alone, to enter cross system", "Stay on your left foot")]
    y, fy = 0.0, 0.35
    for i in range(ochos):
        y += stride; fy += stride
        if i % 2 == 0:
            LR = [0.48, y]; FR = [c + cross, fy]
            moves.append((2, lead(*LL, *LR, "right"), foll(*FL, *FR, "right"),
                          "Walk forward with your right, straight, chest still", "Lazy ocho: back with your right, diagonally behind your left, hips still"))
        else:
            LL = [0.36, y]; FL = [c - cross, fy]
            moves.append((2, lead(*LL, *LR, "left"), foll(*FL, *FR, "left"),
                          "Walk forward with your left, straight, chest still", "Lazy ocho: back with your left, diagonally behind your right, hips still"))
    LR = [0.48, y]
    moves.append((2, lead(*LL, *LR, "right"), foll(*FL, *FR, "left"),
                  "Bring your right foot beside your left and change weight, alone, to return to parallel system", "Stay on your left foot"))
    LL = [FL[0] - 0.12, y + stride]; FR = [FL[0] - 0.12, fy + stride]
    moves.append((2, lead(*LL, *LR, "left"), foll(*FL, *FR, "right"),
                  "Walk forward with your left, back in front of her", "Walk back with your right"))
    moves.append((2, lead(*LL, LL[0] + 0.12, LL[1], "left"), foll(FR[0] + 0.12, FR[1], *FR, "right"),
                  "Close your right foot to your left without weight", "Close your left foot to your right without weight"))
    notes = [
        "Ocho milonguero is the lazy back ocho of close embrace. The follower walks back with her feet crossing behind each other, left behind right, right behind left, while her hips and chest stay facing the leader. There is no pivot: her centre goes straight back and only her legs zigzag.",
        "The leader walks straight forward in cross system, on the same feet as her: his right with her right, his left with her left. His chest stays still and square to her; he leads with the walk, not with a turn.",
        "Entry: a side step to his right, then he brings his left beside his right and changes weight alone while she stays on her left. Exit: after an even number of ochos he changes weight alone again, steps forward with his left back in front of her, and both close. These are the cross system walk's entry and exit.",
        "Timing: the side step and his weight change share count 1, the four ochos take counts 2 to 5, his second weight change count 6, the step out count 7 and the close count 8.",
        "Choice made: one ocho per count. No source gives the timing; teachers call it a walk, so it takes the walking pulse.",
        "Choice made: steps of 0.25 m, shorter than the walk, because teachers say the steps are smaller; each of her feet lands 0.06 m past her centre line. Sources give no figures.",
        "Choice made: the closed side (his right) with the cross system walk's entry, so the figure starts from the normal hold. The source description starts with a side step to his left from the basic eight. Teacher question: which side is taught first.",
    ]
    return step("tango.ocho.milonguero", "tango", "intermediate", "Ocho milonguero", "close", notes, moves)

def salida_cruzada():
    """The cross system salida (documentation/research/2026-12-03-new-steps-research.json, ochos-traspie-etc, 2;
    Howcast 'one, two, change weight, three, four'). Counts 1 and 2 are the basic eight's back and side steps; the
    leader then closes his right and changes weight alone while she stays on her right, so on counts 3 and 4 they
    walk on the same feet, his left outside her right. On count 5 he closes his left without weight as she crosses,
    which puts both back in parallel system; from count 6 on the figure is the basic eight's (tango.basic8.json).
    The tracks of counts 2 to 5 mirror the crosswalk's closed side ones on the open side."""
    moves = [
        (2, lead(-0.06, 0, 0.06, -0.35, "right"), foll(0.06, 0, -0.06, 0.35, "left"),
         "Count 1: step back with your right foot, a small step", "Count 1: step forward with your left foot"),
        (1, lead(-0.48, -0.35, 0.06, -0.35, "left"), foll(0.06, 0, -0.36, 0, "right"),
         "Count 2: side step to your left", "Count 2: side step to your right"),
        (1, lead(-0.48, -0.35, -0.36, -0.35, "right"), foll(0.06, 0, -0.36, 0, "right"),
         "And: close your right to your left and change weight, alone. Keep her on her right with the embrace", "Stay on your right foot, your left free"),
        (2, lead(-0.48, 0, -0.36, -0.35, "left"), foll(-0.24, 0.35, -0.36, 0, "left"),
         "Count 3: walk forward with your left, outside her right foot", "Count 3: walk back with your left"),
        (2, lead(-0.48, 0, -0.36, 0.35, "right"), foll(-0.24, 0.35, -0.36, 0.7, "right"),
         "Count 4: walk forward with your right", "Count 4: walk back with your right"),
        (2, lead(-0.48, 0.35, -0.36, 0.35, "right"), foll(-0.54, 0.69, -0.36, 0.7, "left"),
         "Count 5: bring your left beside your right without weight", "Count 5: cross your left foot in front of your right: the cruzada"),
        (2, lead(-0.42, 0.65, -0.36, 0.35, "left"), foll(-0.54, 0.69, -0.42, 1.0, "right"),
         "Count 6: walk forward with your left, in line with her", "Count 6: reach straight back with your right and uncross"),
        (2, lead(-0.42, 0.65, -0.18, 0.65, "right"), foll(-0.18, 1.0, -0.42, 1.0, "left"),
         "Count 7: step to the side with your right", "Count 7: step to the side with your left"),
        (2, lead(-0.30, 0.65, -0.18, 0.65, "left"), foll(-0.18, 1.0, -0.30, 1.0, "right"),
         "Count 8: close your left foot to your right and change weight", "Count 8: close your right foot to your left and change weight"),
    ]
    notes = [
        "The salida cruzada is the basic eight walked in cross system. Counts 1 and 2 are the same: he steps back with his right and to the side with his left while she steps forward with her left and to the side with her right.",
        "Then the leader changes weight alone: he closes his right to his left and stands on it, while she stays on her right. Now they walk on the same feet. Count 3: his left forward, outside her right foot, her left back. Count 4: his right forward, her right back.",
        "Count 5: he brings his left beside his right without weight while she crosses her left in front of her right. That puts them back on opposite feet, and counts 6, 7 and 8 finish as in the basic eight.",
        "The leader keeps her on her right leg during his weight change with a still embrace; if she copies it, they stay in parallel system. Teachers say level shoulders tell her there is no change.",
        "Timing: count 1 to 8 as in the basic eight, with his weight change on the and of count 2, as Howcast counts it: one, two, change weight, three, four.",
        "Choice made: the tracks are the crosswalk's mirrored. His left walks one foot's width (0.12 m) outside her right, his right walks in line with her right, and her left walks 0.12 m to her left of her right. Sources give no distances. With her right on the basic eight's diagonal instead, his right shin comes within 0.061 m of her left thigh on count 4.",
        "Many teachers leave out the back step on count 1 in social dancing; it is kept here so the figure starts from the normal hold like the basic eight.",
    ]
    return step("tango.salida.cruzada", "tango", "beginner", "Salida cruzada", "close", notes, moves)

def baldosa(style="tango", beats=2):
    """The baldosa, the six count box (documentation/research/2026-12-03-new-steps-research.json,
    ochos-traspie-etc, 4a; Dance Central's six step basic). Counts 1 to 3 are the basic eight's (tango.basic8.json):
    his right back, his left to the side, his right forward outside her right. On count 4 his left steps forward
    into her track, which tells her it is the six step and not the eight; count 5 is his right to the side and
    count 6 closes the left with weight. She mirrors, in parallel system all the way, and her feet never cross.

    The milonga baldosa (DG-40 ruling (b), agent-notes/research-argentine.md: milonga lisa is a step on every beat,
    Tanguito's milonga class notes) is the same box with one step per beat, six beats, three 2/4 bars, and the same
    marks: no source gives milonga step lengths for the box."""
    if style == "milonga":
        return milonga_baldosa(beats)
    moves = [
        (2, lead(-0.06, 0, 0.06, -0.35, "right"), foll(0.06, 0, -0.06, 0.35, "left"),
         "Count 1: step back with your right foot, a small step", "Count 1: step forward with your left foot"),
        (2, lead(B8_LEFT2, -0.35, 0.06, -0.35, "left"), foll(0.06, 0, -0.36, 0, "right"),
         "Count 2: side step to your left", "Count 2: side step to your right"),
        (2, lead(B8_LEFT2, -0.35, round(-0.36 - B8_OUT3, 3), 0, "right"), foll(-0.24, 0.37, -0.36, 0, "left"),
         "Count 3: forward with your right, outside her right foot", "Count 3: back with your left"),
        (2, lead(-0.42, 0.35, round(-0.36 - B8_OUT3, 3), 0, "left"), foll(-0.24, 0.37, -0.42, 0.7, "right"),
         "Count 4: forward with your left, into her track", "Count 4: back with your right"),
        (2, lead(-0.42, 0.35, -0.18, 0.35, "right"), foll(-0.18, 0.7, -0.42, 0.7, "left"),
         "Count 5: side step to your right", "Count 5: side step to your left"),
        (2, lead(-0.30, 0.35, -0.18, 0.35, "left"), foll(-0.18, 0.7, -0.30, 0.7, "right"),
         "Count 6: close your left foot to your right and change weight", "Count 6: close your right foot to your left and change weight"),
    ]
    notes = [
        "The baldosa (floor tile) is a six step box. Leader: back with the right, side with the left, forward with the right outside her, forward with the left, side with the right, close the left. Follower: forward left, side right, back left, back right, side left, close right.",
        "It is the basic eight without the cross: counts 1, 2 and 3 are the same, and the leader's left on count 4 steps into her track instead of outside, which tells her not to cross.",
        "One step per count, so the box takes six counts. The couple ends one step further down the line of dance than it started, which is how the box travels.",
        "Both stay in parallel system: he always stands on the opposite foot to hers.",
        "Many teachers leave out the back step on count 1, or start the box with the side step, because stepping back into the line of dance is risky on a crowded floor; it is kept here as Dance Central and Fredosaurus teach it.",
        "Choice made: his right on count 3 goes one track (0.12 m) outside her right, as in the basic eight, and his left on count 4 lands on the line her right foot travels back on. Sources say only small steps; after the side step his feet are 0.58 m apart and hers 0.42 m, as in the basic eight.",
        "In milonga lisa the same box is danced one step per beat.",
    ]
    return step("tango.baldosa", "tango", "beginner", "Baldosa", "close", notes, moves)

def milonga_baldosa(beats=1):
    """tango.baldosa's marks with one step per beat (see baldosa above)."""
    t = baldosa()
    moves = []
    for i, m in enumerate(t["movements"]):
        cl = m["cue"]["leader"].replace("Count %d:" % (i + 1), "Beat %d:" % (i + 1))
        cf = m["cue"]["follower"].replace("Count %d:" % (i + 1), "Beat %d:" % (i + 1))
        moves.append((beats, m["leader"], m["follower"], cl, cf))
    notes = [
        "The baldosa (floor tile) in milonga: the same six step box as the tango baldosa, one step on every beat, so it takes three bars of 2/4. Leader: back with the right, side with the left, forward with the right outside her, forward with the left, side with the right, close the left. Follower: forward left, side right, back left, back right, side left, close right.",
        "Stepping on every beat is milonga lisa, the plain milonga rhythm. Let the weight arrive on each beat, with no pause between steps.",
        "Both stay in parallel system: he always stands on the opposite foot to hers.",
        "Choice made: the marks are the tango baldosa's. Milonga steps are usually shorter, but no source gives lengths for the box; a teacher may want it smaller.",
    ]
    return step("milonga.baldosa", "milonga", "beginner", "Baldosa", "close", notes, moves)

def vals_box():
    """The vals box (cuadrado): forward, side, close, back, side, close, small side steps and closes that take
    weight, as in the waltz box. First written as JSON (0849e99) with one step per beat; the marks are kept.

    Timing (DG-40 ruling (d), agent-notes/research-argentine.md): "one, three, one", a teacher's vals rhythm
    ("you can do one, three, one; one, three, one", learntodancetango.com/videos/68952772): the forward step on
    beat 1 (2 beats), the side step on beat 3 (1 beat), the close on beat 1 of the next bar (3 beats), then the
    same going back. Four bars of 3/4. The ruling notes this is one choice among the rhythms teachers use."""
    moves = [
        (2, lead(-0.06, 0, 0.06, 0.3, "right"), foll(0.06, 0.65, -0.06, 0.35, "left"),
         "Beat 1: step forward with your right", "Beat 1: step back with your left"),
        (1, lead(-0.26, 0.3, 0.06, 0.3, "left"), foll(0.06, 0.65, -0.26, 0.65, "right"),
         "Beat 3: step to the side with your left", "Beat 3: step to the side with your right"),
        (3, lead(-0.26, 0.3, -0.14, 0.3, "right"), foll(-0.14, 0.65, -0.26, 0.65, "left"),
         "Beat 1: close your right foot to your left and change weight, hold the bar",
         "Beat 1: close your left foot to your right and change weight, hold the bar"),
        (2, lead(-0.26, 0, -0.14, 0.3, "left"), foll(-0.14, 0.65, -0.26, 0.35, "right"),
         "Beat 1: step back with your left", "Beat 1: step forward with your right"),
        (1, lead(-0.26, 0, 0.06, 0, "right"), foll(0.06, 0.35, -0.26, 0.35, "left"),
         "Beat 3: step to the side with your right", "Beat 3: step to the side with your left"),
        (3, lead(-0.06, 0, 0.06, 0, "left"), foll(0.06, 0.35, -0.06, 0.35, "right"),
         "Beat 1: close your left foot to your right and change weight, hold the bar",
         "Beat 1: close your right foot to your left and change weight, hold the bar"),
    ]
    notes = [
        "Six steps in four bars: forward, side, close, then back, side, close. The rhythm is one, three, one: step on beat 1, side on beat 3, close on the next beat 1 and let the rest of that bar go by.",
        "The leader steps forward with the right, then the follower steps back with the left, and both travel the same way to the leader's left on the side step, then return.",
        "Choice made: one, three, one is one of the vals rhythms teachers use; others step on every beat or on the ones only. The side steps are small and the closes take weight, as in the waltz box. A teacher should check how the local vals is taught.",
    ]
    return step("vals.box", "vals", "beginner", "Vals box (cuadrado)", "close", notes, moves)

def tango_traspie(stride=0.25):
    """The walk with a traspie, a triple step (Tejas Tango glossary: 'Cross foot; triple step', a syncopated walking
    step; Mucho Mas Que Baile's traspies en linea: the foot steps, the back foot marks in place, the front foot
    marks in place). Three weight changes in two counts, quick, quick, slow, with only the first one travelling.
    The research file has no tango traspie (it covers the milonga ones, ochos-traspie-etc 3a to 3c), so this is
    the milonga traspie en linea danced in the tango walk.

    Timing (DG-83, ruling in agent-notes/research-argentine.md): double time across two counts, quick on count 2
    (1 beat), quick on the and of 2 (1 beat), slow on count 3 (2 beats). It was 0.5, 0.5 and 1 beat inside one
    count, which is twice double time. Then a walk on count 4, the close with weight on count 5 and a hold on
    count 6, so the figure is six counts and ends with the leader's weight on his left. No source gives a count
    sheet for a traspie in the tango walk; the ruling applies the general definition of double time."""
    s = stride
    moves = [
        (2, lead(-0.06, 0, 0.06, s, "right"), foll(0.06, 0.35 + s, -0.06, 0.35, "left"),
         "Count 1, slow: walk forward with your right, a short step", "Count 1, slow: walk back with your left"),
        (1, lead(-0.06, 2 * s, 0.06, s, "left"), foll(0.06, 0.35 + s, -0.06, 0.35 + 2 * s, "right"),
         "Count 2, quick: forward with your left, a short step", "Count 2, quick: back with your right, a short step"),
        (1, lead(-0.06, 2 * s, 0.06, s, "right"), foll(0.06, 0.35 + s, -0.06, 0.35 + 2 * s, "left"),
         "And, quick: weight back onto your right behind, in place", "And, quick: weight forward onto your left in front, in place"),
        (2, lead(-0.06, 2 * s, 0.06, s, "left"), foll(0.06, 0.35 + s, -0.06, 0.35 + 2 * s, "right"),
         "Count 3, slow: weight forward onto your left again, in place", "Count 3, slow: weight back onto your right again, in place"),
        (2, lead(-0.06, 2 * s, 0.06, 3 * s, "right"), foll(0.06, 0.35 + 3 * s, -0.06, 0.35 + 2 * s, "left"),
         "Count 4, slow: walk forward with your right", "Count 4, slow: walk back with your left"),
        (2, lead(-0.06, 3 * s, 0.06, 3 * s, "left"), foll(0.06, 0.35 + 3 * s, -0.06, 0.35 + 3 * s, "right"),
         "Count 5: close your left foot to your right and change weight", "Count 5: close your right foot to your left and change weight"),
        (2, lead(-0.06, 3 * s, 0.06, 3 * s, "left"), foll(0.06, 0.35 + 3 * s, -0.06, 0.35 + 3 * s, "right"),
         "Count 6: hold on your left", "Count 6: hold on your right"),
    ]
    notes = [
        "A traspie is a triple step: three changes of weight in the time of two steps. Here it sits in the walk on counts 2 and 3, between slow walking steps.",
        "Leader: walk forward with the right on count 1. Step forward with the left on count 2 (quick), rock back onto the right behind without moving it on the and (quick), and rock forward onto the left again on count 3 (slow). Walk forward with the right on count 4, close the left with weight on count 5 and hold on count 6.",
        "Follower: walk back with the left on count 1. Step back with the right on count 2 (quick), rock forward onto the left in front on the and (quick), and back onto the right again on count 3 (slow). Walk back with the left on count 4, close the right with weight on count 5 and hold on count 6.",
        "Only the first step of the triple travels. The other two are weight changes on the spot, so the feet stay apart from count 2 to count 3.",
        "The leader leads it with his chest: a small forward pulse, back, and forward again. Both dance the same rhythm at the same moment, so keep the embrace close and the steps short.",
        "Choice made: the triple is in double time across two counts, quick on 2, quick on the and, slow on 3: three steps in the time of two walking steps. Some teachers dance the triple evenly, or on the and before the count. The hold on count 6 could as well be a walk. Steps are 0.25 m, shorter than the plain walk, because traspies are danced compact.",
        "Sources found describe the traspie mainly in milonga; no source gave a count sheet for the tango walk, so this figure applies the milonga traspie en linea to the tango walk with the general double time rhythm. Ask a teacher to check it.",
    ]
    return step("tango.traspie", "tango", "intermediate", "Traspie in the walk", "close", notes, moves)

def milonga_traspie_box():
    """The traspie on the box (documentation/research/2026-12-03-new-steps-research.json, ochos-traspie-etc, 3a;
    Yang, Tanguito, Fredosaurus): forward step slow, side step with part weight and a rebound quick quick, close
    slow. The app has no partial weight, so the side step takes the weight for its half beat and the rebound
    gives it back to the other foot without moving the feet. The close takes a full count so the figure is
    whole counts."""
    moves = [
        (1, lead(-0.06, 0, 0.06, 0.25, "right"), foll(0.06, 0.6, -0.06, 0.35, "left"),
         "Slow: forward with your right", "Slow: back with your left"),
        (0.5, lead(-0.30, 0.25, 0.06, 0.25, "left"), foll(0.06, 0.6, -0.30, 0.6, "right"),
         "Quick: side step to your left with part of your weight", "Quick: side step to your right, light, part of your weight"),
        (0.5, lead(-0.30, 0.25, 0.06, 0.25, "right"), foll(0.06, 0.6, -0.30, 0.6, "left"),
         "Quick: rebound, push off the left back onto your right", "Quick: rebound back onto your left"),
        (2, lead(-0.06, 0.25, 0.06, 0.25, "left"), foll(0.06, 0.6, -0.06, 0.6, "right"),
         "Slow: close your left to your right and change weight", "Slow: close your right to your left and change weight"),
    ]
    notes = [
        "The first traspie most teachers show: a forward step, a side step that rebounds, and a close.",
        "Leader: forward with the right (slow). Side step left with only part of the weight (quick) and push straight back onto the right (quick). Close the left to the right and take the weight (slow).",
        "Follower: back with the left (slow). Side step right, light (quick), and rebound onto the left (quick). Close the right to the left with weight (slow).",
        "Both rebound in the same direction at the same moment; the leader leads it with the embrace, not the arms.",
        "Choice made: in the app the side step takes the weight for its half beat, because a figure cannot show part weight. Side steps are 0.24 m, short, as milonga steps are.",
        "The close takes a whole count, so the figure is two counts and the next figure starts on a count. It ends where the baldosa begins, so it chains with the box.",
    ]
    return step("milonga.traspie.box", "milonga", "intermediate", "Traspié on the box", "close", notes, moves)


def milonga_traspie_back():
    """The traspie back, version A (documentation/research/2026-12-03-new-steps-research.json,
    ochos-traspie-etc, 3b; Yang): his right back with part weight (quick), rebound onto the left (quick), full
    weight back onto the right (slow). Version A ends on the other foot, so the left then closes to the right
    with weight to come home to the start shape. DG-82 ruling (agent-notes/research-argentine.md, low confidence):
    keep the close and cite Tanguito's "collect and change your weight immediately" for it, notes only."""
    moves = [
        (0.5, lead(-0.06, 0, 0.06, -0.25, "right"), foll(0.06, 0.1, -0.06, 0.35, "left"),
         "Quick: back with your right, part of your weight", "Quick: forward with your left, part of your weight"),
        (0.5, lead(-0.06, 0, 0.06, -0.25, "left"), foll(0.06, 0.1, -0.06, 0.35, "right"),
         "Quick: rebound forward onto your left", "Quick: rebound back onto your right"),
        (1, lead(-0.06, 0, 0.06, -0.25, "right"), foll(0.06, 0.1, -0.06, 0.35, "left"),
         "Slow: push from the left and take all your weight back onto the right", "Slow: all your weight forward onto your left"),
        (2, lead(-0.06, -0.25, 0.06, -0.25, "left"), foll(0.06, 0.1, -0.06, 0.1, "right"),
         "Close your left to your right and change weight", "Close your right to your left and change weight"),
    ]
    notes = [
        "The traspie back: the leader rocks back, quick, quick, slow, and the follower rocks forward with him.",
        "Leader: right foot back with about half the weight (quick), push back onto the left, which never moved (quick), then push from the left and take all the weight on the right behind (slow). Close the left back to the right with weight.",
        "Follower: left foot forward with part of the weight (quick), back onto the right (quick), all the weight forward onto the left (slow). Close the right forward to the left with weight.",
        "Only the first step travels; the rebound and the slow change weight between feet that stay where they are.",
        "The leader steps back against the line of dance, so look before you step; on a crowded floor dance it small.",
        "The close at the end follows a teacher's rule for the traspie, 'After the rebound, collect and change your weight immediately' (Tanguito, milonga class notes), so the figure ends in the shape it starts in. Yang's traspie back is shown ending on the right foot one step back, and teachers also go on with a side step or repeat it on the other foot; no source shows this back version closing, so a teacher should check it. The app shows the half weight as a full change for the quick.",
    ]
    return step("milonga.traspie.back", "milonga", "intermediate", "Traspié back", "close", notes, moves)

# Basic eight sizes, the app's choices (see its teaching notes and DG-62): count 3 outside distance and count 6 stride.
# Count 3 was 0.14 m while one track (0.12) measured 0.052 m between the legs on the old rig; on the rig at b2154da
# 0.12 measures 0.0736 m (basic8, at count 6 to 7; count 3 and 4 0.080 and 0.077), tango.baldosa 0.0767 and
# milonga.baldosa 0.0769, all over the 0.072 m margin, so it is one track again (DG-62, agent-notes/content-r12.md).
# 0.10 measures 0.0646. A full 0.35 m count 6 still measures 0.0297 m, so B8_STRIDE6 stays 0.30. B8_LEFT2 is his
# left on count 2: at -0.42 his count 3 right landed 0.06 m to the LEFT of it, crossing his feet (solver-r12,
# held as DG-138 rows basic8, baldosa and milonga.baldosa leader 2). At -0.52 the right lands 0.04 m to the right
# of it and the three leader 2 rows pass; legs 0.0736 (basic8), 0.0971 (both baldosas). Wider fails other checks
# through the milonga baldosa, whose side step takes one beat: at -0.55 and -0.58 his right forearm passes
# through her (HumanRigTests.backArmsWrapRoundThePartner, beat 1.94 of the figure), and -0.58 also bends his
# pelvis height rate 0.051 m per beat (milonga bound 0.042). Measured 2026-12-05, agent-notes/content-r12.md.
B8_OUT3, B8_STRIDE6, B8_LEFT2 = 0.12, 0.30, -0.52

def basic8():
    """The basic eight, moved here from hand written JSON so its foot routes can be authored (DG-138). Values
    are as they were; the file is regenerated in this script's layout, so only its whitespace and number spelling
    (0.00 as 0.0) changed."""
    def f(x, y, a):
        return {"pos": [x, y], "angle": a}

    def p(l, r, w, torso, pivot=0):
        return {"left": l, "right": r, "weight": w, "torso": torso, "pivot": pivot}

    # Count 3: his right B8_OUT3 outside her right (her right stands at -0.36); his left on count 4 at -0.48, on or
    # just inside that line (the salida cruzada's count 5 is the same mark). Count 6: both step B8_STRIDE6 (his left
    # from 0.35, her right from 0.70).
    # In heels (DG-69) she stands about 4.5 cm taller on the same legs, so her legs come nearer his. Her count 3 back
    # step lands 0.37 from his line (was 0.35) and her cruzada sits 0.01 m in front of her right (was 0.03, here and
    # in the salida cruzada): with the 7.5 cm sandal her legs then keep 0.0739 m from his (0.0609 before, his left shin
    # and her left shin as he walks in on count 6) and her count 6 back step lands on the ball (-13.4 deg, was -0.56);
    # barefoot 0.0865 (0.0736). The baldosas keep counts 1 to 3 the basic eight's, so they take the 0.37 too. The
    # 0.02 m moves are the app's own, the smallest that cleared both (agent-notes/heels-r15.md).
    X3 = round(-0.36 - B8_OUT3, 3)
    X4 = -0.48
    Y6 = round(0.35 + B8_STRIDE6, 3)
    F6 = round(0.70 + B8_STRIDE6, 3)

    start = {"leader": p(f(-0.06, 0.0, 0), f(0.06, 0.0, 0), 'left', 0),
             "follower": p(f(0.06, 0.35, 180), f(-0.06, 0.35, 180), 'right', 180)}
    return step('tango.basic8', 'tango', 'beginner', 'Basic 8 (salida básica)', 'close',
        [
         "Eight counts, one weight change on every count.",
         "Count 2 is the side step. The leader steps a little further to his left than she steps to her right, so his right foot has room to pass outside her.",
         "Count 3: the leader walks forward with the right outside the follower's right leg, on the open side of the embrace (his left arm, her right). Count 4: his left walks forward and starts to bring him back in front of her, and she walks back a little toward him.",
         "Count 5 is the cruzada: the follower crosses the left foot in front of the right, a very small step. The leader only closes: his right foot arrives beside his left and takes the weight, with no travel forward.",
         "Count 6: the leader's left walks forward in line, on the track of her right foot, as her right reaches straight back by the same length and she uncrosses. Counts 7 and 8 are a side step (his right, her left) and a close.",
         "Choice made: on count 3 his right foot lands one track (0.12 m) outside her right foot. Sources say outside her right leg and give no distance.",
         "Choice made: her back step on count 3 is a little longer than his forward step, so her legs keep room from his when she dances in heels. Sources give no length.",
         "Choice made: after the side step on count 2 his feet are 0.58 m apart and hers 0.42 m, so on count 3 his right lands outside her right foot and still 0.04 m to the right of his left, without crossing his feet. Sources say only that he steps a little further.",
         "Choice made: sources differ on who closes the sideways gap after count 3 and when. Here she comes 0.06 m toward him on count 4, his left lands just inside the line of his right foot, and his right closes on the inside on count 5.",
         "Choice made: her crossed left foot sits 0.12 m to her right of her right foot and 0.01 m in front of it. Sources say only that the cross is very small. A tighter cross (0.08 m beside, 0.08 m in front) measured 0.045 m between the legs in the app as he closes.",
         "Choice made: count 6 is 0.30 m for both dancers, shorter than an ordinary 0.35 m stride. No source shortens this step. In the app a full stride takes his left foot past her crossed foot and the legs measure 0.017 m apart at best, so 0.30 m is the app's own constraint and not a teaching point.",
        ],
        [
         (2, p(f(-0.06, 0.0, 0), f(0.06, -0.35, 0), 'right', 0),
          p(f(0.06, 0.0, 180), f(-0.06, 0.35, 180), 'left', 180),
          "Step back with your right foot", "Step forward with your left foot"),
         (2, p(f(B8_LEFT2, -0.35, 0), f(0.06, -0.35, 0), 'left', 0),
          p(f(0.06, 0.0, 180), f(-0.36, 0.0, 180), 'right', 180),
          "Side step to your left, a little further than she goes", "Side step to your right"),
         (2, p(f(B8_LEFT2, -0.35, 0), f(X3, 0.0, 0), 'right', 0),
          p(f(-0.24, 0.37, 180), f(-0.36, 0.0, 180), 'left', 180),
          "Walk forward with your right, outside her, on your left", "Walk back with your left; he passes outside on your right"),
         (2, p(f(X4, 0.35, 0), f(X3, 0.0, 0), 'left', 0),
          p(f(-0.24, 0.37, 180), f(-0.42, 0.7, 180), 'right', 180),
          "Walk forward with your left, starting to come back in front of her", "Walk back with your right, a little toward him"),
         (2, p(f(X4, 0.35, 0), f(-0.36, 0.35, 0), 'right', 0),
          p(f(-0.54, 0.69, 180), f(-0.42, 0.7, 180), 'left', 180),
          "Close your right foot beside your left and change weight", "Cross your left foot in front of your right: the cruzada"),
         (2, p(f(-0.42, Y6, 0), f(-0.36, 0.35, 0), 'left', 0),
          p(f(-0.54, 0.69, 180), f(-0.42, F6, 180), 'right', 180),
          "Walk forward with your left, in line with her", "Reach straight back with your right and uncross"),
         (2, p(f(-0.42, Y6, 0), f(-0.18, Y6, 0), 'right', 0),
          p(f(-0.18, F6, 180), f(-0.42, F6, 180), 'left', 180),
          "Step to the side with your right", "Step to the side with your left"),
         (2, p(f(-0.3, Y6, 0), f(-0.18, Y6, 0), 'left', 0),
          p(f(-0.18, F6, 180), f(-0.3, F6, 180), 'right', 180),
          "Close your left foot to your right and change weight", "Close your right foot to your left and change weight"),
        ],
        start=start)

def ocho_cortado():
    """The ocho cortado, moved here from hand written JSON (8231dc0) so its foot routes can be authored (DG-138).
    The poses are written out as they were, whole numbers kept whole, so the JSON regenerates byte identical."""
    def f(x, y, a):
        return {"pos": [x, y], "angle": a}

    def p(l, r, w, torso, pivot=0):
        return {"left": l, "right": r, "weight": w, "torso": torso, "pivot": pivot}

    start = {"leader": p(f(-0.06, 0, 0), f(0.06, 0, 0), "left", 0),
             "follower": p(f(0.06, 0.35, 180), f(-0.06, 0.35, 180), "right", 180)}
    # Close embrace (DG-179, research T13): the cut returns both dancers to the feet they started on, so the figure
    # cannot stand open past its first step, and danced upright at the open distance it either crowds her feet or
    # his legs. Fredosaurus (?p=118): it "can be done in either open or close embrace"; Dymek keeps chest contact.
    return step("tango.ocho.cortado", "tango", "intermediate", "Ocho cortado", "close",
        ["A cut ocho: the follower starts a forward ocho, the leader stops it, and the follower turns back square before the couple walks on and closes.",
         "The cut is the pause and reversal on count 2. The follower's chest stays toward the leader while the hips pivot, as in a normal ocho.",
         "Choice made: this is the most commonly taught outline, a forward ocho step, a stop that squares the couple, then a walk and close. Teachers differ on the exact feet and on what follows the cut, so a teacher should check it."],
        # Her forward ocho step lands 0.07 m behind his line, 0.02 m farther than before, so in heels (DG-69) her left shin
        # keeps 0.0749 m from his as he steps forward on count 3 (0.0576 before; barefoot 0.0770, was 0.0609).
        # The app's own choice, no source gives the distance (agent-notes/heels-r15.md).
        # Her chest in the cut stays square to his, which has turned -15: "The follower's chest stays toward the leader
        # while the hips pivot" (the note below; Fredosaurus ?p=28), 30 deg off her feet at 135, inside the T4 60. Square
        # to the room (180) put her left shoulder 0.12 to 0.16 m to his left, out of reach of his right shoulder blade
        # (HumanRigTests.handsRestOnThePartnersBack at 1.81 to 2.32; measured 2026-12-08, agent-notes/content-r14.md).
        [(2, p(f(-0.06, 0, 0), f(0.06, -0.3, 0), "right", -15),
          p(f(-0.1, 0.07, 135), f(-0.06, 0.35, 135), "left", 165, -45),
          "Step back with your right, turning your chest to the right", "Pivot and step forward with your left"),
         (2, p(f(-0.06, 0, 0), f(0.06, -0.3, 0), "left", 0),
          p(f(-0.1, 0.07, 180), f(-0.06, 0.35, 180), "right", 180, 45),
          "Stop the ocho: change weight onto your left and bring your chest back to the middle",
          "Pivot to face your partner and change weight onto your right"),
         (2, p(f(-0.06, 0, 0), f(0.06, 0.3, 0), "right", 0),
          p(f(0.06, 0.65, 180), f(-0.06, 0.35, 180), "left", 180),
          "Walk forward with your right", "Walk back with your left"),
         (2, p(f(-0.06, 0.3, 0), f(0.06, 0.3, 0), "left", 0),
          p(f(0.06, 0.65, 180), f(-0.06, 0.65, 180), "right", 180),
          "Close your left foot to your right and change weight", "Close your right foot to your left and change weight")],
        start=start)

steps = [
    ("tango", walk("tango.walk", "tango", 2, 0.35, "Walk and close")),
    ("tango", pause("tango.pause", "tango", 2)),
    ("tango", rock("tango.rock", "tango", "beginner", "Rock step (cadencia)", 2, 2,
                   ["Rock forward and back in place, then bring the free foot home without weight.",
                    "Useful to wait for the music or to change direction."])),
    ("tango", cruzada()),
    ("tango", ochos(back=True)),
    ("tango", ochos(back=False)),
    # giro.left: with straight steps alone her trailing left thigh passed his right shin at 0.013 m at the end of the
    # first side step. His free right collected behind (U1) and her hips toward him at that landing (U1, hips_at=(1,))
    # keep the legs 0.06 m apart or more (agent-notes/giro2-r14.md).
    ("tango", close_round(giro("tango.giro.left", "tango", "Giro to the left",
                   ["The follower walks around the leader in the molinete cycle: forward, side, back, side. Her left foot crosses in front of her, her right opens to the side, her left crosses behind her, her right opens to the side again.",
                    "The leader turns in place on his left foot, his axis, and keeps the follower in front. She circles his standing foot, not the middle of the couple, and stays the same distance from it all the way round.",
                    "The leader stands on one leg: his free right foot stays collected beside and a little behind his left while she crosses in front of him. At the end of her first side step her hips face him while her feet point along the step.",
                    "One turn is one cycle, four steps of a quarter turn each, as teachers describe the giro.",
                    "Choice made: she circles 0.395 m from his standing foot to the middle of her feet, the hold's 0.355 m with the embrace opened 0.04 m while she circles; salon teachers open the embrace in turns. The only figure a source gives for the circle is 0.15 to 0.30 m foot to foot in close embrace; at 0.30 m her legs pass 0.040 m from his right leg in this app's figures, under the app's 0.06 m rule. The app's leg clearance rule, in her heels, sets the opening inside the sourced open embrace band, not a source.",
                    "Her left closes round her circle, not straight across, so it passes in front of his right leg rather than through it.",
                    "One step on each of four counts. Her last step lands on count 4 and her left foot closes beside it, without weight, in the second half of that count.",
                    "No extra room on the far side of the turn. How much wider the far side is depends on the embrace, the leader, his footwork and the tempo."],
                   steps_per_turn=GIRO_STEPS, beats=GIRO_BEATS, radius=HOLD_RADIUS + GIRO_OPEN, straight=True, his_collect=True,
                   square_chest=False, hips_at=(1,)))),
    ("tango", giro("tango.giro.right", "tango", "Giro to the right",
                   ["The follower walks around the leader to his right, clockwise, toward the closed side of the embrace, in the molinete cycle: side, back, side, forward. Her left foot opens to the side, her right crosses behind her, her left opens to the side again, her right crosses in front of her.",
                    "The leader turns in place on his left foot, his axis, turning his chest to the right a little ahead of her, and keeps the follower in front. She circles his standing foot at the same distance all the way round, the embrace opened 0.04 m while she circles, as in the giro to the left. He finishes with his weight still on his left.",
                    "Choice made: the cycle starts with her side step because her left foot is free in the hold, and the back cross comes before the front cross, as in the clockwise molinete Tango Secrets describes. Teachers also start it from the cross with her right foot forward.",
                    "One turn is one cycle, four steps of a quarter turn each, as in the giro to the left.",
                    "Teacher question: sources differ on whether the leader turns on his left foot or his right, and on which foot he finishes. This figure keeps him on his left, so it starts and ends in the normal hold.",
                    "One step on each of four counts. Her last step lands her right foot on its starting mark on count 4, and her left foot closes beside it, without weight, in the second half of that count."],
                   steps_per_turn=GIRO_STEPS, beats=GIRO_BEATS, radius=HOLD_RADIUS + GIRO_OPEN, direction="right", straight=True)),
    ("tango", media_luna(straight=True)),
    ("tango", ocho_milonguero()),
    ("tango", salida_cruzada()),
    ("tango", baldosa()),
    ("tango", tango_traspie()),
    ("milonga", walk("milonga.walk", "milonga", 1, 0.30, "Milonga walk")),
    ("milonga", pause("milonga.pause", "milonga", 2)),
    ("milonga", rock("milonga.traspie", "milonga", "intermediate", "Traspié", 0.5, 1,
                     ["Quick, quick, slow: rock forward and back in double time, then bring the foot home.",
                      "Keep the steps small; milonga is fast."])),
    ("milonga", milonga_traspie_box()),
    ("milonga", baldosa("milonga", 1)),
    ("milonga", milonga_traspie_back()),
    ("vals", walk("vals.walk", "vals", 3, 0.35, "Vals walk")),
    ("vals", pause("vals.pause", "vals", 3)),
    ("vals", vals_box()),
    ("vals", ochos(back=True, style="vals", beats=3)),
    ("vals", giro("vals.turn", "vals", "Vals turn",
                  ["The follower walks around the leader in the molinete cycle, starting with the back step: back, side, forward, side. He turns in place on his left foot and she circles it, the same distance from it all the way round.",
                   "The leader stands on one leg: his free right foot stays collected beside and a little behind his left while she crosses in front of him.",
                   "Timing: back on beat 1, side on beat 2, the one quick step, then forward on the next beat 1 and side on the beat 1 after. Count 1 2 . 1 . . 1 . . for each cycle. Never step on all three beats of a bar.",
                   "Choice made: the cycle is danced twice, eight steps of 45 degrees, so each cycle is a half turn in three bars and the full turn takes six bars. Teachers describe four steps of 90 degrees, a full turn in three bars. In this app's figures four steps leave at best 0.054 m between her arriving knee and his standing leg, and the app's own rule asks for 0.06 m between the partners' legs. This is the app's constraint, not a teaching source.",
                   "Her last step lands on beat 1 of bar six. Her left foot closes beside it, without weight, on beat 3 of that bar, and the next figure starts on beat 1.",
                   "Choice made: she circles at the distance of the hold, 0.355 m from his standing foot to the middle of her feet. The only figure a source gives is 0.15 to 0.30 m foot to foot in close embrace; at 0.30 m her legs pass 0.023 m from his right leg in this app's figures. The app's leg clearance rule and the hold set this radius, not a source.",
                   "Close embrace couples often turn only half or three quarters of the way; this figure goes all the way round."],
                  steps_per_turn=8, beats=[1, 2, 3, 3, 1, 2, 3, 2, 1], radius=None, first="back", straight=True, his_collect=True,
                  square_chest=False)),
    ("tango", ocho_cortado()),
    ("tango", basic8()),
]

def dump(obj):
    # One pose per line, like the hand-written basic 8.
    def p(x):
        return json.dumps(x, ensure_ascii=False)
    lines = ["{"]
    keys = ["schema_version", "id", "dance", "style", "level", "name", "embrace", "reviewed"]
    for k in keys + [k for k in ["chest_from_pelvis"] if k in obj]:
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

def main(out):
    for style, s in steps:
        d = os.path.join(out, style)
        os.makedirs(d, exist_ok=True)
        path = os.path.join(d, s["id"] + ".json")
        foot_routes.apply(s)
        json.loads(dump(s))
        with open(path, "w") as fh:
            fh.write(dump(s))
        print(path)

if __name__ == "__main__":
    main(sys.argv[1])
