import Foundation

/// The body's path over the floor and the torso's yaw, between the keys a step sets (split out of
/// CouplePoseSolver so the body and the feet can be refined separately, DG-108).
extension CouplePoseSolver {
    /// Where the body is over the floor (turned by the step's rotation, before its offset) and which way
    /// the torso faces, at
    /// `beat`. Keys sit at the step's start and at the end of every movement, over the weighted foot,
    /// plus a key at the start of any movement that follows a pause. Between keys a cubic Hermite curve
    /// runs, with tangents chosen per axis the monotone (Fritsch and Carlson) way: velocity is shared at
    /// each key so the body never jerks, and the curve never overshoots a key, so the body never leans
    /// past the foot it is stepping onto. The tangent is zero at the step's ends and wherever the
    /// figure reverses on that axis, which is where a dancer does settle.
    func bodyPath(_ seq: PracticeSequence, beat: Double, role: Role) -> (floor: SIMD2<Double>, torso: Double)? {
        guard let first = seq.placed.first else { return nil }
        let b = min(max(beat, 0), seq.durationBeats)
        let placed = seq.placed.last { $0.startBeat <= b } ?? first
        let local = b - placed.startBeat
        let keys = Self.bodyKeys(placed.step, role: role)
        guard keys.count > 1 else {
            return keys.first.map { (FootPlacement.rotate($0.floor, by: placed.rotation), $0.torso + placed.rotation) }
        }
        let times = keys.map(\.beat)
        let xs = Self.monotoneTangents(times, keys.map(\.floor.x))
        let ys = Self.monotoneTangents(times, keys.map(\.floor.y))
        let ts = Self.monotoneTangents(times, keys.map(\.torso))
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
