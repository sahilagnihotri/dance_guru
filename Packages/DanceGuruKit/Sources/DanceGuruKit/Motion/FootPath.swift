import Foundation

/// The way the moving foot travels across one movement, on the floor plan.
///
/// One centripetal Catmull Rom curve runs from where the foot starts, through the collect point beside the
/// standing foot, through every authored via point (`Movement.via`) in order, to the mark. The foot moves
/// along it by arc length, eased from rest to rest over the whole movement, so it brushes through the
/// collect point and each via point at speed instead of stopping there (DG-108 rank 1: "Brush through on
/// every step", https://web.mit.edu/al24406/www/dance/7june.html). With `collect` nil (`Movement.collect`
/// false for the role) the curve skips the collect point. Two knots give a straight stroke.
struct FootPath: Sendable {
    /// Points along the curve and the arc length up to each.
    let samples: [SIMD2<Double>]
    let arc: [Double]
    /// Curve samples per knot to knot segment. The foot moves along straight chords between them.
    static let perSegment = 24

    init(start: SIMD2<Double>, collect: SIMD2<Double>?, via: [SIMD2<Double>], end: SIMD2<Double>) {
        var knots = [start]
        for v in [collect].compactMap({ $0 }) + via where StepValidator.distance(v, knots[knots.count - 1]) > 1e-6 {
            knots.append(v)
        }
        if StepValidator.distance(end, knots[knots.count - 1]) > 1e-6 || knots.count == 1 { knots.append(end) }

        var samples = [knots[0]]
        if knots.count == 2 {
            samples.append(knots[1])
        } else {
            let n = knots.count
            // Phantom end knots mirror the neighbour, so the curve leaves and lands without a hook.
            func point(_ i: Int) -> SIMD2<Double> {
                if i < 0 { return 2 * knots[0] - knots[1] }
                if i >= n { return 2 * knots[n - 1] - knots[n - 2] }
                return knots[i]
            }
            for i in 0..<(n - 1) {
                let p0 = point(i - 1), p1 = point(i), p2 = point(i + 1), p3 = point(i + 2)
                for k in 1...Self.perSegment {
                    samples.append(Self.catmullRom(p0, p1, p2, p3, Double(k) / Double(Self.perSegment)))
                }
            }
        }
        var arc = [0.0]
        for i in 1..<samples.count { arc.append(arc[i - 1] + StepValidator.distance(samples[i], samples[i - 1])) }
        self.samples = samples
        self.arc = arc
    }

    /// Length of the curve.
    var length: Double { arc[arc.count - 1] }

    /// The foot's floor point at movement fraction `t`.
    func position(_ t: Double) -> SIMD2<Double> {
        let t = min(max(t, 0), 1)
        let total = length
        guard total > 1e-12 else { return samples[samples.count - 1] }
        let target = CouplePoseSolver.smoothstep(t) * total
        var lo = 0, hi = arc.count - 1
        while hi - lo > 1 {
            let mid = (lo + hi) / 2
            if arc[mid] <= target { lo = mid } else { hi = mid }
        }
        let span = arc[hi] - arc[lo]
        let u = span > 1e-12 ? (target - arc[lo]) / span : 0
        return samples[lo] + (samples[hi] - samples[lo]) * u
    }

    /// Centripetal Catmull Rom (Barry and Goldman's pyramid, alpha 0.5) between `p1` and `p2`: it
    /// passes through every knot and neither cusps nor loops inside a segment.
    static func catmullRom(_ p0: SIMD2<Double>, _ p1: SIMD2<Double>, _ p2: SIMD2<Double>, _ p3: SIMD2<Double>,
                           _ u: Double) -> SIMD2<Double> {
        func knot(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
            max(StepValidator.distance(a, b).squareRoot(), 1e-6)
        }
        let t0 = 0.0, t1 = t0 + knot(p0, p1), t2 = t1 + knot(p1, p2), t3 = t2 + knot(p2, p3)
        let t = t1 + (t2 - t1) * u
        let a1 = p0 * ((t1 - t) / (t1 - t0)) + p1 * ((t - t0) / (t1 - t0))
        let a2 = p1 * ((t2 - t) / (t2 - t1)) + p2 * ((t - t1) / (t2 - t1))
        let a3 = p2 * ((t3 - t) / (t3 - t2)) + p3 * ((t - t2) / (t3 - t2))
        let b1 = a1 * ((t2 - t) / (t2 - t0)) + a2 * ((t - t0) / (t2 - t0))
        let b2 = a2 * ((t3 - t) / (t3 - t1)) + a3 * ((t - t1) / (t3 - t1))
        return b1 * ((t2 - t) / (t2 - t1)) + b2 * ((t - t1) / (t2 - t1))
    }
}
