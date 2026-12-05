import Foundation
import Testing
@testable import DanceGuruKit

/// DG-159: CouplePoseSolverTests.goingRoundTheAnkleTakesNoMoveAside holds the claim behind the solver's skip (a foot
/// going round the standing ankle by the side would get no move aside plan anyway) by calling `besidePlan` directly,
/// so it passes whether or not the solver skips. Since the claim holds, skipping changes no pose either: what the
/// skip changes is that the solver never works out or keeps a plan for such a solve, which is what lets the kept
/// plan's key leave out the standing foot's turn at the moment (DG-156). This test goes through the solver and
/// asks exactly that.
@Suite("Solver round the ankle")
struct SolverRoundTheAnkleTests {
    @Test func solverSkipsTheMoveAsideGoingRoundTheAnkle() {
        var rng = SplitMix64(seed: 159)
        func r(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &rng) }
        let solver = CouplePoseSolver()
        let ts = (1..<24).map { Double($0) / 24 }
        var round = 0, kept = 0, moved = 0, others = 0, othersKept = 0
        for _ in 0..<800 {
            // The swings of goingRoundTheAnkleTakesNoMoveAside: a still standing foot, a step along its line from
            // behind to ahead, up to 5 cm aside, feet nearly parallel. The few digits of randomness in every mark
            // keep each movement's key its own, so no other test can put a plan under it.
            let centre = SIMD2(r(-0.02, 0.02), r(-0.02, 0.02)), standYaw = r(-180, 180)
            let heading = (standYaw + r(-30, 30)) * .pi / 180
            let dir = SIMD2(-sin(heading), cos(heading)), across = SIMD2(cos(heading), sin(heading))
            let off = r(-0.05, 0.05)
            let a = centre - dir * r(0.30, 0.45) + across * off, b = centre + dir * r(0.30, 0.45) + across * off
            let stand = FootPlacement(pos: centre, angle: standYaw)
            let moveFrom = FootPlacement(pos: a, angle: standYaw + r(-15, 15))
            let moveTo = FootPlacement(pos: b, angle: standYaw + r(-15, 15))
            let movingRight = r(0, 1) < 0.5
            let side: Double = movingRight ? 1 : -1
            // A still standing foot, so `around` goes the same way at every moment.
            let path = FootPath(start: a, collect: nil, via: [], end: b)
            let usesSide = CouplePoseSolver.aroundUsingSide(centre, side: CouplePoseSolver.right(standYaw) * side,
                                                            path: path.position).usesSide
            let from = movingRight
                ? DancerPose(left: stand, right: moveFrom, weight: .left, torso: standYaw, pivot: 0)
                : DancerPose(left: moveFrom, right: stand, weight: .right, torso: standYaw, pivot: 0)
            let to = movingRight
                ? DancerPose(left: stand, right: moveTo, weight: .right, torso: standYaw, pivot: 0)
                : DancerPose(left: moveTo, right: stand, weight: .left, torso: standYaw, pivot: 0)
            let key = CouplePoseSolver.besideKey(side: side, collectGap: solver.dimensions.collectGap, collect: false,
                                                 action: .neutral, moveFrom: moveFrom, moveTo: moveTo, standFrom: stand,
                                                 standTo: stand, standPos: centre, via: [])
            func isKept() -> Bool { CouplePoseSolver.besidePlans.withLock { $0[key] } != nil }
            guard usesSide else {
                // The control: a swing that passes without going round has its plan kept under this key, so the
                // key is the solver's own and an empty lookup below means something.
                _ = solver.solved(from: from, to: to, t: 0.5, offset: .zero, collect: false)
                others += 1
                if isKept() { othersKept += 1 }
                continue
            }
            round += 1
            for t in ts {
                let aside = solver.solved(from: from, to: to, t: t, offset: .zero, collect: false).aside
                if aside != .zero { moved += 1 }
            }
            if isKept() { kept += 1 }
        }
        print("ROUND-THE-ANKLE-SOLVER \(round) swings go round by the side, \(kept) with a kept plan, \(moved) moments moved aside; control \(othersKept) of \(others) kept")
        #expect(round > 100)
        // Most, not all: another test may empty the shared store (keptMoveAsidePlanBelongsToItsOwnMovement) between a
        // solve and its lookup.
        #expect(others > 100 && othersKept * 2 > others, "control: \(othersKept) of \(others) plans kept under the test's key")
        #expect(kept == 0, "\(kept) swings that go round the ankle had a move aside plan worked out and kept")
        #expect(moved == 0, "\(moved) moments of swings that go round the ankle moved aside")
    }
}
