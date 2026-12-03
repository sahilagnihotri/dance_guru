"""Authoring aid for three Argentine tango figures from DG-65: parada with pasada, sacada and sanguchito.
Usage: python3 scripts/content/author_steps_sacada.py Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps
The JSON files are the source of truth; rerun this only when changing these figures, then run the DanceGuruKit tests.

The helpers are copied from author_steps.py (owned by another script) so that this file stands on its own.
Frame: the leader faces +y at angle 0, the follower faces him at 180, +x is the leader's right, angles grow
counterclockwise. A foot facing angle a points along (-sin a, cos a); the dancer's right is (cos a, sin a)."""
import json, math, os, sys


def r3(v):
    v = round(v, 3)
    return 0.0 if v == 0 else v


def foot(x, y, a):
    return {"pos": [r3(x), r3(y)], "angle": r3(a)}


def pose(l, r, w, torso, pivot=0):
    return {"left": l, "right": r, "weight": w, "torso": r3(torso), "pivot": r3(pivot)}


def lead(lx, ly, rx, ry, w, torso=0, a=0, pivot=0, la=None, ra=None):
    return pose(foot(lx, ly, a if la is None else la), foot(rx, ry, a if ra is None else ra), w, torso, pivot)


def foll(lx, ly, rx, ry, w, torso=180, a=180, pivot=0, la=None, ra=None):
    return pose(foot(lx, ly, a if la is None else la), foot(rx, ry, a if ra is None else ra), w, torso, pivot)


LEAD0 = lead(-0.06, 0, 0.06, 0, "left")
FOLL0 = foll(0.06, 0.35, -0.06, 0.35, "right")


def step(id, level, name, embrace, notes, moves):
    beat = 0
    movements = []
    for beats, l, f, cl, cf in moves:
        movements.append({"start_beat": beat, "beats": beats, "leader": l, "follower": f,
                          "cue": {"leader": cl, "follower": cf}})
        beat += beats
    return {"schema_version": 1, "id": id, "dance": "tango", "style": "tango", "level": level,
            "name": name, "embrace": embrace, "reviewed": False, "teaching_notes": notes,
            "start": {"leader": LEAD0, "follower": FOLL0}, "movements": movements}


def dump(obj):
    # One pose per line, like author_steps.py.
    def p(x):
        return json.dumps(x, ensure_ascii=False)
    lines = ["{"]
    for k in ["schema_version", "id", "dance", "style", "level", "name", "embrace", "reviewed"]:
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


def around(th, r, centre=(-0.06, 0.0)):
    """A point r metres from the leader's standing left foot, th degrees counterclockwise from straight ahead."""
    t = math.radians(th)
    return (centre[0] - r * math.sin(t), centre[1] + r * math.cos(t))


def parada():
    # The leader stays on his left the whole figure, so his right is free to stop her.
    # She ochos around him: left forward to his left side, then right forward across to his right side.
    L1 = around(25, 0.40)
    R2 = around(-45, 0.43)
    park = (0.08, -0.2)                       # his free right waits back, out of her path
    f1 = foll(L1[0], L1[1], -0.06, 0.35, "left", torso=192.5, a=147.5, pivot=-32.5)
    f2 = foll(L1[0], L1[1], R2[0], R2[1], "right", torso=153, a=180, pivot=32.5)
    # She pivots clockwise on her right to face the leader's left (angle 90) and collects her left.
    a3 = 90
    lc = (R2[0], R2[1] - 0.12)
    f3 = foll(lc[0], lc[1], R2[0], R2[1], "right", torso=153, a=a3, pivot=-90)
    # His right reaches toward her right foot; 0.2 m between ankles puts his toe at her foot.
    dx, dy = R2[0] + 0.06, R2[1]
    dist = math.hypot(dx, dy)
    hr = (-0.06 + dx * (dist - 0.2) / dist, dy * (dist - 0.2) / dist)
    ha = -math.degrees(math.atan2(dx, dy))
    l1 = lead(-0.06, 0, park[0], park[1], "left", torso=12.5)
    l2 = lead(-0.06, 0, park[0], park[1], "left", torso=-18)
    l4 = lead(-0.06, 0, hr[0], hr[1], "left", torso=-18, la=0, ra=ha)
    f5 = foll(0.06, 0.35, R2[0], R2[1], "left", torso=180, la=180, ra=a3)
    notes = [
        "Parada means stop. From a forward ocho the leader stops the follower with his chest and rests his right foot against her right foot.",
        "The leader keeps his weight on his left the whole time and never steps onto the parada foot.",
        "The follower pivots clockwise on her right to face the leader's left, collects her left beside it and waits.",
        "The pasada is her step past his foot: she steps forward with her left over or around it, then turns to face him and closes her right.",
        "In this version the leader stays in place and lets her ocho around him, so his feet stay out of her way.",
    ]
    return step("tango.parada", "beginner", "Parada with pasada", "open", notes, [
        (2, l1, f1, "Turn your chest left and draw your right foot back, weight stays on your left",
         "Pivot and step forward with your left around his left side"),
        (2, l2, f2, "Turn your chest right to lead her across",
         "Pivot and step forward with your right across in front of him"),
        (1, l2, f3, "Stop turning your chest so she stops",
         "Pivot clockwise on your right to face his left and collect your left"),
        (1, l4, f3, "Rest your right foot against her right foot, no weight on it",
         "Wait on your right, you may decorate with your left"),
        (2, l4, f5, "Turn your chest left to invite her over your foot",
         "Step forward with your left past his foot"),
        (2, LEAD0, FOLL0, "Bring your right foot home beside your left, no weight",
         "Pivot to face him and close your right foot with weight"),
    ])


FIGURES = [parada]


def main(out, only=None):
    d = os.path.join(out, "tango")
    os.makedirs(d, exist_ok=True)
    for build in FIGURES:
        s = build()
        if only and s["id"] not in only:
            continue
        path = os.path.join(d, s["id"] + ".json")
        json.loads(dump(s))
        with open(path, "w") as fh:
            fh.write(dump(s))
        print(path)


if __name__ == "__main__":
    main(sys.argv[1], set(sys.argv[2:]) or None)
