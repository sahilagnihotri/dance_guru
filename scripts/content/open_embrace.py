"""Open embrace distance for the open figures (DG-179).

Sources (research R9 and T12, agent-notes/research-r13.md and agent-notes/research-r14.md): the open embrace keeps a
space between the chests of "about 4 to 6 inches" (tangotopics.com/topics-dictionary/open-embrace/), 0.10 to 0.15 m;
Keith on Tango-L keeps 1 to 2 inches and calls 6 "not tango". T12 takes their union, 0.025 to 0.15 m, as the sourced
band; the figures aim at the middle of tangotopics' band, inside that union. The embrace opens for the figure
and closes again: "changing from close in walking to more open in turns and figures" (FWF p.174, citing Bolasell 2011
and Morel 2011).

Every figure starts and ends in the shared close hold (HOLD_RADIUS in author_steps.py, chests touching), because
the sequence generator places each figure where the last one ended. So an open figure opens the embrace on its
first steps, dances its middle at the open distance and closes again on a step at its end.

`apply(step, plan)` re-authors a built figure in place. Within the movements the plan names as open, each
weighted foot that lands is moved along the line from the partner's weighted foot so the two weighted feet stand
OPEN_APART apart; a foot that stays on the floor keeps its mark. Every other landing keeps the dancer's last
displacement, so collects and closes still land beside the standing foot. On the closing movement the plan's
closer takes the partner's displacement, which puts the couple back in the close hold shape. A foot placed
against the partner's foot (a contact, as in the parada, sacada and sanguchito) takes the displacement of the
partner foot it touches.
"""
import math

# The chest gap the open figures aim at: 5 inches, 0.127 m, the middle of tangotopics' "about 4 to 6 inches". The
# figures stand upright at this distance (T14: each partner on their own axis, no sourced lean).
OPEN_CHEST_GAP = 0.127
# In the close hold the weighted feet stand 0.35 m apart (FOLL0 and LEAD0, both weighted feet at x -0.06) and the
# two rigs' chest ellipses (HumanRig.chest, DG-177) reach 0.161 m (leader, 0.1444 deep, 0.0169 forward) and 0.192 m
# (follower, 0.1354 deep, 0.0566 forward) ahead of the hips: 0.353 m, overlapping by 0.003 m. So the weighted feet
# stand OPEN_CHEST_GAP plus that overlap further apart than in the close hold.
CLOSE_APART = 0.35
CHEST_FRONTS = 0.161 + 0.192
OPEN_APART = round(CLOSE_APART + OPEN_CHEST_GAP + (CHEST_FRONTS - CLOSE_APART), 3)   # 0.480 m

ROLES = ("leader", "follower")


def _other(role):
    return "follower" if role == "leader" else "leader"


def _sub(a, b):
    return (a[0] - b[0], a[1] - b[1])


def _add(a, b):
    return (a[0] + b[0], a[1] + b[1])


def _r3(v):
    v = round(v, 3)
    return 0.0 if v == 0 else v


def apply(step, open_moves, closer, contacts=(), apart=None, mover="follower"):
    """Re-author `step` (a built figure dict) for the open embrace distance.

    open_moves: movement indices danced at `apart` (weighted foot to weighted foot).
    closer: "leader" or "follower", the dancer whose landings after the open movements take the partner's
        displacement, closing the embrace.
    apart: weighted foot to weighted foot in the open movements, OPEN_APART by default; a dict {movement: metres}
        gives those movements their own distance.
    mover: whose landing sets the distance where both dancers land a weighted foot, "follower" by default.
    contacts: (movement index, role, side, partner side) of feet placed against the partner's foot; each takes
        the displacement of the partner foot it touches.
    """
    # One distance for every open movement, or a dict giving some movements their own (the rest OPEN_APART).
    per_move = apart if isinstance(apart, dict) else {}
    apart = OPEN_APART if apart is None or isinstance(apart, dict) else apart
    moves = step["movements"]
    start = step["start"]
    orig = [{r: {s: tuple(m[r][s]["pos"]) for s in ("left", "right")} for r in ROLES} for m in moves]
    prev_orig = {r: {s: tuple(start[r][s]["pos"]) for s in ("left", "right")} for r in ROLES}
    # The displacement each foot carries now, and each dancer's last one.
    foot_d = {r: {"left": (0.0, 0.0), "right": (0.0, 0.0)} for r in ROLES}
    dancer_d = {r: (0.0, 0.0) for r in ROLES}
    contact = {(k, r, s): t for k, r, s, t in contacts}
    last_open = max(open_moves)
    for k, m in enumerate(moves):
        landed = {r: [s for s in ("left", "right") if orig[k][r][s] != prev_orig[r][s]] for r in ROLES}
        # Where each foot stood as the movement began, for the contacts.
        stood = {r: dict(foot_d[r]) for r in ROLES}
        # Every landing but a contact takes the dancer's own displacement, or on the close the partner's.
        for r in ROLES:
            for s in landed[r]:
                if (k, r, s) in contact:
                    continue
                if k > last_open and r == closer:
                    foot_d[r][s] = dancer_d[_other(r)]
                else:
                    foot_d[r][s] = dancer_d[r]
        if k in open_moves:
            # Set the distance on a weighted foot that has just landed: `mover`'s first, then the partner's.
            for r in (mover, _other(mover)):
                w = m[r]["weight"]
                if w not in landed[r] or (k, r, w) in contact:
                    continue
                o = _other(r)
                ow = m[o]["weight"]
                # Along the line between the two weighted feet as authored, from where the partner's now stands.
                q = _add(orig[k][o][ow], foot_d[o][ow])
                v = _sub(orig[k][r][w], orig[k][o][ow])
                n = math.hypot(*v)
                a = per_move.get(k, apart)
                target = (q[0] + v[0] / n * a, q[1] + v[1] / n * a)
                d = _sub(target, orig[k][r][w])
                for s in landed[r]:
                    if (k, r, s) not in contact:
                        foot_d[r][s] = d
                break
        # A foot placed against the partner's takes the displacement of the partner foot it touches.
        for r in ROLES:
            for s in landed[r]:
                if (k, r, s) in contact:
                    foot_d[r][s] = stood[_other(r)][contact[(k, r, s)]]
        for r in ROLES:
            # The dancer's body goes where the weighted foot does.
            dancer_d[r] = foot_d[r][m[r]["weight"]]
            for s in ("left", "right"):
                p = _add(orig[k][r][s], foot_d[r][s])
                m[r][s]["pos"] = [_r3(p[0]), _r3(p[1])]
            # Authored via points move with the foot the dancer stands on while the other one travels.
            if "via" in m and r in m["via"]:
                standing = [t for t in ("left", "right") if t not in landed[r]]
                d = foot_d[r][standing[0]] if len(standing) == 1 else dancer_d[r]
                m["via"][r] = [[_r3(x + d[0]), _r3(y + d[1])] for x, y in m["via"][r]]
        prev_orig = orig[k]
    # The figure must end in the close hold shape: both dancers carry the same displacement on every foot.
    end = [foot_d[r][s] for r in ROLES for s in ("left", "right")]
    assert all(math.dist(e, end[0]) < 1e-9 for e in end), f"{step['id']} does not end in the hold: {end}"
    return step
