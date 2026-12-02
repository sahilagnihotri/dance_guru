"""Authoring aid: writes the milonga and vals walk lessons.
Usage: python3 scripts/content/author_lessons.py Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps
The JSON files are the source of truth; rerun this only to change these two lessons, then run the DanceGuruKit tests."""
import json, os, sys

OUT = sys.argv[1]
LX, RX = -0.06, 0.06   # leader left and right foot x
FOLLOWER_GAP = 0.35    # follower stands this far ahead of the leader


def foot(x, y, a):
    return {"pos": [x, round(y, 3)], "angle": a}


def leader(ly, ry, w):
    return {"left": foot(LX, ly, 0), "right": foot(RX, ry, 0), "weight": w, "torso": 0, "pivot": 0}


def follower(ly, ry, w):
    # Her left foot stands on the leader's right side (x +0.06), facing him, and travels with his right foot.
    return {"left": foot(RX, FOLLOWER_GAP + ry, 180), "right": foot(LX, FOLLOWER_GAP + ly, 180),
            "weight": w, "torso": 180, "pivot": 0}


def build(id, style, name, notes, plan):
    """plan: list of (beats, kind, cueLeader, cueFollower); kind is 'stand', 'walk', 'close' (no weight) or 'closew' (takes weight).
    The leader walks right, left, right ... and the follower left, right, left ... in the parallel system."""
    s = STRIDE[style]
    # y positions of the leader's feet and the follower's feet (both measured along the line of dance).
    ll, lr = 0.0, 0.0
    lw, fw = "left", "right"
    movements, beat = [], 0
    start = {"leader": leader(0, 0, "left"), "follower": follower(0, 0, "right")}
    for beats, kind, cl, cf in plan:
        if kind == "walk":
            # The free foot passes the weighted one and lands one stride ahead of it.
            if lw == "left":
                lr = ll + s
                lw = "right"
            else:
                ll = lr + s
                lw = "left"
            fw = "left" if fw == "right" else "right"
        elif kind in ("close", "closew"):
            # The free foot comes beside the weighted one; "closew" then takes the weight.
            if lw == "left":
                lr = ll
            else:
                ll = lr
            if kind == "closew":
                lw = "left" if lw == "right" else "right"
                fw = "left" if fw == "right" else "right"
        movements.append({"start_beat": beat, "beats": beats, "leader": leader(ll, lr, lw),
                          "follower": follower(ll, lr, fw), "cue": {"leader": cl, "follower": cf}})
        beat += beats
    return {"schema_version": 1, "id": id, "kind": "lesson", "dance": "tango", "style": style, "level": "beginner",
            "name": name, "embrace": "close", "reviewed": False, "teaching_notes": notes,
            "start": start, "movements": movements}


STRIDE = {"milonga": 0.3, "vals": 0.3}

MILONGA = build(
    "milonga.lesson.walk", "milonga", "The milonga walk, quick",
    ["The milonga walk takes a step on every beat. A count is one 2/4 bar, two beats, so each count holds two quick steps instead of tango's one slow one.",
     "The leader walks forward and the follower walks back, in the parallel system: his right foot steps as her left steps.",
     "Compared with the tango walk lesson: the steps are shorter (0.30 m here, 0.35 m there) and each arrives on the beat with no pause between them, so the weight rolls from foot to foot instead of settling. Stay low and keep the chest steady.",
     "Where teachers differ: how short to make the steps at speed, and whether the knees stay softly bent throughout or only on the arrival. This lesson keeps the stride constant.",
     "Where teachers differ: whether the final close takes weight, as here, or is a free-foot close on the next beat. Both are taught.",
     "The figures do not show the knee bend or the chest, so follow the cues for those."],
    [(2, "stand", "Stand collected over your left foot, the right foot free beside it. Listen for the beat.",
      "Stand collected over your right foot, the left foot free beside it. Keep your chest toward his."),
     (1, "walk", "Step forward with your right on the first beat. Small step, weight arrives at once.",
      "Step back with your left on the first beat. Small step, weight arrives at once."),
     (1, "walk", "Step forward with your left on the second beat.", "Step back with your right on the second beat."),
     (1, "walk", "Step forward with your right. One step per beat, no pause between.", "Step back with your left. One step per beat, no pause between."),
     (1, "walk", "Step forward with your left. Keep the stride the same size.", "Step back with your right. Keep the stride the same size."),
     (1, "walk", "Step forward with your right. Stay low, the chest quiet.", "Step back with your left. Stay low and keep your chest toward his."),
     (1, "closew", "Close your left foot to your right and take the weight. You are back in the start shape, one walk further on.",
      "Close your right foot to your left and take the weight. You are back in the start shape, one walk further on.")])

VALS = build(
    "vals.lesson.walk", "vals", "The vals walk, bar then beat",
    ["Vals is in 3/4 and a count is one bar of three beats. The walk first steps once per bar, on beat 1, then once per beat.",
     "Phase one walks on count 1 of each bar and waits through beats 2 and 3 on the new foot. Phase two takes a step on every beat of one bar.",
     "The leader walks forward and the follower walks back, in the parallel system: his right foot steps as her left steps.",
     "Where teachers differ: whether the beats 2 and 3 of a one-step bar are a held rise in the body or a stillness. This lesson shows the feet only, standing still.",
     "Where teachers differ: whether the quick bar is taught as three equal steps, as here, or as a long step then two short ones. Both are used.",
     "The figures do not show the rise and fall, so follow the cues for that."],
    [(3, "stand", "Stand collected over your left foot, the right foot free beside it. Count one, two, three.",
      "Stand collected over your right foot, the left foot free beside it. Count one, two, three."),
     (3, "walk", "Beat 1: step forward with your right. Hold the arrival through beats 2 and 3.",
      "Beat 1: step back with your left. Hold the arrival through beats 2 and 3."),
     (3, "walk", "Beat 1: step forward with your left. Hold through 2 and 3.", "Beat 1: step back with your right. Hold through 2 and 3."),
     (3, "walk", "Beat 1: step forward with your right. Hold through 2 and 3.", "Beat 1: step back with your left. Hold through 2 and 3."),
     (1, "walk", "Now a step on every beat. Beat 1: forward with your left.", "Now a step on every beat. Beat 1: back with your right."),
     (1, "walk", "Beat 2: forward with your right.", "Beat 2: back with your left."),
     (1, "walk", "Beat 3: forward with your left.", "Beat 3: back with your right."),
     (3, "close", "Close your right foot to your left and stand tall. You are back in the start shape, further on.",
      "Close your left foot to your right and stand tall. You are back in the start shape, further on.")])

for lesson in (MILONGA, VALS):
    folder = os.path.join(OUT, lesson["style"])
    with open(os.path.join(folder, lesson["id"] + ".json"), "w") as f:
        json.dump(lesson, f, indent=2, ensure_ascii=False)
        f.write("\n")
