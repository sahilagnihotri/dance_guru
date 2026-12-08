"""Beside then across foot routes for movements whose free foot crosses the standing foot (DG-138).

The solver swings a free foot straight from its start mark to its end mark. Where the two marks lie on opposite
sides of the standing foot's line, that straight swing passes through the standing foot (OwnFeetClearanceTests).
`lane` works out the route solver-r9 prototyped as `crossLane` (agent-notes/solver-r9.md, DG-138) and writes it as
authored via points with the collect point off: the free foot first moves across into a lane beside the standing
foot, level with its start mark, travels along that lane past the standing foot, and moves across onto its end
mark once level with it. The lane runs at the collect gap beside the standing foot's ankle, on the start mark's
side, else the end mark's, else the free foot's own side.

None of this is sourced. The sources give where each foot lands, not how it travels; these are clearance
adjustments measured against OwnFeetClearanceTests (0.045 m between centrelines), LegClearanceTests (0.06 m to
the partner's legs) and ClearanceMarginTests (0.072 m). Each figure lists the movements it routes in ROUTES,
keyed by step id, as (role, movement index) pairs, and only after the figure has been measured against all three.
"""
import math

# The solver's numbers (CouplePoseSolver.footBack, footAhead, footGap; BodyDimensions.collectGap).
FOOT_BACK, FOOT_AHEAD, FOOT_GAP, COLLECT_GAP = 0.05, 0.20, 0.046, 0.08
# How far past the standing foot's heel or toe a mark has to be to count as clear of it lengthwise.
MARGIN = 0.005

# Movements routed beside then across, by step id, each (role, movement index) with options for `lane`, and each
# measured against the three tests above before it was listed.
ROUTES = {
    "ballroom.tango.rock.turn": {("leader", 0): {}, ("follower", 0): {}, ("follower", 1): {}},
    # The same LF walk and rock turn steps 1 and 2 open the outside swivel figure (DG-163).
    # Then her LF back on the open finish (7), her RF forward outside him (8) and his RF forward and across (11).
    "ballroom.tango.outside.swivel": {("leader", 0): {}, ("follower", 0): {}, ("follower", 1): {}, ("follower", 7): {},
                                      ("follower", 8): {}, ("leader", 11): {}},
    # His right forward and across in the closed promenade (promenade 3, and walks 5 where the walks figure ends
    # with the same closed promenade), from behind and to the right of his left. The lane's sideways entry behind
    # the heel bent the pelvis height's rate 0.196 m per beat (SolverPelvisRateTests bounds ballroom at 0.12); one
    # point 0.29 m behind and 0.05 m to the left of the standing ankle keeps it at 0.096, the gap at 0.061 m and
    # still comes within 0.15 m of the ankle. Measured 2026-12-05.
    "ballroom.tango.walks": {("leader", 1): {}, ("leader", 5): {"points": [(-0.29, -0.05)]}, ("follower", 1): {}},
    # Both her marks are on one side of her standing ankle lengthwise, so the lane alone stayed 0.246 m from it
    # (CouplePoseSolverTests.freeFootComesInBesideTheStandingFoot wants under 0.15); `beside` takes it past.
    "ballroom.tango.open.reverse.turn": {("follower", 2): {"beside": True}},
    "ballroom.tango.promenade": {("leader", 3): {"points": [(-0.29, -0.05)]}},
    # Side step 1 and 2 of the leader's side steps. On 2 both marks are ahead of his standing ankle, so the lane
    # alone stayed 0.212 m from it (freeFootComesInBesideTheStandingFoot); `beside` brings it in.
    "ballroom.tango.side.step": {("leader", 0): {}, ("leader", 1): {"beside": True}},
    # His right closing forward to his left on 4 of the baldosa; `beside` for the same collect rule (0.223 m).
    # Count 4 (movement 3): his left comes from the count 2 mark (B8_LEFT2), outside his count 3 right, forward
    # and across in front of it into her track. Straight it passes his right at 0.001 m; the lane's sideways moves
    # bent the milonga baldosa's pelvis height rate 0.087 m per beat (bound 0.042, one beat per step), so two
    # points: beside the right ankle on the outside, then level with its toe (0.071 and 0.05 m out).
    "tango.baldosa": {("leader", 3): {"points": [(0.0, -0.07), (0.25, -0.05)]}, ("leader", 4): {"beside": True}},
    "milonga.baldosa": {("leader", 3): {"points": [(0.0, -0.07), (0.25, -0.05)]}, ("leader", 4): {"beside": True}},
    # Count 5: his right closes from behind his left to beside it, on the inside (movement 4). Count 4 (movement
    # 3): with his count 3 right one track out (DG-62) his left lands on the right's line, so it passes on the
    # inside lane (0.001 m centreline to centreline straight, clear with the lane; legs 0.0736 m either way).
    "tango.basic8": {("leader", 3): {}, ("leader", 4): {}},
    "tango.ocho.cortado": {("follower", 2): {}},
    # tango.sacada follower 1 left in round 15 (DG-185): her step across him now runs straight from the collect point
    # beside her standing left (T5), with one point 0.12 m beside it (author_steps_sacada.py BESIDE_VIA).
    # Not routed, DEFER(DG-138):
    # - tango.sacada follower 5: the lane passes his right leg at 0.027 to 0.054 m (0.072 m margin), every shape tried.
    # - promenade follower 3 and walks follower 5 (her left forward and across in the closed promenade): the lane at
    #   0.08 to 0.12 m left 0.038 to 0.040 m; one point 0.30 m behind and 0.03 m to the right of her right ankle
    #   clears it at 0.058 m but her drawn pelvis then moves 0.051 m against FeetMotionTests' pins of 0.038 and 0.041.
    # - side.step leader 2 (0.045 at best, under it) and 3, baldosa and basic8 leader 2, basic8 follower 4 and 6,
    #   cruzada follower 2, salida.cruzada follower 5 and 7: the lane walks into the partner's legs (0.001 to 0.024 m).
    #   basic8 leader 2 is the same.
}


def _r3(v):
    v = round(v, 3)
    return 0.0 if v == 0 else v


def _right(deg):
    a = math.radians(deg)
    return (math.cos(a), math.sin(a))


def _line(p, deg):
    a = math.radians(deg)
    f = (-math.sin(a), math.cos(a))
    return ((p[0] - f[0] * FOOT_BACK, p[1] - f[1] * FOOT_BACK), (p[0] + f[0] * FOOT_AHEAD, p[1] + f[1] * FOOT_AHEAD))


def _seg_dist(p1, q1, p2, q2):
    def dot(u, v):
        return u[0] * v[0] + u[1] * v[1]

    def sub(u, v):
        return (u[0] - v[0], u[1] - v[1])

    def point_seg(p, a, b):
        ab = sub(b, a)
        t = max(0.0, min(1.0, dot(sub(p, a), ab) / max(dot(ab, ab), 1e-12)))
        c = (a[0] + ab[0] * t, a[1] + ab[1] * t)
        return math.dist(p, c)

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    d1, d2 = cross(p2, q2, p1), cross(p2, q2, q1)
    d3, d4 = cross(p1, q1, p2), cross(p1, q1, q2)
    if d1 * d2 < 0 and d3 * d4 < 0:
        return 0.0
    return min(point_seg(p1, p2, q2), point_seg(q1, p2, q2), point_seg(p2, p1, q1), point_seg(q2, p1, q1))


def foot_gap(a, b):
    """Closest distance between two feet's centrelines, heel to toe, each a {"pos", "angle"} placement."""
    la, lb = _line(a["pos"], a["angle"]), _line(b["pos"], b["angle"])
    return _seg_dist(la[0], la[1], lb[0], lb[1])


def lane(stand_from, stand_to, move_from, move_to, natural, gap=COLLECT_GAP, beside=False, points=None):
    """Via points beside then across, or None when the movement is not a cross the lane can route: a mark inside
    the standing foot, the standing foot turning more than 22.5 degrees, or a mark beside the standing foot that
    the foot would have to cross to from in front or behind. `gap` is the lane's distance beside the standing
    ankle; `beside` sends the foot past the ankle in the lane even when both marks are ahead of it or behind it,
    so that it still comes in beside the standing foot (CouplePoseSolverTests.freeFootComesInBesideTheStandingFoot).
    `points`, when given, replaces the lane with these (ahead, to the right) points in the standing foot's frame."""
    if foot_gap(move_from, stand_from) < FOOT_GAP or foot_gap(move_to, stand_to) < FOOT_GAP:
        return None
    turn = (stand_to["angle"] - stand_from["angle"] + 180) % 360 - 180
    if abs(turn) > 22.5 + 1e-9:
        return None
    r = _right(stand_from["angle"])
    fwd = (-r[1], r[0])
    o = stand_from["pos"]

    def at(p):
        d = (p[0] - o[0], p[1] - o[1])
        return (d[0] * fwd[0] + d[1] * fwd[1], d[0] * r[0] + d[1] * r[1])

    def clear(x):
        return x - FOOT_BACK >= FOOT_AHEAD + MARGIN or x + FOOT_AHEAD <= -FOOT_BACK - MARGIN

    def point(along, lat):
        return (o[0] + fwd[0] * along + r[0] * lat, o[1] + fwd[1] * along + r[1] * lat)

    if points is not None:
        return [point(along, lat) for along, lat in points]
    a, b = at(move_from["pos"]), at(move_to["pos"])
    lanes = []
    for c in [(1.0 if a[1] > 0 else -1.0) if abs(a[1]) >= 0.02 else 0.0,
              (1.0 if b[1] > 0 else -1.0) if abs(b[1]) >= 0.02 else 0.0, natural, -natural]:
        if c != 0 and c not in lanes:
            lanes.append(c)
    for side in lanes:
        enter, leave = a[1] * side < FOOT_GAP, b[1] * side < FOOT_GAP
        if not (enter or leave):
            return None
        if (enter and not clear(a[0])) or (leave and not clear(b[0])):
            continue
        via = []
        if enter:
            via.append(point(a[0], side * gap))
        if beside or min(a[0], b[0]) < 0 < max(a[0], b[0]):
            via.append(point(0.0, side * gap))
        if leave:
            via.append(point(b[0], side * gap))
        return via
    return None


def apply(step, routes=None):
    """Adds the beside then across route to each movement ROUTES lists for this step, as via points with the collect
    point off. Raises when a listed movement already has an authored route for that role or the lane cannot route
    it, so a stale entry fails loudly instead of quietly changing nothing."""
    routes = ROUTES.get(step["id"], ()) if routes is None else routes
    before = step["start"]
    for i, m in enumerate(step["movements"]):
        for role in ("leader", "follower"):
            if (role, i) not in routes:
                continue
            options = routes[(role, i)] if isinstance(routes, dict) else {}
            frm, to = before[role], m[role]
            standing = frm["weight"]
            moving = "left" if standing == "right" else "right"
            if role in m.get("via", {}):
                raise ValueError(f"{step['id']} {role} {i} already has via points")
            via = lane(frm[standing], to[standing], frm[moving], to[moving], 1.0 if moving == "right" else -1.0, **options)
            if not via:
                raise ValueError(f"{step['id']} {role} {i}: no beside then across route")
            m.setdefault("via", {})[role] = [[_r3(x), _r3(y)] for x, y in via]
            m.setdefault("collect", {})[role] = False
        before = m
    return step
