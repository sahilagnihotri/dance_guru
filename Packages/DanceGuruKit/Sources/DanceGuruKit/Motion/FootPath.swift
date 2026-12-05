import Foundation

/// The way the moving foot travels across one movement, on the floor plan.
///
/// One centripetal Catmull Rom curve runs from where the foot starts, through the collect point beside the
/// standing foot, through every authored via point (`Movement.via`) in order, to the mark. The foot moves
/// along it by arc length, eased from rest to rest over the whole movement, so it brushes through the
/// collect point and each via point at speed instead of stopping there (DG-108 rank 1: "Brush through on
/// every step", https://web.mit.edu/al24406/www/dance/7june.html). With `collect` nil (`Movement.collect`
/// false for the role) the curve skips the collect point. Two knots give a straight stroke.
///
/// Where the curve turns straight back on itself (a hairpin: the mark lies back along the way the foot came in,
/// as in the side and box steps), the foot comes to rest at the turn before it sets off again, as a real foot
/// does, instead of reversing at speed (DG-139). The pace is the arc length with a floor under the curve's
/// own speed: where the curve moves well above the floor the two agree to within a few percent, and at a turn
/// straight back, where the centripetal curve's own speed falls to zero, the foot's does too, smoothly. The
/// floor is low (`restFloor`) through every bend that does not turn back, so the foot keeps its speed there,
/// and rises (`turnBackFloor`) only round a knot where the curve turns back on itself, so the foot comes to
/// that rest gently (DG-161). The foot follows the curve itself, not straight chords between samples of it,
/// and its pace is a smooth function of the clock, so its velocity never steps (DG-157).
struct FootPath: Sendable {
    /// One knot to knot piece of the curve: its four control points and their centripetal parameters
    /// (Barry and Goldman: each step is the square root of the chord), the end ones mirrored from their
    /// neighbours.
    private struct Segment: Sendable {
        var p0, p1, p2, p3: SIMD2<Double>
        var t0, t1, t2, t3: Double
        func at(_ t: Double) -> (point: SIMD2<Double>, velocity: SIMD2<Double>) {
            FootPath.catmullRom(p0, p1, p2, p3, t0, t1, t2, t3, min(max(t, t1), t2))
        }
        /// The point alone, for the foot's position: the same pyramid without the derivative.
        func point(_ t: Double) -> SIMD2<Double> {
            let t = min(max(t, t1), t2)
            let a1 = (p0 * (t1 - t) + p1 * (t - t0)) / (t1 - t0)
            let a2 = (p1 * (t2 - t) + p2 * (t - t1)) / (t2 - t1)
            let a3 = (p2 * (t3 - t) + p3 * (t - t2)) / (t3 - t2)
            let b1 = (a1 * (t2 - t) + a2 * (t - t0)) / (t2 - t0)
            let b2 = (a2 * (t3 - t) + a3 * (t - t1)) / (t3 - t1)
            return (b1 * (t2 - t) + b2 * (t - t1)) / (t2 - t1)
        }
    }
    private let start: SIMD2<Double>, end: SIMD2<Double>
    private let segments: [Segment]
    /// Table of the curve parameter and the paced distance along it, with the pace density at each entry;
    /// `perSegment` entries per segment after the first.
    private let tau: [Double]
    private let sigma: [Double]
    private let density: [Double]
    /// Length of the curve.
    let length: Double

    /// Table entries per knot to knot segment: 16, 24 and 48 give the same paths to within 0.1 percent of the
    /// worst acceleration (agent-notes/path-r10.md).
    static let perSegment = 24
    /// The floor under the curve's own speed in the pace, as a share of its mean speed, away from any turn
    /// back: the pace density is the square root of the sum of the two squared, so below it the foot slows with
    /// the curve. Unsourced tuning (agent-notes/path-r10.md, agent-notes/path-r12.md): larger slows the foot
    /// through every sharp bend (at 0.38 tango.sanguchito leader 8 can no longer both keep its own feet gap and
    /// pass the collect point at speed); smaller speeds the bends (0.15: the slowest brush in
    /// footPathBrushesThroughTheCollectPoint 0.593 against 0.408) but changes which movements the move aside
    /// planner moves (0.25: 18 against the 19 moveAsideEasesInAndOut expects), so it stays at 0.35.
    static let restFloor = 0.35
    /// The floor at a knot where the curve turns straight back, as a share of the mean speed. It eases in over
    /// the two segments either side of the knot, so the foot slows into the turn and away from it over the
    /// whole of both and rests at the knot gently. Unsourced tuning (agent-notes/path-r12.md): with the floor
    /// at 0.35 everywhere the worst hairpin in FootPathTests read 9.55 mm per (0.01 beat)^2; with 1.0 here
    /// 2.01, with 2.0 1.23. Doubling it gains little more, so the smaller is kept.
    static let turnBackFloor = 1.0
    /// The turn at a knot, in degrees, from which the floor starts to rise toward `turnBackFloor`, and the turn
    /// at which it gets there: the bands the tests already use (a brush below 150, a hairpin from 179,
    /// FeetMotionTests and CouplePoseSolverTests), smoothstepped between. Not from a source.
    static let turnBackFrom = 150.0, turnBackAt = 179.0

    init(start: SIMD2<Double>, collect: SIMD2<Double>?, via: [SIMD2<Double>], end: SIMD2<Double>) {
        var knots = [start]
        for v in [collect].compactMap({ $0 }) + via where StepValidator.distance(v, knots[knots.count - 1]) > 1e-6 {
            knots.append(v)
        }
        if StepValidator.distance(end, knots[knots.count - 1]) > 1e-6 || knots.count == 1 { knots.append(end) }
        self.start = knots[0]
        self.end = knots[knots.count - 1]
        let n = knots.count
        if n == 2 {
            segments = []; tau = []; sigma = []; density = []
            length = StepValidator.distance(knots[0], knots[1])
            return
        }
        func knot(_ j: Int) -> SIMD2<Double> {
            if j < 0 { return 2 * knots[0] - knots[1] }
            if j >= n { return 2 * knots[n - 1] - knots[n - 2] }
            return knots[j]
        }
        var segments: [Segment] = [], t1 = 0.0
        for i in 0..<(n - 1) {
            let p0 = knot(i - 1), p1 = knot(i), p2 = knot(i + 1), p3 = knot(i + 2)
            let t2 = t1 + Self.step(p1, p2)
            segments.append(Segment(p0: p0, p1: p1, p2: p2, p3: p3, t0: t1 - Self.step(p0, p1), t1: t1, t2: t2,
                                    t3: t2 + Self.step(p2, p3)))
            t1 = t2
        }
        // The curve's own speed on a fine grid, then its arc length and mean speed.
        var tau: [Double] = [], speed: [Double] = []
        for (i, g) in segments.enumerated() {
            for k in (i == 0 ? 0 : 1)...Self.perSegment {
                let p = g.t1 + (g.t2 - g.t1) * Double(k) / Double(Self.perSegment)
                tau.append(p)
                let d = g.at(p).velocity
                speed.append((d * d).sum().squareRoot())
            }
        }
        var arc = 0.0
        for k in 1..<tau.count { arc += (tau[k] - tau[k - 1]) * (speed[k] + speed[k - 1]) / 2 }
        // The floor share at each knot from the turn there (the ends turn nowhere), eased along each segment
        // from one knot's share to the next with a smoothstep, so the floor, the pace density and with them
        // the foot's velocity stay smooth across knots.
        var share = [Double](repeating: Self.restFloor, count: n)
        for j in 1..<(n - 1) {
            let a = knots[j] - knots[j - 1], b = knots[j + 1] - knots[j]
            let cosine = (a * b).sum() / max(((a * a).sum() * (b * b).sum()).squareRoot(), 1e-12)
            let turn = acos(min(max(cosine, -1), 1)) * 180 / .pi
            let rise = CouplePoseSolver.smoothstep((turn - Self.turnBackFrom) / (Self.turnBackAt - Self.turnBackFrom))
            share[j] = Self.restFloor + (Self.turnBackFloor - Self.restFloor) * rise
        }
        let mean = arc / max(t1, 1e-12)
        var density: [Double] = []
        for i in segments.indices {
            for k in (i == 0 ? 0 : 1)...Self.perSegment {
                let e = CouplePoseSolver.smoothstep(Double(k) / Double(Self.perSegment))
                let floor = (share[i] + (share[i + 1] - share[i]) * e) * mean
                let v = speed[density.count]
                density.append((v * v + floor * floor).squareRoot())
            }
        }
        var sigma = [0.0]
        for k in 1..<tau.count { sigma.append(sigma[k - 1] + (tau[k] - tau[k - 1]) * (density[k] + density[k - 1]) / 2) }
        self.segments = segments
        self.tau = tau
        self.sigma = sigma
        self.density = density
        length = arc
    }

    /// The foot's floor point at movement fraction `t`.
    func position(_ t: Double) -> SIMD2<Double> {
        if t <= 0 { return start }
        if t >= 1 { return end }
        let e = CouplePoseSolver.smoothstep(t)
        if segments.isEmpty { return start + (end - start) * e }
        let total = sigma[sigma.count - 1]
        guard total > 1e-12 else { return end }
        let target = e * total
        var lo = 0, hi = sigma.count - 1
        while hi - lo > 1 {
            let mid = (lo + hi) / 2
            if sigma[mid] <= target { lo = mid } else { hi = mid }
        }
        let segment = segments[min(lo / Self.perSegment, segments.count - 1)]
        // Cubic Hermite for the curve parameter against the paced distance, with slopes 1 / density at the
        // entries, so the parameter, and with it the foot's velocity, changes smoothly across entries.
        let h = sigma[hi] - sigma[lo]
        guard h > 1e-15 else { return segment.point(tau[lo]) }
        let s = (target - sigma[lo]) / h
        let s2 = s * s, s3 = s2 * s
        let p = (2 * s3 - 3 * s2 + 1) * tau[lo] + (s3 - 2 * s2 + s) * h / density[lo]
            + (-2 * s3 + 3 * s2) * tau[hi] + (s3 - s2) * h / density[hi]
        return segment.point(p)
    }

    /// Knot spacing for the centripetal curve: the square root of the chord.
    static func step(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
        max(StepValidator.distance(a, b).squareRoot(), 1e-6)
    }

    /// Centripetal Catmull Rom (Barry and Goldman's pyramid, alpha 0.5) between `p1` and `p2` at parameter `t`
    /// in `t1...t2`, and its derivative: it passes through every knot, neither cusps nor loops inside a segment,
    /// and its derivative is continuous across knots. Where the curve turns straight back at a knot its
    /// derivative there is zero.
    static func catmullRom(_ p0: SIMD2<Double>, _ p1: SIMD2<Double>, _ p2: SIMD2<Double>, _ p3: SIMD2<Double>,
                           _ t0: Double, _ t1: Double, _ t2: Double, _ t3: Double, _ t: Double)
        -> (point: SIMD2<Double>, velocity: SIMD2<Double>) {
        let a1 = (p0 * (t1 - t) + p1 * (t - t0)) / (t1 - t0), d1 = (p1 - p0) / (t1 - t0)
        let a2 = (p1 * (t2 - t) + p2 * (t - t1)) / (t2 - t1), d2 = (p2 - p1) / (t2 - t1)
        let a3 = (p2 * (t3 - t) + p3 * (t - t2)) / (t3 - t2), d3 = (p3 - p2) / (t3 - t2)
        let b1 = (a1 * (t2 - t) + a2 * (t - t0)) / (t2 - t0)
        let e1 = (a2 - a1) / (t2 - t0) + (d1 * (t2 - t) + d2 * (t - t0)) / (t2 - t0)
        let b2 = (a2 * (t3 - t) + a3 * (t - t1)) / (t3 - t1)
        let e2 = (a3 - a2) / (t3 - t1) + (d2 * (t3 - t) + d3 * (t - t1)) / (t3 - t1)
        let c = (b1 * (t2 - t) + b2 * (t - t1)) / (t2 - t1)
        let dc = (b2 - b1) / (t2 - t1) + (e1 * (t2 - t) + e2 * (t - t1)) / (t2 - t1)
        return (c, dc)
    }
}
