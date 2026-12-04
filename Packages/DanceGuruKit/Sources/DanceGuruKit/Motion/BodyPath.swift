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
        var ts = Self.monotoneTangents(times, keys.map(\.torso))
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
        // Curved in the step's own frame, then turned as the step is placed (the offset is added in `solve`).
        return (FootPlacement.rotate(floor, by: placed.rotation),
                hermite(k0.torso, k1.torso, ts[i], ts[i + 1]) + placed.rotation)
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
    static func bodyKeys(_ step: Step, role: Role) -> [(beat: Double, floor: SIMD2<Double>, torso: Double)] {
        let start = step.start.pose(for: role)
        var keys = [(beat: 0.0, floor: start.placement(start.weight).pos, torso: start.torso)]
        for m in step.movements {
            let last = keys[keys.count - 1]
            if m.startBeat > last.beat + 1e-9 { keys.append((m.startBeat, last.floor, last.torso)) }
            let end = m.end.pose(for: role)
            let torso = last.torso + wrap(end.torso - last.torso)
            let key = (beat: m.endBeat, floor: end.placement(end.weight).pos, torso: torso)
            if m.endBeat > keys[keys.count - 1].beat + 1e-9 { keys.append(key) } else { keys[keys.count - 1] = key }
        }
        return keys
    }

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
