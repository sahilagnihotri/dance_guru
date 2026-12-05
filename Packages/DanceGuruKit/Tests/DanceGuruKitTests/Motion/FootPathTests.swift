import Foundation
import Testing
@testable import DanceGuruKit

/// The free foot's path on the floor (`FootPath`): its velocity never steps (DG-157), and where it turns
/// straight back at the collect point it comes to rest there (DG-139).
@Suite("Foot path")
struct FootPathTests {
    let solver = CouplePoseSolver()

    static func f(_ x: Double, _ n: Int = 2) -> String { String(format: "%.\(n)f", x) }

    /// The collect point of a movement's planned path, and the turn there in degrees: between the way in from
    /// the free foot's start mark and the way out toward its first via point or its end mark. Nil when the
    /// movement has no collect point or the foot does not travel.
    static func collect(_ step: Step, _ role: Role, _ index: Int, _ d: BodyDimensions)
        -> (point: SIMD2<Double>, turn: Double)? {
        var before = step.start
        for j in 0..<index { before = step.movements[j].end }
        let m = step.movements[index]
        let from = before.pose(for: role), to = m.end.pose(for: role)
        let standing = from.weight, moving = standing.other
        let start = from.placement(moving).pos, end = to.placement(moving).pos
        let via = m.via?.value(for: role) ?? []
        guard m.collect?.value(for: role) ?? true,
              StepValidator.distance(start, end) > CouplePoseSolver.stillMetres || !via.isEmpty else { return nil }
        let side: Double = moving == .right ? 1 : -1
        let stand = from.placement(standing)
        let collect = stand.pos + CouplePoseSolver.right(stand.angle) * (side * d.collectGap)
        let into = collect - start, out = (via.first ?? end) - collect
        let a = (into * into).sum().squareRoot(), b = (out * out).sum().squareRoot()
        guard a > 1e-6, b > 1e-6 else { return nil }
        return (collect, acos(min(max((into * out).sum() / a / b, -1), 1)) * 180 / .pi)
    }

    /// DG-165: where the solver routes the free foot beside the standing foot instead (`CouplePoseSolver.besideRoute`,
    /// DG-138: its own side's way runs through the standing foot and both marks lie on one side of it), the foot
    /// collects at a knot fixed in the standing foot's frame as that foot turns, on the side its marks lie, not at
    /// `collect`. The standing foot's frame at movement fraction t, as the solver moves it (`standAt`), and each
    /// candidate collect knot of the route (`besideRouteKnots`), in that frame, with the turn there along the route.
    /// Nil where the marks lie on both sides of the standing foot, so no route is taken.
    static func routeCollects(_ step: Step, _ role: Role, _ index: Int, _ d: BodyDimensions)
        -> (frame: (Double) -> (pos: SIMD2<Double>, yaw: Double), knots: [(local: SIMD2<Double>, turn: Double)])? {
        var before = step.start
        for j in 0..<index { before = step.movements[j].end }
        let m = step.movements[index]
        let from = before.pose(for: role), to = m.end.pose(for: role)
        let standing = from.weight, moving = standing.other
        let sf = from.placement(standing), st = to.placement(standing)
        let action = StyleAction.of(step.style)
        let span = action.footArrives - action.footStarts
        func stand(_ u: Double) -> (pos: SIMD2<Double>, yaw: Double) {
            let s = span > 0 ? action.footStarts + u * span : action.footArrives
            let sh = CouplePoseSolver.smoothstep((s - CouplePoseSolver.weightStarts)
                / (CouplePoseSolver.weightArrives - CouplePoseSolver.weightStarts))
            let tu = action.pivotEnds.map { CouplePoseSolver.smoothstep(s / $0) } ?? sh
            return (CouplePoseSolver.lerp(sf.pos, st.pos, sh), CouplePoseSolver.lerp(sf.angle, st.angle, tu))
        }
        let start = CouplePoseSolver.toLocal(from.placement(moving).pos, stand(0))
        let end = CouplePoseSolver.toLocal(to.placement(moving).pos, stand(1))
        guard start.x * end.x > 0 else { return nil }
        let side: Double = start.x > 0 ? 1 : -1
        var knots: [(local: SIMD2<Double>, turn: Double)] = []
        for set in CouplePoseSolver.besideRouteKnots(start: start, end: end, side: side, collectGap: d.collectGap) {
            guard let i = set.firstIndex(where: { $0.y == 0 }) else { continue }
            let into = set[i] - (i > 0 ? set[i - 1] : start), out = (i + 1 < set.count ? set[i + 1] : end) - set[i]
            let a = (into * into).sum().squareRoot(), b = (out * out).sum().squareRoot()
            guard a > 1e-6, b > 1e-6 else { continue }
            knots.append((set[i], acos(min(max((into * out).sum() / a / b, -1), 1)) * 180 / .pi))
        }
        return ({ t in stand(action.footProgress(t)) }, knots)
    }

    /// The turn alone (`collect`).
    static func collectTurn(_ step: Step, _ role: Role, _ index: Int, _ d: BodyDimensions) -> Double? {
        collect(step, role, index, d)?.turn
    }

    /// The largest second difference of a path sampled `n` times over the movement, times n^2 and divided by
    /// its length: an acceleration per unit length and per movement squared, so paths of any size compare.
    static func acceleration(_ path: FootPath, samples n: Int) -> Double {
        var worst = 0.0
        var previous = path.position(0), current = path.position(1 / Double(n))
        for k in 1..<n {
            let next = path.position(Double(k + 1) / Double(n))
            let d = next - 2 * current + previous
            worst = max(worst, (d * d).sum().squareRoot())
            previous = current
            current = next
        }
        return worst * Double(n) * Double(n) / path.length
    }

    /// DG-157: the foot's velocity never steps, so its acceleration stays bounded however finely it is
    /// sampled. Moving along straight chords between curve samples stepped the velocity at every sample, so
    /// the scaled second difference grew tenfold for each tenfold finer sampling (2834.30 at 1000 samples,
    /// 29209.71 at 10000 over these paths). Following the curve with a smooth pace it converges: 293.41 at
    /// 1000 samples and 310.62 at 10000 (agent-notes/path-r10.md), the worst being a stop where a path turns
    /// straight back. The bounds are that measure with room, not a source.
    @Test func footVelocityNeverSteps() {
        var coarse = 0.0, fine = 0.0, paths = 0
        for seed in UInt64(1)...4 {
            var rng = SplitMix64(seed: seed)
            func r() -> Double { Double.random(in: -0.5...0.5, using: &rng) }
            var shapes: [(SIMD2<Double>, SIMD2<Double>, SIMD2<Double>)] = []
            for _ in 0..<200 { shapes.append((SIMD2(r(), r()), SIMD2(r(), r()), SIMD2(r(), r()))) }
            // Straight back, and nearly: the hardest turns for the pace.
            let a = SIMD2(r(), r()), c = SIMD2(r(), r()), back = a + (c - a) * 0.3
            shapes.append((a, c, back))
            shapes.append((a, c, back + SIMD2(-(c - a).y, (c - a).x) * 0.01))
            for (a, c, b) in shapes {
                guard StepValidator.distance(a, c) > 0.05, StepValidator.distance(c, b) > 0.05 else { continue }
                let path = FootPath(start: a, collect: c, via: [], end: b)
                coarse = max(coarse, Self.acceleration(path, samples: 1000))
                fine = max(fine, Self.acceleration(path, samples: 10000))
                paths += 1
            }
        }
        print("FOOT-ACCEL paths \(paths), worst at 1000 samples \(Self.f(coarse)), at 10000 \(Self.f(fine))")
        #expect(paths > 500)
        #expect(fine < 350, "the foot's velocity steps: acceleration \(Self.f(fine)) at 10000 samples")
        #expect(fine < 1.2 * coarse, "acceleration grows with finer sampling: \(Self.f(coarse)) to \(Self.f(fine))")
    }

    /// DG-157: the spike solver-r10 measured in tango.media.luna follower movement 4 (a speed step of about
    /// 0.09 m per beat at t 0.4697, scaled 1068 at 0.0001 beat) was a vertex of the straight chords the old
    /// FootPath moved along: on the drawn ankle, round there, the scaled acceleration grew 1126, 6146, 90027 m
    /// per beat^2 at 0.0001, 0.00001, 0.000001 beat. Following the curve it settles: 467.85, 476.57, 477.37, the
    /// peak now at t 0.4891, where the foot rounds the standing ankle (agent-notes/path-r10.md). Bounds are those
    /// measures with room, not a source.
    @Test func mediaLunaFootHasNoSpeedStep() throws {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.media.luna" })
        let seq = CouplePoseSolverTests.single(step), m = step.movements[4]
        func worst(_ h: Double) -> Double {
            let lo = 0.44, n = Int((0.08 * m.beats / h).rounded())
            let points = (0...n).map { k -> SIMD2<Double> in
                let b = solver.pose(sequence: seq, atBeat: m.startBeat + lo * m.beats + Double(k) * h, role: .follower)
                return SIMD2(b.leftFoot.x, -b.leftFoot.z)
            }
            return (1..<n).map { k in
                let d = points[k + 1] - 2 * points[k] + points[k - 1]
                return (d * d).sum().squareRoot() / (h * h)
            }.max() ?? 0
        }
        let coarse = worst(0.0001), fine = worst(0.00001)
        print("MEDIA-LUNA follower 4 left foot, m per beat^2: \(Self.f(coarse)) at 0.0001 beat, \(Self.f(fine)) at 0.00001")
        #expect(fine < 600, "the foot's speed steps: \(Self.f(fine)) at 0.00001 beat")
        #expect(fine < 1.2 * coarse, "acceleration grows with finer sampling: \(Self.f(coarse)) to \(Self.f(fine))")
    }

    /// DG-139: where the free foot's way out of the collect point runs straight back along its way in (the
    /// side and box steps: it starts 4 cm outside the collect point, comes in and goes back out), it comes to
    /// rest at the collect point before it sets off again, as a real foot does, instead of reversing at speed.
    /// Measured on the ankle the solver draws, every 0.001 beat: before, the floor point reversed at full speed
    /// with a second difference of 70.57 mm per (0.01 beat)^2 at that sampling (milonga.traspie.side, 907.96 at
    /// 0.0001 beat) and never went below 0.16 of its fastest; with `FootPath.restFloor` 0.25 the slowest it
    /// went was 0.054 of its fastest and the worst 16.20, 17.20 at 0.0001 beat, so it converges; with 0.35
    /// (DG-161) the slowest is 0.019 and the worst 9.55 (agent-notes/path-r10.md). With the floor raised to
    /// `FootPath.turnBackFloor` only round a knot that turns back (DG-161, agent-notes/path-r12.md) the slowest is
    /// 0.007 and the worst 2.01 (milonga.traspie.side leader m1). Bounds are those measures with room, tight
    /// enough that the uniform 0.35 floor fails them, not a source.
    @Test func footRestsWhereItTurnsBack() {
        var checked = 0, worstSlowest = 0.0, worstAccel = 0.0, worstAt = ""
        for step in CouplePoseSolverTests.library {
            let seq = CouplePoseSolverTests.single(step)
            let action = StyleAction.of(step.style)
            for role in Role.allCases {
                var before = step.start
                for (i, m) in step.movements.enumerated() {
                    let from = before.pose(for: role)
                    before = m.end
                    guard let turn = Self.collectTurn(step, role, i, solver.dimensions), turn >= 179 else { continue }
                    let moving = from.weight.other
                    let n = Int((m.beats / 0.001).rounded()), h = m.beats / Double(n)
                    let points = (0...n).map { k -> SIMD2<Double> in
                        let b = solver.pose(sequence: seq, atBeat: m.startBeat + min(Double(k) * h, m.beats * (1 - 1e-6)), role: role)
                        let a = moving == .left ? b.leftFoot : b.rightFoot
                        return SIMD2(a.x, -a.z)
                    }
                    let speeds = zip(points, points.dropFirst()).map { StepValidator.distance($0, $1) }
                    let lo = Int(((action.footStarts + 0.05 * (action.footArrives - action.footStarts)) * Double(n)).rounded(.up))
                    let hi = Int(((action.footArrives - 0.05 * (action.footArrives - action.footStarts)) * Double(n)).rounded(.down))
                    let slowest = (speeds[lo..<hi].min() ?? 0) / max(speeds.max() ?? 1, 1e-12)
                    var accel = 0.0
                    for k in 1..<n {
                        let d = points[k + 1] - 2 * points[k] + points[k - 1]
                        accel = max(accel, (d * d).sum().squareRoot() * 1000 / ((h / 0.01) * (h / 0.01)))
                    }
                    checked += 1
                    worstSlowest = max(worstSlowest, slowest)
                    if accel > worstAccel { worstAccel = accel; worstAt = "\(step.id) \(role) m\(i)" }
                    #expect(slowest < 0.015, "\(step.id) \(role) m\(i) turns back at the collect point without resting: slowest \(Self.f(slowest, 3)) of its fastest")
                }
            }
        }
        print("FOOT-HAIRPIN \(checked) movements, slowest at most \(Self.f(worstSlowest, 3)) of the fastest, worst acceleration \(Self.f(worstAccel)) mm per (0.01 beat)^2 at \(worstAt)")
        #expect(checked >= 50)
        #expect(worstAccel < 3, "the foot kinks where it turns back: \(Self.f(worstAccel)) at \(worstAt)")
    }
}
