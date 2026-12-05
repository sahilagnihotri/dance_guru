import Foundation
import Testing
@testable import DanceGuruKit

/// DG-138: collect, pivot, then step out (`CouplePoseSolver.BesideRoute`). Where the free foot's usual way (through
/// the collect point on its own side, then round the ankle and moved aside) runs it through the standing foot, and
/// both its marks lie on one side of the standing foot, it comes in beside the standing ankle on that side, turns
/// with the standing foot while it pivots, and steps out from beside it. Through `solve`, so these fail if the
/// solver stops taking the route, not only if `besideRoute` does. OwnFeetClearanceTests holds the bundled figures.
@Suite("Solver beside route")
struct SolverBesideRouteTests {
    let solver = CouplePoseSolver()

    static func floor(_ v: SIMD3<Double>) -> SIMD2<Double> { SIMD2(v.x, -v.z) }

    /// The closest the free left foot's centreline comes to the standing right foot's, and the closest the ankles
    /// come, over the movement every 0.01, with the ankles at both ends.
    func measure(from: DancerPose, to: DancerPose)
        -> (gap: Double, ankles: Double, start: SIMD2<Double>, end: SIMD2<Double>) {
        var gap = Double.infinity, ankles = Double.infinity
        for k in 0...100 {
            let p = solver.solve(from: from, to: to, t: Double(k) / 100, offset: .zero, style: .tango)
            let l = Self.floor(p.leftFoot), r = Self.floor(p.rightFoot)
            gap = min(gap, CouplePoseSolver.footGapBetween(l, p.leftFootYaw, r, p.rightFootYaw))
            ankles = min(ankles, StepValidator.distance(l, r))
        }
        let a = solver.solve(from: from, to: to, t: 0, offset: .zero, style: .tango)
        let b = solver.solve(from: from, to: to, t: 1, offset: .zero, style: .tango)
        return (gap, ankles, Self.floor(a.leftFoot), Self.floor(b.leftFoot))
    }

    /// Both marks on the standing foot's far side, as in tango.ocho.milonguero follower 3 to 5 and the baldosa's
    /// leader 3: her right stands at the origin, her left goes from 0.25 m ahead to 0.25 m behind, 0.12 m to the
    /// right of it. Through the collect point on her left side it crossed the right foot twice (0.001 m); it now
    /// collects on the side it is on.
    @Test func freeFootCollectsOnTheSideItsMarksAreOn() {
        let stand = FootPlacement(pos: .zero, angle: 0)
        let a = SIMD2(0.12, 0.25), b = SIMD2(0.12, -0.25)
        let from = DancerPose(left: FootPlacement(pos: a, angle: 0), right: stand, weight: .right, torso: 0, pivot: 0)
        let to = DancerPose(left: FootPlacement(pos: b, angle: 0), right: stand, weight: .left, torso: 0, pivot: 0)
        let m = measure(from: from, to: to)
        print("BESIDE-ROUTE far side: centreline gap \(m.gap) m, ankles \(m.ankles) m")
        #expect(m.gap >= CouplePoseSolver.footGap, "free foot \(m.gap) m from the standing foot")
        #expect(m.ankles >= CouplePoseSolver.ankleGap - 1e-9, "ankles \(m.ankles) m apart")
        #expect(StepValidator.distance(m.start, a) < 1e-9 && StepValidator.distance(m.end, b) < 1e-9)
    }

    /// A pivot with the free foot beside, as in tango.ochos.back follower 0: her right turns 45 degrees on the spot
    /// while her left, 0.12 m to its left, collects beside it and steps out back and to the left of the turned foot,
    /// 0.32 m aside and 0.10 m back. Turning its own way meanwhile it passed through the right foot (0.000 m); it now
    /// turns with it.
    @Test func freeFootTurnsWithTheStandingFootAndStepsOut() {
        let from = DancerPose(left: FootPlacement(pos: SIMD2(-0.12, 0), angle: 0),
                              right: FootPlacement(pos: .zero, angle: 0), weight: .right, torso: 0, pivot: 0)
        let turned = FootPlacement(pos: .zero, angle: 45)
        let b = turned.pos + SIMD2(cos(.pi / 4), sin(.pi / 4)) * -0.32 + SIMD2(-sin(.pi / 4), cos(.pi / 4)) * -0.10
        let to = DancerPose(left: FootPlacement(pos: b, angle: 45), right: turned, weight: .left, torso: 45, pivot: 45)
        let m = measure(from: from, to: to)
        print("BESIDE-ROUTE pivot: centreline gap \(m.gap) m, ankles \(m.ankles) m")
        #expect(m.gap >= CouplePoseSolver.footGap, "free foot \(m.gap) m from the standing foot")
        #expect(m.ankles >= CouplePoseSolver.ankleGap - 1e-9, "ankles \(m.ankles) m apart")
        #expect(StepValidator.distance(m.start, SIMD2(-0.12, 0)) < 1e-9 && StepValidator.distance(m.end, b) < 1e-9)
    }

    /// DG-123: a staccato (ballroom) foot on the route keeps its delay and hold. The five step's leader movement 1:
    /// his right, 0.21 m behind his left and 0.05 m to its right, comes in beside it while his left turns 90 degrees,
    /// and steps out to his right. On the route as the Argentine feet take it his right moved for 0.520 of the
    /// movement, over FeetMotionTests' staccato 0.5; on the partly eased clock (`besideRouteEase`) it moves for
    /// less, keeps its own feet gap, and still comes in within 0.15 m of his left ankle.
    @Test func staccatoFootKeepsItsHoldOnTheRoute() {
        let from = DancerPose(left: FootPlacement(pos: SIMD2(0.01, 0.145), angle: 0),
                              right: FootPlacement(pos: SIMD2(0.06, -0.065), angle: 0), weight: .left, torso: 20, pivot: 0)
        let to = DancerPose(left: FootPlacement(pos: SIMD2(0.01, 0.145), angle: 90),
                            right: FootPlacement(pos: SIMD2(0.252, 0.227), angle: 90), weight: .right, torso: 60, pivot: 90)
        let poses = (0...100).map { k in
            solver.solve(from: from, to: to, t: min(Double(k) / 100, 1 - 1e-6), offset: .zero, style: .ballroomTango)
        }
        let right = poses.map { Self.floor($0.rightFoot) }, left = poses.map { Self.floor($0.leftFoot) }
        let speeds = zip(right, right.dropFirst()).map { StepValidator.distance($0, $1) }
        let peak = speeds.max() ?? 0
        let moving = Double(speeds.filter { $0 > 0.2 * peak }.count) / Double(speeds.count)
        let gap = poses.indices.map { k in
            CouplePoseSolver.footGapBetween(right[k], poses[k].rightFootYaw, left[k], poses[k].leftFootYaw)
        }.min() ?? 0
        let closest = poses.indices.map { StepValidator.distance(right[$0], left[$0]) }.min() ?? 0
        print("BESIDE-ROUTE staccato: moving \(moving), centreline gap \(gap) m, closest \(closest) m")
        #expect(moving <= 0.5, "moving for \(moving) of the movement")
        #expect(gap >= 0.045, "free foot \(gap) m from the standing foot")
        #expect(closest < 0.15, "comes no nearer than \(closest) m")
    }
}
