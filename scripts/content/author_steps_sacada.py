"""Authoring aid for three Argentine tango figures from DG-65: parada with pasada, sacada and sanguchito.
Usage: python3 scripts/content/author_steps_sacada.py Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps
The JSON files are the source of truth; rerun this only when changing these figures, then run the DanceGuruKit tests.

The helpers are copied from author_steps.py (owned by another script) so that this file stands on its own.
Frame: the leader faces +y at angle 0, the follower faces him at 180, +x is the leader's right, angles grow
counterclockwise. A foot facing angle a points along (-sin a, cos a); the dancer's right is (cos a, sin a)."""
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


def lead(lx, ly, rx, ry, w, torso=0, a=0, pivot=0, la=None, ra=None):
    return pose(foot(lx, ly, a if la is None else la), foot(rx, ry, a if ra is None else ra), w, torso, pivot)


def foll(lx, ly, rx, ry, w, torso=180, a=180, pivot=0, la=None, ra=None):
    return pose(foot(lx, ly, a if la is None else la), foot(rx, ry, a if ra is None else ra), w, torso, pivot)


LEAD0 = lead(-0.06, 0, 0.06, 0, "left")
FOLL0 = foll(0.06, 0.35, -0.06, 0.35, "right")


def step(id, level, name, embrace, notes, moves):
    beat = 0
    movements = []
    for beats, l, f, cl, cf, *extra in moves:
        m = {"start_beat": beat, "beats": beats, "leader": l, "follower": f, "cue": {"leader": cl, "follower": cf}}
        # An optional sixth item adds the movement's foot route fields, "via" and "collect" (Step.swift, DG-96).
        for k, v in (extra[0] if extra else {}).items():
            m[k] = v
        movements.append(m)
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
            f'     "cue": {p(m["cue"])}'] + [f'     "{k}": {p(m[k])}' for k in ["via", "collect"] if k in m]
        ).replace("\n     \"via\"", ",\n     \"via\"").replace("\n     \"collect\"", ",\n     \"collect\"") + "}")
    lines.append(",\n".join(ms))
    lines.append("  ]")
    lines.append("}")
    return "\n".join(lines) + "\n"


def around(th, r, centre=(-0.06, 0.0)):
    """A point r metres from the leader's standing left foot, th degrees counterclockwise from straight ahead."""
    t = math.radians(th)
    return (centre[0] - r * math.sin(t), centre[1] + r * math.cos(t))


# Her left's angle as it lands home on the pasada, and her ocho right's place round his standing left (degrees, metres).
# DG-138: her left lands home 0.184 m ahead of her right and 0.046 m to its side, turned 90 degrees from it, across
# its toe (0.000 m between centrelines). Measured with the solver 2026-12-05: no landing angle from 105 to 180 moves
# it; moving her right out to (-55 to -60, 0.47) clears the mark, but the way home then crosses her right's toe, and
# routed past the toe (foot_routes lane or points) her left walks into his parada foot, 0.003 to 0.026 m from his
# legs. She steps over his foot there, which the floor plan cannot show. Unchanged. DEFER(DG-138)
PASADA_LA = 180
PARADA_R2 = (-45, 0.43)
# DG-185 (round 15): her standing foot's angle and her chest on F1 (her right steps forward across him) and F4 (the
# pasada, her left steps forward past his foot). T5 wants each step straight from the collect point beside the standing
# ankle; at the authored angles that took a foot 114 to 115 deg off her chest, over T4's 60 plus 45. Her chest keeps
# toward him "as much as possible" ("Follower dissociates more and keeps chest toward the leader as much as possible",
# fredosaurus.com/?p=28), that is, as near him as T4's 105 from her feet allows. F4: her right turns from 90 to 65.7,
# the pasada runs straight forward from there, and her chest stands at 170.7, 105 from her feet and 9.3 short of facing
# him; she then pivots 114.3 on her left to face him as she closes. It also clears own feet row follower 4 (0.034 m
# into). F1 straight alone (standing left 268.3, chest 163.3, from the old forward F0) put her right 0.035 m into her
# standing left and failed FeetMotionTests' slowing through a 163 deg turn.
# F0 and F1 together (main's ruling, 2026-12-08): she steps straight back with her left, her standing right turned to
# 268.6 (feet across his front, toward his right), chest 192.5; then straight forward with her right across in front of
# him into the parada, standing left 268.3, chest 163.3 (105 off her feet, as above). A parada after a forward step
# is sourced: "Pivot (eg in a front ocho) is a common place to Parada" (fredosaurus.com parada page). This clears own
# feet row follower 0 (0.034 m into) and adds none. A back cross into the parada (standing left 71.6, pivot 163)
# cleared it too but its free foot turns back at the collect point without resting (FootPathTests 0.055, 0.015
# allowed): recorded as a lead, not worked. Measured 2026-12-08 (agent-notes/sacada-r15.md).
PARADA_F1 = (268.3, 163.3)
PARADA_F0 = (268.6, 268.6, 192.5)     # her standing right's angle, her left's, her chest
PARADA_F4 = (65.7, 170.7)


# DG-69 (round 15, heels): her free left passes her standing right through one point beside its ankle, (out, along) in
# metres in the standing foot's frame, instead of the solver's collect point 0.08 m out. In the heeled sandal
# (HumanRig's shod overlay) the step forward out of the pivot clipped the standing foot as it left: parada F4 0.001 m
# into at beat 6.73 and sacada F5 0.010 m at 8.73. 0.10 m out clears both shod, and the bare kit is unchanged (329, 0
# failed, 62 known). Both steps still land straight from the collect point (T5, StraightStepTests). The 0.10 is unsourced
# tuning (agent-notes/sacada-r15.md, 2026-12-08). Sacada F1, her free right beside her standing left, takes 0.12 m:
# straight from SACADA_A1 it was 0.013 m into shod (0.006 by the old lane), 0.003 at 0.10, clear at 0.12.
BESIDE_VIA = {"parada4": (0.10, 0.0), "sacada5": (0.10, 0.0), "sacada1": (0.12, 0.0)}


def beside_via(key, S, a, free="left"):
    v = BESIDE_VIA.get(key)
    if v is None:
        return {}
    P = add(add(S, rt(a), v[0] if free == "right" else -v[0]), fw(a), v[1])
    return {"via": {"follower": [[r3(P[0]), r3(P[1])]]}, "collect": {"follower": False}}


def parada():
    # The leader stays on his left the whole figure, so his right is free to stop her.
    # She ochos around him: left forward to his left side, then right forward across to his right side.
    L1 = around(25, 0.40)
    R2 = around(*PARADA_R2)
    park = (0.08, -0.2)                       # his free right waits back, out of her path
    # Her feet point along each step: left toward his left side, then a counterclockwise pivot so the
    # right steps forward across to his right side.
    ra0, la0, t0 = PARADA_F0
    f1 = foll(L1[0], L1[1], -0.06, 0.35, "left", torso=t0, la=la0, ra=ra0, pivot=ra0 - 180)
    a1, t1 = PARADA_F1[:2]
    ra1 = PARADA_F1[2] if len(PARADA_F1) > 2 else a1
    f2 = foll(L1[0], L1[1], R2[0], R2[1], "right", torso=t1, la=a1, ra=ra1,
              pivot=a1 - la0 if len(PARADA_F1) == 2 else w180(a1 - la0))
    # She pivots about 140 degrees clockwise on her right to face the leader's left (angle 90) and
    # collects her left.
    a3 = 90
    lc = (R2[0], R2[1] - 0.12)
    f3 = foll(lc[0], lc[1], R2[0], R2[1], "right", torso=t1, a=a3, pivot=a3 - ra1)
    # His right reaches toward her right foot; 0.2 m between ankles puts his toe at her foot.
    dx, dy = R2[0] + 0.06, R2[1]
    dist = math.hypot(dx, dy)
    hr = (-0.06 + dx * (dist - 0.2) / dist, dy * (dist - 0.2) / dist)
    ha = -math.degrees(math.atan2(dx, dy))
    l1 = lead(-0.06, 0, park[0], park[1], "left", torso=12.5)
    l2 = lead(-0.06, 0, park[0], park[1], "left", torso=-18)
    l4 = lead(-0.06, 0, hr[0], hr[1], "left", torso=-18, la=0, ra=ha)
    a4, t4 = PARADA_F4
    f5 = foll(0.06, 0.35, R2[0], R2[1], "left", torso=t4, la=PASADA_LA if a4 is None else a4, ra=a3 if a4 is None else a4,
              **({} if a4 is None else {"pivot": a4 - a3}))
    f6 = FOLL0 if a4 is None else foll(0.06, 0.35, -0.06, 0.35, "right", pivot=180 - a4)
    notes = [
        "Parada means stop. The follower steps back with her left, then forward with her right across in front of the leader, and he stops her there with his chest and rests his right foot against her right foot.",
        "The leader keeps his weight on his left the whole time and never steps onto the parada foot.",
        "The follower pivots clockwise on her right to face the leader's left, collects her left beside it and waits.",
        "The pasada is her step past his foot: she steps forward with her left over or around it, then turns to face him and closes her right.",
        "In this version the leader stays in place and lets her step around him, so his feet stay out of her way.",
    ]
    # Open embrace distance (DG-179): her ochos and the stop are danced at the open distance, his parada foot rests
    # against her right where it now stands, and her pasada closes the embrace.
    return open_embrace.apply(step("tango.parada", "beginner", "Parada with pasada", "open", notes, [
        (2, l1, f1, "Turn your chest left to lead her back step and draw your right foot back, weight stays on your left",
         "Pivot and step back with your left toward his left side"),
        (2, l2, f2, "Turn your chest right to lead her across",
         "Step forward with your right across in front of him"),
        (1, l2, f3, "Stop turning your chest so she stops",
         "Pivot clockwise on your right to face his left and collect your left"),
        (1, l4, f3, "Rest your right foot against her right foot, no weight on it",
         "Wait on your right, you may decorate with your left"),
        (2, l4, f5, "Turn your chest left to invite her over your foot",
         "Step forward with your left past his foot", beside_via("parada4", R2, a4)),
        (2, LEAD0, f6, "Bring your right foot home beside your left, no weight",
         "Pivot to face him and close your right foot with weight"),
    ]), open_moves=[0, 1, 2, 3], closer="follower", contacts=[(3, "leader", "right", "right")])


def heading(frm, to):
    """The foot angle that points from frm toward to."""
    return math.degrees(math.atan2(-(to[0] - frm[0]), to[1] - frm[1])) % 360


# T5 (DG-138, research round 14): her step forward in front of him (movement 5) runs straight in her hip frame from
# the collect point beside her standing right to the kept mark (Fredosaurus ?p=28; "stepping back across the line from
# the pivoting foot" is a named fault). Her right turns from 90 (facing his left) to 48.5 before she steps, and her left
# lands pointing the same way; facing him again then takes a 131.5 deg pivot on the left. 48.5 is 86.5 deg off her chest
# (135), inside T4's 105. Straight, her free foot no longer passes through her standing foot (OwnFeetClearanceTests;
# measured 2026-12-08, agent-notes/content-r14.md). None keeps 90.
SACADA_A5 = 51.2
# DG-185 (round 15): her step forward across him on F1 runs straight from the collect point beside her standing left
# (T5): her left lands and stands at 238.7 instead of 210, and her chest is 133.7, as near him as T4's 105 from her
# feet allows ("Follower dissociates more and keeps chest toward the leader as much as possible", fredosaurus.com/?p=28;
# 125 before was 113.7 off her feet). His chest on F1 turns -45 rather than -55: at -55 his right hand was 0.047 to
# 0.051 m in front of her back at beats 3.87 to 4.26 (HumanRigTests, 0.035 allowed), -65 made it 0.073, -45 and -35
# keep it on her back. -45 is the nearest to the old value that holds; the sources give no number for his turn.
# Measured 2026-12-08 (agent-notes/sacada-r15.md).
SACADA_A1 = 238.7
SACADA_T1 = 133.7
SACADA_L2 = -45

# DG-179: his weight on the sacada step stands where her left was leaving, so the model, which puts each pelvis over
# its weighted foot, brought the chests 0.020 m into each other there (OpenEmbraceDistanceTests, upright). Two sourced
# levers clear it. Her front cross on movement 1 is longer: "The W should make as large a Front Cross as the lead
# allows. It looks better and leaves room for the leader's foot" (fredosaurus.com/tango/sacada/), and the embrace
# opens for the sacada ("The Leader's embrace opens", tangostudent.blogspot.com, 2018/05, back sacadas), so her
# right lands SACADA_CROSS_APART from his standing left instead of OPEN_APART. And his chest turns further toward her
# while he stands on the sacada step (the embrace faces the partner; his feet point straight ahead, so the turn is
# dissociation, inside T4's 60 plus 45 from his feet). Measured 2026-12-08 (agent-notes/sacada-r15.md): with the longer
# cross and his chest at -75 the step still settles -0.008 m; -90 gives 0.009, -95 0.015, -100 0.020, and every frame
# of the open part then keeps at least 0.012. As he rocks back (movement 3) his chest returns to -70: kept at -95 there,
# his right hand sat 0.053 m in front of her back at beat 6.97 (HumanRigTests.openFiguresHoldTheOpenEmbrace, 3.5 cm).
# 0.50 rather than more: from 0.503 apart the open lean starts (SequenceEmbrace) and at 0.52 the chests read 0.076.
# The longer cross moves her right, so SACADA_A5 above is solved again for it (48.5 at OPEN_APART, 51.2 here).
SACADA_CROSS_APART = 0.50
SACADA_LEAD_CHEST = (-100, -70)


def sacada():
    # Forward ocho sacada (Fredosaurus "WR FCross & MR Sac WL"): she changes weight onto her left and
    # pivots, steps forward across him with her right, and as her left trails behind he steps into the
    # space it leaves. His step stops just short of her foot, as teachers advise beginners to start.
    L1 = around(-20, 0.42)
    # DG-174: at 0.44 m and her chest at 138 her left hand, on his right arm in the open embrace, fell 5.9 cm short
    # of it from beat 3.55 (HumanRigTests.armsReachTheirTargetsFromTheSkeletonsShoulders, from the skeleton's own
    # shoulders). 0.41 m with her chest at 125 reaches it on every frame; his legs stay 0.093 m from hers (0.121
    # before; ClearanceMarginTests 0.072). Chest 120 is a full quarter off her feet, 130 still missed by 1.1 cm.
    # Measured 2026-12-05 (agent-notes/content-r12.md). Unsourced sizes.
    R2 = around(-70, 0.41)
    park = (0.08, -0.15)
    # Her feet turn toward the step, along its line from the collect point (SACADA_A1).
    a2 = SACADA_A1
    f1 = foll(L1[0], L1[1], -0.06, 0.35, "left", torso=180, la=a2, ra=180, pivot=a2 - 180)
    f2 = foll(L1[0], L1[1], R2[0], R2[1], "right", torso=SACADA_T1, a=a2)
    # His right lands with weight 0.06 m short of where her left stood.
    dx, dy = L1[0] - park[0], L1[1] - park[1]
    d = math.hypot(dx, dy)
    land = (L1[0] - dx / d * 0.06, L1[1] - dy / d * 0.06)
    ha = heading(park, land)
    ha = ha - 360 if ha > 180 else ha
    # She pivots clockwise on her right to face his left (angle 90) and her left collects beside it.
    a3 = 90
    lc = (R2[0], R2[1] - 0.12)
    f3 = foll(lc[0], lc[1], R2[0], R2[1], "right", torso=110, a=a3, pivot=a3 - a2)
    l1 = lead(-0.06, 0, park[0], park[1], "left", torso=10)
    l2 = lead(-0.06, 0, park[0], park[1], "left", torso=SACADA_L2)
    l3 = lead(-0.06, 0, land[0], land[1], "right", torso=SACADA_LEAD_CHEST[0], ra=ha)
    l4 = lead(-0.06, 0, land[0], land[1], "left", torso=SACADA_LEAD_CHEST[1], ra=ha)
    l5 = lead(-0.06, 0, 0.06, 0, "left", torso=-60)
    E = (0.06, 0.35)
    # Her left steps along her line of dance (still facing his left) and her chest turns half way back to
    # him, so her hips and chest stay within a quarter turn; then she pivots to face him as she closes.
    a5 = SACADA_A5 if SACADA_A5 is not None else a3
    f4 = foll(E[0], E[1], R2[0], R2[1], "left", torso=135, la=a5, ra=a5, **({"pivot": a5 - a3} if a5 != a3 else {}))
    f5 = foll(E[0], E[1], -0.06, 0.35, "right", pivot=180 - a5)
    notes = [
        "A sacada is a displacement: the leader steps into the space the follower is leaving, so his leg takes the place of hers.",
        "Here it comes from a forward ocho. She steps forward across him with her right, and as her left trails behind, he steps forward with his right into the space it leaves.",
        "He steps with weight, his foot landing close to her trailing foot, not on it and not past it. Start small and let the step grow as the timing gets clean.",
        "She does not react to the sacada. His step simply leaves her room to pivot to face his left and collect.",
        "He rocks back onto his left and closes his right, which opens the space again; she steps forward with her left to his front and closes her right to finish facing him.",
    ]
    # Open embrace distance (DG-179): her ochos open it, his sacada step lands against where her left now stands,
    # and her step back in front of him closes it.
    return open_embrace.apply(step("tango.sacada", "intermediate", "Sacada", "open", notes, [
        (2, l1, f1, "Turn your chest a little left, weight stays on your left",
         "Change weight onto your left and pivot toward his right"),
        (2, l2, f2, "Turn your chest right to lead her across",
         "Step forward with your right across in front of him", beside_via("sacada1", L1, a2, "right")),
        (2, l3, f3, "Step forward with your right into the space her left foot is leaving",
         "Pivot on your right to face his left and collect your left"),
        (1, l4, f3, "Rock back onto your left", "Wait on your right"),
        (1, l5, f3, "Close your right beside your left, no weight, chest still toward her", "Wait on your right"),
        (2, LEAD0, f4, "Turn your chest to face her and invite her back in front of you",
         "Step forward with your left in front of him", beside_via("sacada5", R2, a5)),
        (2, LEAD0, f5, "Stay with her as she closes", "Pivot to face him and close your right foot with weight"),
    ]), open_moves=[0, 1, 2, 3, 4], closer="follower", contacts=[(2, "leader", "right", "left")],
        apart={1: SACADA_CROSS_APART})


def fw(a):
    """The unit vector a foot facing angle a points along."""
    r = math.radians(a)
    return (-math.sin(r), math.cos(r))


def rt(a):
    """The dancer's right when facing angle a."""
    r = math.radians(a)
    return (math.cos(r), math.sin(r))


def unit(th):
    """The unit vector th degrees counterclockwise from +x."""
    r = math.radians(th)
    return (math.cos(r), math.sin(r))


def add(p, v, k=1.0):
    return (p[0] + v[0] * k, p[1] + v[1] * k)


def w180(x):
    return (x + 180) % 360 - 180


# Room for the DG-108 foot path change (agent-notes/content.md, 2026-12-04). Neither number is sourced: the
# sources say his feet close against the outside and the inside of her foot, not how far from its centre or at
# what angle. His right stands 0.128 m from her left foot's centre (it was 0.12 m), still within the 0.13 m that
# SacadaFamilyTests calls closing on her foot. His left toe points 10 degrees off the line to her foot (it was
# 30), which swings the point beside it, where his right draws in as he steps back, away from her left shin.
SANDWICH_OUT = 0.128
HL_TURN = 10
# His right steps back from the sandwich 0.35 m along her 45 degree line and 0.05 m to its left.
SANDWICH_BACK = 0.35
SANDWICH_BACK_SIDE = 0.05
# Room for the free foot to pass the collect point at speed (DG-118): one Catmull Rom curve from start through the
# collect point to the mark bowed his right toward her left foot. These are clearance adjustments, not sourced
# routes; the sources give where each foot lands, not how it travels. SANDWICH_VIA is a via point for his right
# stepping back (movement 5), 0.06 m to the right of his left foot and 0.10 m behind it along his left foot's
# facing. SANDWICH_OUT_VIA is a floor point (x, y) his right passes as it steps out against her left (movement 3).
# Measured with that curve (in the solver since 6d8318d): 0.063 m without either, 0.074 m with SANDWICH_VIA,
# 0.076 m with both. Before the curve the figure measured 0.073 m (beat 10.60, movement 8) with or without them.
SANDWICH_VIA = (0.06, -0.10)
# T11 (DG-138, research round 14): each dancer's own free foot passes beside their own ankle. His right stepping out
# against her left (movement 2) now has no via, so the solver's beside route takes it past his standing left; with
# the old via (0.14, 0.18), or any via tried, his right went through the collect point while turning in and clipped
# his left foot (own feet row leader 2, 0.023 m into). Without the via his right shin came 0.065 m from her left shin
# as it arrived (ClearanceMarginTests wants 0.072), so his right lands 31 degrees round her foot instead of 45
# (SAND_OUT_DIR): 0.0834 m flat (40 gave 0.0720, 35 0.0789). With the feet pitched as drawn (PoseDetail.grounded) his
# right shin passes hers at 0.0726 m as he steps back (beat 6.50); at 45 it sat at the 0.06 rule (0.06000025, beat
# 6.15), 35 gave 0.0685 and 30 0.0732, but at 30 the joined hands no longer meet her chest in the sandwich, which
# HumanRigTests.joinedHandsStayOutOfTheChestsFromGivenShoulders uses as its case. His back step's via (SANDWICH_VIA)
# stays: without it, or at (0.09, -0.06), leader 4 stays 0.041 m into and the legs fall to 0.071 (measured 2026-12-08,
# agent-notes/content2-r14.md).
SANDWICH_OUT_VIA = None
SAND_OUT_DIR = 31


# Her left after the back ocho and how far her right steps back from it (DG-138). Her right's 0.25 m back step
# left its toe 0.025 m from her left heel as she comes forward on 5 (OwnFeetClearanceTests wants 0.045 between
# centrelines); 0.30 m clears it, the legs stay 0.0757 m (solver, 2026-12-05). Unsourced sizes.
# T10 (DG-138, research round 14): before the back step her feet stand apart with her weight between them, the
# lexicon's stop (argentinetangosoutheast.co.uk/tango-lexicon.html), not overlapping. Until round 14 her left on 1
# landed at (0.0, 0.30) facing 270, 0.078 m along her pivoting right's 225 line and 0.007 m to its side, so the feet
# overlapped in line (own feet rows follower 0 and 1). Now both feet face him (180, her right does not pivot) and her
# left lands at (0.03, 0.30), 0.09 m from her right's centreline, a foot box apart (the mannequin's 0.09 m), so the
# feet stand side by side, 0.05 m staggered toward him. Nearer places were measured on the floor plan: keeping the
# 225 and 270 angles needs her left near (0.06, 0.36), which moves his marks 6 cm and makes his left's close travel
# 0.26 m (agent-notes/content2-r14.md). His sandwich (leader 3, his left closing against the inside of her foot with
# his right turned in toward it) puts his feet round one of hers by design.
SAND_L1, SAND_BACK = (0.03, 0.30), 0.30
# His right's facing at the sandwich (T11). At 105 its toe lay across his own left foot (floor plan centreline gap
# 0.000; own feet row leader 3, 0.023 m into as his left closed). Turned in to 50 it stays clear of his left and the
# row clears; 75 left 0.021 between the centrelines, and 50 rather than 60 gives his shin about 1 mm more room from
# hers as he steps back. Closing his left with a collect beside his right instead
# (dropping collect false on movement 3) put his left shin 0.0506 m from hers, under the 0.06 m rule, so that stays.
# DG-187 (round 15): turned in at 50, and landing at 45 after his back step, his right still pointed across his own
# left as it passed beside it on the way back (own feet row leader 4, 0.041 m into, in every via and angle round 14
# tried). With his right pointing straight ahead at the sandwich (0) and turned out to -20 as it lands back
# (SAND_BACK_ANGLE), it passes his left toe out and the row clears, as do leader 2 (0.002 m clear before) and the
# sandwich itself (leader 3). The back step still runs on the diagonal, "try and step a bit in a diagonal / back
# direction" (Tanguito class notes, 29 Apr 2015, tanguito.co.uk/blog/tango-class-video-notes-29042015/); the angles
# are measured, not sourced (agent-notes/sacada-r15.md).
SAND_HR = 0
SAND_BACK_ANGLE = -20
# Her chest's facing while her feet point across, from her back step on 2 until she steps over (degrees). At 230 the
# 0.30 m back step took her left hand out of the open embrace's reach at beat 4 (the app's
# HumanFigureTests.skeletonLandsOnThePose, 0.0323 m against 0.01; the hand target sat at 0.919 of her arm's reach
# from the estimated shoulder, 0.852 before the longer step). 215 turns her chest 15 degrees further toward him:
# 0.844 at beat 4, 0.849 at most from step 2 to the pasada, with no foot moved. Turning her back step toward him
# instead (10 to 30 degrees) put her right through her left on 5 again and his thigh 0.055 m from hers. Measured
# 2026-12-05 (agent-notes/content-r12.md).
# Round 13 (R7, agent-notes/research-r13.md): the sources put her chest square to his, 225 (his torso 45 in the
# sandwich, her feet at 270). "Follower dissociates more and keeps chest toward the leader as much as possible"
# (fredosaurus.com/?p=28); "about 45° is often enough to step to his side"
# (yangningyuan.blogspot.com/2012/06/disassociation-and-gear-effect.html). At 225 and 222.5 her left hand misses
# its target from the skeleton's shoulder by 0.019 and 0.013 m at beats 3.75 to 4.05
# (HumanRigTests.armsReachTheirTargetsFromTheSkeletonsShoulders, the 1 cm of the app's skeletonLandsOnThePose);
# 221 misses by 0.008, 220 by 0.005. 220 is the nearest passing value with room for the app skeleton's 2 mm
# (measured 2026-12-07, agent-notes/content-r13.md): 5 degrees short of square.
SAND_FT = 220

# Weighted feet apart in the sanguchito's open movements (DG-179).
# 0.44 throughout (measured 2026-12-08, agent-notes/content-r14.md): her chest cannot turn further toward him
# (SAND_FT above is the arm reach limit, and the T4 clamp holds it within 60 degrees of her pelvis), so at
# OPEN_APART his right hand rides 3.8 to 7.0 cm round the front of her back (HumanRigTests.handsRestOnThePartnersBack,
# 3.5 cm). 0.46 still fails at beat 4.06; 0.44 passes and leaves the chests 0.052 to 0.077 m apart, in the lower
# sourced reading (Tango-L, 1 to 2 in, open_embrace.py) rather than tangotopics' 4 to 6 in (main's ruling, 2026-12-08).
SAND_APART = 0.44
# DG-179: in the sandwich (movement 3) his weight stands on his left against the inside of her left foot, and with it
# 0.12 m from her ankle along 255 degrees the chests came 0.006 m into each other as it arrived (beats 5.70 to 5.95)
# and settled 0.001 apart (OpenEmbraceDistanceTests). Neither partner's chest can give the room: hers is at the arm
# reach limit (SAND_FT) and turning his to 55 to 70 left 0.005 at most; her back step longer (0.45 or 0.46 from his
# standing left) put his right hand 0.037 m in front of her back at beat 4.06. Placing his left 10 degrees further
# round her foot (265), still against its inside and 0.12 m from her ankle, settles the sandwich 0.021 m apart, keeps
# every frame of the open part 0.0145 m or more apart, and moves his right shin 0.0809 m from hers as he steps back
# (0.0726 before). 262 gave 0.014 and 0.009; 270 put a new own feet row in (follower 5, 0.009 m into). The angle is a
# measured placement, not a sourced one, as 255 was. Measured 2026-12-08 (agent-notes/sacada-r15.md).
SAND_IN = (265, 0.12)
# DG-187 (round 15): her close and pasada. Until round 15 she closed her right on the far side of his left foot measured
# from his foot (0.14 m along it, 0.08 m across), which put it behind and to the left of her own left foot, and her
# pasada then ran from there to the right of her left foot, through it (own feet row follower 6, 0.034 m into); drawing
# it in beside her left first put it on his left foot (partner legs 0.012 m). Now her feet hold his foot in a back
# cross, "Then, make sure you sandwich his foot too, before going over" (tanguito.co.uk/?p=19881), and the pasada
# steps forward from there along her left, over his toes and bowed round him (SAND_PASADA_BOW), to land in front of
# him, so her right never crosses her own left. T5's straight step from the collect point does not apply to it (main's
# ruling, DG-187): the collect point beside her left lies on his foot, near his shin.
# She comes forward onto her left turned to SAND_LA5; her right closes SAND_CLOSE behind her left ankle (along her left)
# and to its left (her left is negative), on the other side of his foot; the pasada runs SAND_PASADA forward. Measured
# 2026-12-08 (agent-notes/sacada-r15.md): at 270 and 0.06 to the side her closing right clipped her left heel (follower
# 5, 0.024 m into); 275 to 285 with 0.065 to 0.075 keep it clear; 280 and 0.075 cross his foot 0.19 m from his ankle,
# over the toes, and keep the chests 0.043 m apart as she steps over (they overlapped 0.041 before).
SAND_LA5 = 280
SAND_CLOSE = (-0.11, -0.075)
SAND_PASADA = 0.30
# The pasada's path bows SAND_PASADA_BOW (metres) away from him at its middle, round his standing leg: "The follower's
# pasada step should be around the leader, not directly forward." (fredosaurus.com/tango/pasada/, read twice by
# WebFetch 2026-12-08). Bows of 0.03, 0.05 and 0.08 measured the same as the straight path on every probe figure
# (own feet, legs 0.0834 flat, chest 0.043 m as she steps over); 0.05 is unsourced.
SAND_PASADA_BOW = 0.05

# T5 (DG-138, research round 14): after the pivot her step runs straight back or forward in her hip frame, from the
# collect point beside the standing ankle to the kept mark ("stepping back across the line from the pivoting foot" is
# a named fault; Fredosaurus ?p=28, malevos lesson 3, FWF p.150). Her feet, (right at F0, left at F0, left at F1,
# right at F1): her back step onto her right (F1) runs straight from 246.7, so her standing left pivots 66.7 deg
# counterclockwise from facing him and her right lands pointing the same way. Her pasada (F6) starts from her sandwich
# of his foot, not a collect point, and is not a T5 row (DG-187). F0 is the T10 stance above, both feet at 180, so it carries no
# pivot (measured 2026-12-08, agent-notes/content2-r14.md).
SAND_FEET = (180, 180, 246.7, 246.7)


def sanguchito():
    # Sanguchito from a back ocho (Fredosaurus, taste4tango, Wartluft, Tanguito): his feet close on both
    # sides of her extended left foot, he steps back with his right and leaves his left, she comes forward
    # onto her left and closes her right so her feet hold his left foot, then steps over it with her right.
    # The placements were searched for leg clearance: every one keeps the shins at least 0.06 m apart.
    L1 = SAND_L1                              # her left after the back ocho, extended toward him
    a = 270                                   # her feet turn a quarter turn, toward his right
    R2 = add(L1, fw(a), -SAND_BACK)           # her right steps back and takes the weight
    O = add(L1, unit(SAND_OUT_DIR), SANDWICH_OUT)   # his right against the outside of her left foot
    I = add(L1, unit(SAND_IN[0]), SAND_IN[1])  # his left against the inside of it
    hr = SAND_HR                              # his right toe turned in toward her foot; his hips stay under his chest
    hl = w180(heading(I, L1) + HL_TURN)
    B = add(add(O, fw(45), -SANDWICH_BACK), rt(45), -SANDWICH_BACK_SIDE)    # his right steps back on a diagonal
    ft = SAND_FT                              # her chest stays turned toward him while her feet point across
    ma = (180 + a) / 2
    r0, l0, l1, r1 = SAND_FEET if SAND_FEET else (ma, a, a, a)
    f1 = foll(L1[0], L1[1], -0.06, 0.35, "left", torso=190, la=l0, ra=r0, pivot=r0 - 180)
    f2 = foll(L1[0], L1[1], R2[0], R2[1], "right", torso=ft, la=l1, ra=r1, pivot=w180(l1 - l0) if SAND_FEET else a - ma)
    park = (0.08, -0.15)
    l1 = lead(-0.06, 0, park[0], park[1], "left", torso=0)
    l2 = lead(-0.06, 0, park[0], park[1], "left", torso=15)
    l3 = lead(-0.06, 0, O[0], O[1], "right", torso=45, la=0, ra=hr)
    l4 = lead(I[0], I[1], O[0], O[1], "left", torso=45, la=hl, ra=hr)
    l5 = lead(I[0], I[1], B[0], B[1], "right", torso=10, la=hl, ra=SAND_BACK_ANGLE)
    # Room for the DG-108 foot path change (agent-notes/content.md, 2026-12-04): when his left closes and when her
    # right closes and steps over, the moving foot goes straight to its mark ("collect": false) instead of drawing
    # in beside the standing foot first. A collect point there sat 0.069 m (his left closing, beat 5.70), 0.063 m
    # (her right closing, 8.30) and 0.068 m (her right stepping over, 9.25) from the partner's shin. The sources
    # describe where each foot lands, not its route. His right stepping back keeps its collect: its 0.35 m travel
    # falls under CouplePoseSolverTests.collectsAtFortyPercent, so SANDWICH_OUT and HL_TURN make its room instead.
    # She comes forward onto her left and closes her right behind it, crossed, on the other side of his left foot
    # (SAND_CLOSE), so his foot lies between hers.
    la5 = SAND_LA5
    out_route = {"via": {"leader": [[r3(SANDWICH_OUT_VIA[0]), r3(SANDWICH_OUT_VIA[1])]]}} if SANDWICH_OUT_VIA else {}
    back_route = {}
    if SANDWICH_VIA:
        V = add(add(I, rt(hl), SANDWICH_VIA[0]), fw(hl), SANDWICH_VIA[1])
        back_route = {"via": {"leader": [[r3(V[0]), r3(V[1])]]}}
    f5 = foll(L1[0], L1[1], R2[0], R2[1], "left", torso=ft, la=la5, ra=r1)
    C = add(add(L1, fw(la5), SAND_CLOSE[0]), rt(la5), SAND_CLOSE[1])
    f6 = foll(L1[0], L1[1], C[0], C[1], "left", torso=ft, la=la5, ra=la5)
    # Pasada: her right steps forward over his left toes, bowed round him, to land in front of him.
    P = add(C, fw(la5), SAND_PASADA)
    ap = la5
    pasada_route = {"collect": {"follower": False}}
    if SAND_PASADA_BOW:
        M = add(add(C, fw(la5), SAND_PASADA / 2), rt(la5), -SAND_PASADA_BOW)
        pasada_route = {"via": {"follower": [[r3(M[0]), r3(M[1])]]}, "collect": {"follower": False}}
    f7 = foll(L1[0], L1[1], P[0], P[1], "right", torso=ft, la=la5, ra=ap)
    # She pivots on her right to face him and collects; he closes in front of her.
    f8 = foll(P[0] + 0.12, P[1], P[0], P[1], "right", torso=180, a=180, pivot=w180(180 - ap))
    l8 = lead(P[0], P[1] - 0.35, B[0], B[1], "left", torso=0, la=0, ra=SAND_BACK_ANGLE)
    l9 = lead(P[0], P[1] - 0.35, P[0] + 0.12, P[1] - 0.35, "left", torso=0)
    notes = [
        "Sanguchito means little sandwich: the leader's feet close on both sides of the follower's foot, then hers close around his.",
        "It comes from a back ocho. She steps back onto her right and leaves her left extended toward him.",
        "He places his right against the outside of her left foot, then closes his left against the inside, toes to her toes and not beyond.",
        "He steps back with his right and leaves his left where it is. She comes forward onto her left and closes her right, so her feet hold his left foot.",
        "She can pause there to decorate. He pauses, his chest still, and lets her step forward with her right over his left foot when she is ready.",
        "The embrace opens during the figure to give her room. She ends by pivoting to face him and collecting; some teachers finish with a forward ocho instead.",
    ]
    # Open embrace distance (DG-179): her back step opens it; his feet close round her left where it stands, hers
    # round his left, and his step in front of her closes it. Every open movement stands SAND_APART, nearer than
    # OPEN_APART because her chest stays turned from him (see SAND_APART).
    return open_embrace.apply(step("tango.sanguchito", "beginner", "Sanguchito", "open", notes, [
        (2, l1, f1, "Hold the embrace, weight stays on your left",
         "Take your weight onto your left, your feet a little apart"),
        (2, l2, f2, "Lead her back step with your chest, weight stays on your left",
         "Pivot on your left and step back with your right, leave your left extended toward him"),
        (1, l3, f2, "Place your right against the outside of her left foot and take your weight onto it",
         "Stay on your right, your left foot stays where it is", out_route),
        (1, l4, f2, "Close your left against the inside of her left foot and take your weight onto it",
         "Stay still until he calls you forward", {"collect": {"leader": False}}),
        (2, l5, f5, "Step back on a diagonal with your right, leave your left in place",
         "Come forward onto your left", back_route),
        (1, l5, f6, "Wait, your left stays forward on the floor",
         "Close your right on the other side of his left foot, you may decorate", {"collect": {"follower": False}}),
        # DG-80 ruling (agent-notes/research-argentine.md): no source found puts a chest turn in the sanguchito and
        # one says the leader pauses, so his chest stays at 45 and the cue asks him to pause.
        (1, l5, f7, "Pause and let her step over your foot, your left stays",
         "Step forward with your right over his left foot", pasada_route),
        (2, l8, f8, "Bring your left back toward your right and take your weight onto it",
         "Pivot on your right to face him and collect your left"),
        (2, l9, f8, "Close your right beside your left, no weight", "Wait on your right"),
    ]), open_moves=[1, 2, 3, 4, 5, 6], closer="leader", apart=SAND_APART,
        contacts=[(2, "leader", "right", "left"), (3, "leader", "left", "left"), (5, "follower", "right", "left"),
                  (6, "follower", "right", "left")])


FIGURES = [parada, sacada, sanguchito]


def main(out, only=None):
    d = os.path.join(out, "tango")
    os.makedirs(d, exist_ok=True)
    for build in FIGURES:
        s = build()
        if only and s["id"] not in only:
            continue
        path = os.path.join(d, s["id"] + ".json")
        foot_routes.apply(s)
        json.loads(dump(s))
        with open(path, "w") as fh:
            fh.write(dump(s))
        print(path)


if __name__ == "__main__":
    main(sys.argv[1], set(sys.argv[2:]) or None)
