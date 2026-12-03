"""Authoring aid: writes release 1 step JSON. Usage: python3 scripts/content/author_steps.py Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps
The JSON files are the source of truth; rerun this only when changing these figures, then run the DanceGuruKit tests."""
import json, math, os, sys

OUT = sys.argv[1]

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

def ochos(back):
    # Follower pivots on the standing foot, then steps. Facing angles: 180 is towards the leader.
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
        F = [((-0.10, 0.05), (-0.06, 0.35)), ((-0.10, 0.05), (0.10, -0.25)),
             ((0.10, -0.55), (0.10, -0.25)), ((0.10, -0.55), (-0.02, -0.55))]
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
    moves = []
    for i in range(4):
        (flx, fly), (frx, fry) = F[i]
        (llx, lly), (lrx, lry) = Ld[i]
        moves.append((2,
            lead(llx, lly, lrx, lry, weights_l[i], torso=torso[i]),
            foll(flx, fly, frx, fry, weights_f[i], torso=180, a=fa[i], pivot=piv[i]),
            cues[i][0], cues[i][1]))
    return step(idv, "tango", "intermediate", name, "open", notes, moves)

def giro(idv, style, name, n_travel, beats, notes, far_side_room=0.0):
    """Follower walks once around the leader, counterclockwise (to the leader's left).
    The leader stays on his left foot (x -0.06) and turns on it, the right foot following; that standing
    foot is his axis, and the follower circles it, not the couple's centre (agent-notes/giro.md, DG-42).
    The whole hold turns rigidly about his axis: every movement end is the start hold rotated by the
    turn, so the turn starts and ends in the normal hold and she stays at the hold distance from his
    standing foot (0.355 m from it to her centre).
    `far_side_room` is extra distance from his axis halfway round (phi 180), easing in and out so the start
    and end stay in the hold. How much room the far side needs depends on the embrace, the leader, his
    footwork and the tempo; 0 is the taught ideal of equal steps on a round circle.
    With an even number of travelling steps the last one lands her right in place and her left closes
    without weight; with an odd number the last lands her left and her right closes with weight. Both
    end on her right, as the hold starts."""
    ax, ay = -0.06, 0.0  # the leader's standing left foot

    def rot(x, y, phi):
        t = math.radians(phi)
        return (x*math.cos(t) - y*math.sin(t), x*math.sin(t) + y*math.cos(t))

    def room(phi):
        return far_side_room * (1 - math.cos(math.radians(phi))) / 2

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

    step_deg = 360 / n_travel
    fl, fr = ffoot(0, "left"), ffoot(0, "right")
    words = ["Forward around your partner with your", "Side step with your", "Back around your partner with your", "Side step with your"]
    moves = []
    prev = 0
    moving = "right"
    for k in range(1, n_travel + 1):
        phi = step_deg * k
        moving = "left" if k % 2 == 1 else "right"
        if moving == "left":
            fl = ffoot(phi, "left")
        else:
            fr = ffoot(phi, "right")
        fl = {"pos": fl["pos"], "angle": r3(180 + phi)}
        fr = {"pos": fr["pos"], "angle": r3(180 + phi)}
        L = pose(foot(ax, ay, phi), lfoot_r(phi), "left", phi, pivot=phi - prev)
        F = pose(fl, fr, moving, 180 + phi, pivot=phi - prev)
        moves.append((beats, L, F, "Stay on your left and turn your chest, letting your right foot follow",
                      f"{words[(k-1) % 4]} {moving}"))
        prev = phi
    L = pose(foot(ax, ay, 360), lfoot_r(360), "left", 360)
    if moving == "left":
        fr = ffoot(360, "right")
        fr = {"pos": fr["pos"], "angle": r3(540)}
        cue = "Close your right foot to your left and change weight"
    else:
        fl = ffoot(360, "left")
        fl = {"pos": fl["pos"], "angle": r3(540)}
        cue = "Close your left foot to your right without weight"
    F = pose(fl, fr, "right", 540)
    moves.append((beats, L, F, "Finish facing your partner, weight still on your left", cue))
    return step(idv, style, "intermediate", name, "close", notes, moves)

steps = [
    ("tango", walk("tango.walk", "tango", 2, 0.35, "Walk and close")),
    ("tango", pause("tango.pause", "tango", 2)),
    ("tango", rock("tango.rock", "tango", "beginner", "Rock step (cadencia)", 2, 2,
                   ["Rock forward and back in place, then bring the free foot home without weight.",
                    "Useful to wait for the music or to change direction."])),
    ("tango", cruzada()),
    ("tango", ochos(back=True)),
    ("tango", ochos(back=False)),
    ("tango", giro("tango.giro.left", "tango", "Giro to the left", 7, 2,
                   ["The follower walks once around the leader: forward, side, back, side.",
                    "The leader turns in place on his left foot, his axis, and keeps the follower in front. She circles his standing foot, not the middle of the couple, staying at the distance of the hold.",
                    "Choice made: no extra room on the far side of the turn (far side room 0 m). How much wider the far side is depends on the embrace, the leader, his footwork and the tempo; circling his axis at the hold distance already keeps her legs clear of his right leg."],
                   far_side_room=0.0)),
    ("milonga", walk("milonga.walk", "milonga", 1, 0.30, "Milonga walk")),
    ("milonga", pause("milonga.pause", "milonga", 2)),
    ("milonga", rock("milonga.traspie", "milonga", "intermediate", "Traspié", 0.5, 1,
                     ["Quick, quick, slow: rock forward and back in double time, then bring the foot home.",
                      "Keep the steps small; milonga is fast."])),
    ("vals", walk("vals.walk", "vals", 3, 0.35, "Vals walk")),
    ("vals", pause("vals.pause", "vals", 3)),
    ("vals", giro("vals.turn", "vals", "Vals turn", 8, 1,
                  ["One step on every beat while the follower walks once around the leader, circling his standing foot.",
                   "Three bars: eight steps around him, then she brings her left foot beside her right without weight.",
                   "Choice made: eight smaller steps rather than five larger ones, so each step turns her 45 degrees. Close embrace couples often turn only half or three quarters of the way; this figure goes all the way round.",
                   "Choice made: no extra room on the far side of the turn (far side room 0 m). How much wider the far side is depends on the embrace, the leader, his footwork and the tempo."],
                  far_side_room=0.0)),
]

def dump(obj):
    # One pose per line, like the hand-written basic 8.
    def p(x):
        return json.dumps(x, ensure_ascii=False)
    lines = ["{"]
    keys = ["schema_version", "id", "dance", "style", "level", "name", "embrace", "reviewed"]
    for k in keys:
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
            f'     "cue": {p(m["cue"])}}}']))
    lines.append(",\n".join(ms))
    lines.append("  ]")
    lines.append("}")
    return "\n".join(lines) + "\n"

for style, s in steps:
    d = os.path.join(OUT, style)
    os.makedirs(d, exist_ok=True)
    path = os.path.join(d, s["id"] + ".json")
    json.loads(dump(s))
    with open(path, "w") as fh:
        fh.write(dump(s))
    print(path)
