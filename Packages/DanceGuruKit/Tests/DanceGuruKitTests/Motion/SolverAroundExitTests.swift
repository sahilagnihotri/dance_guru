import Foundation
import Testing
@testable import DanceGuruKit

/// DG-41: where the free foot comes onto the arc round the standing ankle and leaves it (`CouplePoseSolver.around`),
/// its floor distance from the hips must not wobble. The hips sit over the feet, so a hook in that distance is a hook
/// in the free leg's reach, and the pelvis height follows it (SolverPelvisRateTests).
@Suite("Solver around exit")
struct SolverAroundExitTests {
    /// The worst bend in the foot's squared floor distance from the hips (the marks' midpoint), as the largest second
    /// difference over 0.001 of the foot's progress, scaled by the square of that step so it reads in square metres
    /// per progress squared, over the stretches just outside the ring where the foot eases onto the arc and off it.
    /// The swings cross the ring off centre at up to 40 degrees to the line through it, from 0.25 to 0.4 m away.
    static func worstExitBend() -> (bend: Double, detours: Int, at: String) {
        var rng = SplitMix64(seed: 41)
        func r(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &rng) }
        var worst = (bend: 0.0, detours: 0, at: "")
        for i in 0..<1500 {
            let heading = r(-.pi, .pi)
            let dir = SIMD2(cos(heading), sin(heading)), across = SIMD2(-sin(heading), cos(heading))
            let tilt = r(-0.7, 0.7)
            let a = -dir * r(0.25, 0.4) + across * r(-0.05, 0.05)
            let b = (dir * cos(tilt) + across * sin(tilt)) * r(0.25, 0.4) + across * r(-0.05, 0.05)
            let path = FootPath(start: a, collect: nil, via: [], end: b)
            let ring = CouplePoseSolver.ankleGap + CouplePoseSolver.aroundBand
            let n = 1000
            let raw = (0...n).map { path.position(Double($0) / Double(n)) }
            guard raw.contains(where: { length($0) < CouplePoseSolver.ankleGap }) else { continue }
            worst.detours += 1
            let around = CouplePoseSolver.around(.zero, side: across, path: path.position)
            let hips = (a + b) / 2
            // Squared, so it is smooth where the foot passes the hips themselves.
            let d = (0...n).map { p -> Double in let v = around(Double(p) / Double(n)) - hips; return (v * v).sum() }
            let step = 1.0 / Double(n)
            for k in 1..<n where length(raw[k]) >= ring && length(around(Double(k) * step)) >= ring {
                // Only near the ring: within 0.1 m of the ankle.
                guard length(raw[k]) < 0.1 else { continue }
                let bend = abs(d[k + 1] - 2 * d[k] + d[k - 1]) / (step * step)
                if bend > worst.bend { worst.bend = bend; worst.at = "swing \(i) progress \(String(format: "%.3f", Double(k) * step))" }
            }
        }
        return worst
    }

    static func length(_ v: SIMD2<Double>) -> Double { (v * v).sum().squareRoot() }

    /// Measured on 2026-12-05 (agent-notes/solver-r12.md): with the angle round the ankle eased onto the arc's
    /// rate (rounds 10 to 12) the worst bend read 12.12 at `aroundEase` 0.35 and 11.46 at 0.5; with the floor plan
    /// velocity eased onto the arc's (`aroundEase` 0.5) it reads 6.98. A straight swing at this pace reads about 1.
    /// 9 is unsourced, between the two.
    static let exitBendMost = 9.0

    @Test func hipToFootDistanceIsSmoothOffTheArc() {
        let w = Self.worstExitBend()
        print("AROUND-EXIT \(w.detours) detours, worst bend \(String(format: "%.2f", w.bend)) m^2 per progress^2 at \(w.at)")
        #expect(w.detours > 200)
        #expect(w.bend <= Self.exitBendMost, "the foot's distance from the hips bends \(w.bend) at \(w.at)")
    }
}
