import Foundation

/// The body's path over the floor and the torso's yaw, between the keys a step sets (split out of
/// CouplePoseSolver so the body and the feet can be refined separately, DG-108).
extension CouplePoseSolver {
    /// Where the body is over the floor (turned by the step's rotation, before its offset) and which way
    /// the torso faces, at `beat`. Keys sit at the step's start and at the end of every movement, over
    /// the weighted foot, plus a key at the start of any movement that follows a pause. Between keys a
    /// cubic Hermite curve runs, with tangents chosen per axis of the step's own frame the monotone
    /// (Fritsch and Carlson) way: velocity is shared at each key so the body never jerks, and the curve
    /// never overshoots a key, so the body never leans past the foot it is stepping onto. The tangent is
    /// zero wherever the figure reverses on that axis, which is where a dancer does settle.
    ///
    /// At a boundary between two figures the body carries on when both travel the same way (DG-108 rank
    /// 6, `carries`): both figures use the one tangent `boundaryTangent` gives there. Otherwise, and at
    /// the sequence's ends, the body settles at the boundary. Every bundled figure ends in a close or a
    /// hold, which is where a couple comes to rest, so this changes nothing in them today; it is for
    /// figures that hand on a walk.
    func bodyPath(_ seq: PracticeSequence, beat: Double, role: Role) -> (floor: SIMD2<Double>, torso: Double)? {
        guard !seq.placed.isEmpty else { return nil }
        let b = min(max(beat, 0), seq.durationBeats)
        let index = seq.placed.lastIndex { $0.startBeat <= b } ?? 0
        let placed = seq.placed[index]
        let local = b - placed.startBeat
        let keys = Self.bodyKeys(placed.step, role: role)
        guard keys.count > 1 else {
            return keys.first.map { (FootPlacement.rotate($0.floor, by: placed.rotation), $0.torso + placed.rotation) }
        }
        let times = keys.map(\.beat)
        var xs = Self.monotoneTangents(times, keys.map(\.floor.x))
        var ys = Self.monotoneTangents(times, keys.map(\.floor.y))
        // Ballroom tango's torso turns with the body (DG-119); other styles keep the monotone torso.
        let follows = placed.step.style == .ballroomTango
        var ts = follows ? Self.torsoTangents(keys, floor: zip(xs, ys).map { SIMD2($0, $1) })
            : Self.monotoneTangents(times, keys.map(\.torso))
        // A carried boundary: the tangent both figures share, turned into this step's frame.
        if index > 0, let m = Self.boundaryTangent(seq.placed[index - 1], placed, role: role) {
            let v = FootPlacement.rotate(m.floor, by: -placed.rotation)
            (xs[0], ys[0], ts[0]) = (v.x, v.y, m.torso)
        }
        if index + 1 < seq.placed.count, let m = Self.boundaryTangent(placed, seq.placed[index + 1], role: role) {
            let v = FootPlacement.rotate(m.floor, by: -placed.rotation), n = keys.count - 1
            (xs[n], ys[n], ts[n]) = (v.x, v.y, m.torso)
        }
        let i = min(times.lastIndex { $0 <= local } ?? 0, keys.count - 2)
        let span = times[i + 1] - times[i]
        let u = min(max((local - times[i]) / span, 0), 1)
        func hermite(_ p0: Double, _ p1: Double, _ m0: Double, _ m1: Double) -> Double {
            let u2 = u * u, u3 = u2 * u
            return (2 * u3 - 3 * u2 + 1) * p0 + (u3 - 2 * u2 + u) * span * m0
                + (-2 * u3 + 3 * u2) * p1 + (u3 - u2) * span * m1
        }
        let k0 = keys[i], k1 = keys[i + 1]
        let floor = SIMD2(hermite(k0.floor.x, k1.floor.x, xs[i], xs[i + 1]),
                          hermite(k0.floor.y, k1.floor.y, ys[i], ys[i + 1]))
        var torso = hermite(k0.torso, k1.torso, ts[i], ts[i + 1])
        let chord = k1.floor - k0.floor, length2 = (chord * chord).sum()
        if follows, length2 > Self.followTravel * Self.followTravel {
            // The torso takes the floor's share of the span's chord, so it turns as the body travels. Near
            // each key a short ease (`keyEase`) bends its turn rate from the floor's onto the key's own torso
            // slope, which keeps the turn rate continuous across keys and zero where the turn reverses.
            let turn = k1.torso - k0.torso
            let share = (SIMD2(hermite(0, 0, xs[i], 0), hermite(0, 0, ys[i], 0)) * chord).sum() / length2
                + (SIMD2(hermite(0, 0, 0, xs[i + 1]), hermite(0, 0, 0, ys[i + 1])) * chord).sum() / length2
                + hermite(0, 1, 0, 0)
            let r0 = (SIMD2(xs[i], ys[i]) * chord).sum() / length2 * turn
            let r1 = (SIMD2(xs[i + 1], ys[i + 1]) * chord).sum() / length2 * turn
            torso = k0.torso + turn * share
                + span * ((ts[i] - r0) * Self.keyEase(u) - (ts[i + 1] - r1) * Self.keyEase(1 - u))
        }
        // Curved in the step's own frame, then turned as the step is placed (the offset is added in `solve`).
        return (FootPlacement.rotate(floor, by: placed.rotation), torso + placed.rotation)
    }

    /// How closely two figures' travel must agree for the body to carry through the boundary between
    /// them: the cosine of the angle between the last chord of one and the first chord of the next. 0.5 is
    /// within 60 degrees, the same test that counts a walk inside one figure (CouplePoseSolverTests).
    static let carryCosine = 0.5

    /// Whether the body carries through a boundary from chord `before` into chord `after` (metres, in one
    /// frame): both travel more than a millimetre and head the same way.
    static func carries(_ before: SIMD2<Double>, _ after: SIMD2<Double>) -> Bool {
        let lb = (before * before).sum().squareRoot(), la = (after * after).sum().squareRoot()
        guard lb > 0.001, la > 0.001 else { return false }
        return (before * after).sum() / (lb * la) > carryCosine
    }

    /// The body's velocity on the sequence floor (metres per beat) and the torso's turn rate (degrees per
    /// beat) at the boundary from `a` into `b`, when the body carries through it; nil when it settles
    /// there. Both figures ask for it and so get the same answer, which keeps the velocity continuous.
    /// It is the monotone tangent of `a`'s last chord and `b`'s first in `a`'s frame, scaled down if
    /// needed so it also keeps `b`'s first movement from overshooting in `b`'s frame (each axis the same
    /// sign as the chord and at most three times it, the Fritsch and Carlson bound).
    static func boundaryTangent(_ a: PlacedStep, _ b: PlacedStep, role: Role) -> (floor: SIMD2<Double>, torso: Double)? {
        let ka = bodyKeys(a.step, role: role), kb = bodyKeys(b.step, role: role)
        guard ka.count > 1, kb.count > 1 else { return nil }
        let n = ka.count
        let ha = ka[n - 1].beat - ka[n - 2].beat, hb = kb[1].beat - kb[0].beat
        guard ha > 1e-9, hb > 1e-9 else { return nil }
        // Chords as velocities, both in `a`'s frame.
        let da = (ka[n - 1].floor - ka[n - 2].floor) / ha
        let dbOwn = (kb[1].floor - kb[0].floor) / hb
        let db = FootPlacement.rotate(dbOwn, by: b.rotation - a.rotation)
        guard carries(da, db) else { return nil }
        func slope(_ d0: Double, _ d1: Double) -> Double {
            monotoneTangents([-ha, 0, hb], [-d0 * ha, 0, d1 * hb])[1]
        }
        let va = SIMD2(slope(da.x, db.x), slope(da.y, db.y))
        // The same velocity in `b`'s frame, held within its first chord per axis.
        let vb = FootPlacement.rotate(va, by: a.rotation - b.rotation)
        var scale = 1.0
        for (v, d) in [(vb.x, dbOwn.x), (vb.y, dbOwn.y)] where abs(v) > 1e-9 {
            if v * d <= 0 { scale = 0 } else { scale = min(scale, 3 * abs(d) / abs(v)) }
        }
        let torsoA = (ka[n - 1].torso - ka[n - 2].torso) / ha, torsoB = (kb[1].torso - kb[0].torso) / hb
        return (FootPlacement.rotate(va * scale, by: a.rotation), slope(torsoA, torsoB))
    }

    /// The body's keys for one step: beat, weighted foot position and torso yaw, the torso unwrapped so
    /// each key turns the short way from the one before.
    ///
    /// A traspie touch (`isTraspieTouch`) is a partial weight change: its key sits `traspieShare` of the way
    /// from the foot the dancer stood on to the foot that touches, not over it (DG-81).
    static func bodyKeys(_ step: Step, role: Role) -> [(beat: Double, floor: SIMD2<Double>, torso: Double)] {
        let start = step.start.pose(for: role)
        var keys = [(beat: 0.0, floor: start.placement(start.weight).pos, torso: start.torso)]
        var before = start
        for (i, m) in step.movements.enumerated() {
            let last = keys[keys.count - 1]
            if m.startBeat > last.beat + 1e-9 { keys.append((m.startBeat, last.floor, last.torso)) }
            let end = m.end.pose(for: role)
            let torso = last.torso + wrap(end.torso - last.torso)
            var floor = end.placement(end.weight).pos
            if isTraspieTouch(step, i, role: role) {
                let stood = before.placement(before.weight).pos
                floor = stood + (floor - stood) * traspieShare
            }
            before = end
            let key = (beat: m.endBeat, floor: floor, torso: torso)
            if m.endBeat > keys[keys.count - 1].beat + 1e-9 { keys.append(key) } else { keys[keys.count - 1] = key }
        }
        return keys
    }

    /// How much of the weight a traspie touch takes (DG-81): "Traspie steps are done with quick partial weight
    /// rebounds (rebotes)", "Give that touch maybe 50% weight, then a rebound (rebote)"
    /// (https://fredosaurus.com/?p=53, read 2026-12-05); "When leading the rebound, you need to partially
    /// transfer your weight onto the right leg", "Don't transfer your weight fully or your partner will complete
    /// her step and collect", and for followers "avoid transferring your whole weight"
    /// (https://www.tanguito.co.uk/blog/class-video-notes-8112014-milonga-class-all-levels). The 0.5 is that
    /// one teacher's "maybe 50%", the only figure found; the follower takes the same share, unsourced.
    static let traspieShare = 0.5

    /// Movement `i` is a traspie touch for `role`: an Argentine quick (one beat or less) in which the free foot
    /// steps away (at least `PoseDetail.strideMetres`) and takes the weight, and the next movement, as quick,
    /// gives the weight straight back to the foot it came from, which has not moved: the rebound. Ballroom
    /// tango has no traspie.
    static func isTraspieTouch(_ step: Step, _ i: Int, role: Role) -> Bool {
        guard step.style != .ballroomTango, i + 1 < step.movements.count else { return false }
        let m = step.movements[i], next = step.movements[i + 1]
        guard m.beats <= 1, next.beats <= m.beats + 1e-9, abs(m.endBeat - next.startBeat) < 1e-9 else { return false }
        let from = i == 0 ? step.start.pose(for: role) : step.movements[i - 1].end.pose(for: role)
        let touch = m.end.pose(for: role), back = next.end.pose(for: role)
        let stood = from.weight, moving = stood.other
        guard touch.weight == moving, back.weight == stood else { return false }
        let stepped = StepValidator.distance(from.placement(moving).pos, touch.placement(moving).pos)
        return stepped >= PoseDetail.strideMetres
            && StepValidator.distance(touch.placement(stood).pos, back.placement(stood).pos) < 1e-6
            && StepValidator.distance(touch.placement(moving).pos, back.placement(moving).pos) < 1e-6
    }

    /// The torso's slope at each key (degrees per beat), chosen so the torso turns with the body (DG-119).
    /// Torso and floor run on the same Hermite basis per key span, so the torso's share of a span's turn
    /// equals the floor's share of the span's chord exactly when the two tangents, each divided by its own
    /// chord, agree at both ends. Each span that travels (`followTravel`) and turns asks for the torso
    /// slope that matches the floor's velocity along its chord; at an inner key the two spans' asks are
    /// averaged, weighted so that the share error left on each side is the same. The result is then held
    /// monotone as `monotoneTangents` would hold it (zero where the turn reverses, same sign as both turns
    /// and at most three times either chord's slope), so the torso still never turns past a key. A key
    /// with no travelling span on either side keeps the monotone tangent.
    static func torsoTangents(_ keys: [(beat: Double, floor: SIMD2<Double>, torso: Double)],
                              floor: [SIMD2<Double>]) -> [Double] {
        var m = monotoneTangents(keys.map(\.beat), keys.map(\.torso))
        guard keys.count > 2 else { return m }
        for i in 1..<(keys.count - 1) {
            // (asked slope, weight) for the span before and the span after key i.
            var asks: [(slope: Double, weight: Double)] = []
            var bound = Double.infinity, sign = 0.0
            for (a, b) in [(i - 1, i), (i, i + 1)] {
                let h = keys[b].beat - keys[a].beat, turn = keys[b].torso - keys[a].torso
                let chord = keys[b].floor - keys[a].floor, length2 = (chord * chord).sum()
                guard h > 1e-9, abs(turn) > 1e-6 else { sign = .nan; continue }
                if sign == 0 { sign = turn < 0 ? -1 : 1 } else if sign * turn <= 0 { sign = .nan }
                bound = min(bound, 3 * abs(turn) / h)
                guard length2 > followTravel * followTravel else { continue }
                // The floor's share rate along this chord, as a torso slope; weighted by 1 / (turn rate).
                asks.append(((floor[i] * chord).sum() / length2 * turn, h / abs(turn)))
            }
            guard !asks.isEmpty else { continue }
            guard !sign.isNaN else { m[i] = 0; continue }
            let wanted = asks.map { $0.slope * $0.weight }.reduce(0, +) / asks.map(\.weight).reduce(0, +)
            m[i] = sign * min(max(sign * wanted, 0), bound)
        }
        return m
    }

    /// The share of a key span over which the torso eases from the floor's turn rate onto the key's
    /// own (DG-119). Chosen, unsourced: short enough that the torso still follows the body's share to
    /// within 4/27 of this times the rate gap (`keyEase` peaks at 4/27 of it), long enough to stay smooth.
    static let keyEaseSpan = 0.25

    /// A bump with slope 1 at u = 0 that is gone, with zero slope, by `keyEaseSpan`: u (1 - u / w)^2.
    static func keyEase(_ u: Double) -> Double {
        guard u > 0, u < keyEaseSpan else { return 0 }
        let r = 1 - u / keyEaseSpan
        return u * r * r
    }

    /// The least floor chord (metres) over which the torso is timed by the body's travel (DG-119); a
    /// shorter span turns on the spot, timed by its own monotone curve.
    static let followTravel = 0.05

    /// Per key slopes for a monotone piecewise cubic through `(t, v)`: zero at both ends and where the
    /// neighbouring chords disagree in sign, otherwise the weighted harmonic mean of the two chords.
    static func monotoneTangents(_ t: [Double], _ v: [Double]) -> [Double] {
        var m = [Double](repeating: 0, count: v.count)
        guard v.count > 2 else { return m }
        for i in 1..<(v.count - 1) {
            let h0 = t[i] - t[i - 1], h1 = t[i + 1] - t[i]
            let d0 = (v[i] - v[i - 1]) / h0, d1 = (v[i + 1] - v[i]) / h1
            guard d0 * d1 > 0 else { continue }
            let w0 = 2 * h1 + h0, w1 = h1 + 2 * h0
            m[i] = (w0 + w1) / (w0 / d0 + w1 / d1)
        }
        return m
    }
}
