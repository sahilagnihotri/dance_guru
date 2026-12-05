import Foundation
import Testing
@testable import DanceGuruKit

/// DG-157: the free foot's speed must not step where `CouplePoseSolver.around` sends it round the standing ankle.
/// Where a speed steps, the second difference of the position falls only as h, not h squared, so the scaled
/// acceleration (second difference over h squared) grows without bound as the sampling gets finer; where the motion
/// is C1 it settles. So each detour here is sampled at 1/1000 and 1/10000 of its progress and the two compared.
/// The paths are smooth (quadratic curves) so that only the detour can step: the solver's own FootPath is measured
/// on its side (path-r10).
@Suite("Solver acceleration")
struct SolverAccelerationTests {
    /// The largest scaled acceleration of `f` over progress 0 to 1 at step `h`.
    static func scaled(_ f: (Double) -> SIMD2<Double>, h: Double) -> Double {
        let n = Int((1 / h).rounded())
        let p = (0...n).map { f(Double($0) * h) }
        return (1..<n).map { k -> Double in
            let a = p[k + 1] - 2 * p[k] + p[k - 1]
            return (a * a).sum().squareRoot() / (h * h)
        }.max() ?? 0
    }

    @Test func aroundTheAnkleKeepsTheFootSpeedContinuous() {
        var rng = SplitMix64(seed: 157)
        func r(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &rng) }
        let ring = CouplePoseSolver.ankleGap
        var detours = 0, worstRatio = 0.0, worstFine = 0.0, closest = Double.infinity, markMove = 0.0
        for _ in 0..<300 {
            // A quadratic curve from 0.2 to 0.45 m behind the ankle to as far ahead, bowed up to 8 cm, passing
            // within the ring somewhere.
            let heading = r(-.pi, .pi), dir = SIMD2(cos(heading), sin(heading)), across = SIMD2(-dir.y, dir.x)
            let a = -dir * r(0.2, 0.45) + across * r(-0.05, 0.05), b = dir * r(0.2, 0.45) + across * r(-0.05, 0.05)
            let bow = (a + b) / 2 + across * r(-0.08, 0.08)
            let path = { (u: Double) -> SIMD2<Double> in a * (1 - u) * (1 - u) + bow * 2 * u * (1 - u) + b * u * u }
            let side = across * (r(0, 1) < 0.5 ? 1 : -1)
            guard (0...100).contains(where: { StepValidator.distance(path(Double($0) / 100), .zero) < ring }) else { continue }
            let passing = CouplePoseSolver.around(.zero, side: side, path: path)
            detours += 1
            let coarse = Self.scaled(passing, h: 1e-3), fine = Self.scaled(passing, h: 1e-4)
            worstRatio = max(worstRatio, fine / coarse)
            worstFine = max(worstFine, fine)
            for k in 0...2000 { closest = min(closest, StepValidator.distance(passing(Double(k) / 2000), .zero)) }
            markMove = max(markMove, StepValidator.distance(passing(0), a), StepValidator.distance(passing(1), b))
        }
        print("AROUND-ACC \(detours) detours, worst fine to coarse ratio \(String(format: "%.3f", worstRatio)), worst scaled at 1e-4 \(String(format: "%.1f", worstFine)), closest to the ankle \(String(format: "%.4f", closest)) m")
        #expect(detours > 150)
        // C1: the fine figure stays near the coarse one; a speed step multiplies it by about 10. Measured on
        // 2026-12-05 (agent-notes/solver-r10.md): worst 1.25, and from 1e-4 to 1e-5 the figures grow only 1 to 3
        // percent more, so the 1.25 is 1e-3 under-sampling where the acceleration changes fast (it may change at a
        // stroke: the ease is C1, not C2). 1.5 is unsourced, between the two.
        #expect(worstRatio < 1.5, "scaled acceleration grows \(worstRatio) times from 1e-3 to 1e-4 sampling")
        #expect(closest >= ring - 1e-9, "the foot comes \(closest) m from the ankle, inside the \(ring) m ring")
        #expect(markMove < 1e-12, "a mark moved \(markMove) m")
    }

    /// DG-157: the lift. `footLift * sin(pi * footT)` left the floor with upward speed, and footT is a clamped ramp
    /// (`StyleAction.footProgress`), so in a staccato style the ankle's vertical speed stepped where the foot sets
    /// out and where it lands (path-r10: 142.8 scaled at beat 4.2 in rock.turn and side.step). The lift is sin
    /// squared since DG-41 (53022a1): no vertical speed at either end. Each style's straight swing, well clear of
    /// the standing foot so nothing else bends it, sampled over the movement at 1e-3 and 1e-4.
    @Test func liftLeavesAndMeetsTheFloorWithoutASpeedStep() {
        let solver = CouplePoseSolver()
        let stand = FootPlacement(pos: .zero, angle: 0)
        let from = DancerPose(left: stand, right: FootPlacement(pos: SIMD2(0.25, -0.3), angle: 0), weight: .left, torso: 0, pivot: 0)
        let to = DancerPose(left: stand, right: FootPlacement(pos: SIMD2(0.25, 0.3), angle: 0), weight: .right, torso: 0, pivot: 0)
        for style in [Style.ballroomTango, .tango, nil] {
            let ankle = { (t: Double) -> SIMD2<Double> in
                let p = solver.solve(from: from, to: to, t: t, offset: .zero, collect: false, style: style).rightFoot
                return SIMD2(t, p.y)
            }
            // Only the height: the first coordinate is t itself, which has no second difference.
            let coarse = Self.scaled(ankle, h: 1e-3), fine = Self.scaled(ankle, h: 1e-4)
            print("LIFT-ACC \(String(describing: style)) scaled \(String(format: "%.4f", coarse)) at 1e-3, \(String(format: "%.4f", fine)) at 1e-4")
            #expect(fine < 1.5 * coarse, "\(String(describing: style)): the lift's scaled acceleration grows \(fine / coarse) times")
        }
    }
}
