import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// The partners' legs never meet: the closest approach between any leader leg bone and any follower leg
/// bone, both fitted to the bundled models, over every bundled step and frame.
@Suite("Leg clearance")
struct LegClearanceTests {
    let solver = CouplePoseSolver()

    /// Closest distance between segments p0 p1 and q0 q1.
    static func segmentDistance(_ p0: SIMD3<Double>, _ p1: SIMD3<Double>, _ q0: SIMD3<Double>,
                                _ q1: SIMD3<Double>) -> Double {
        let d1 = p1 - p0, d2 = q1 - q0, r = p0 - q0
        let a = simd_dot(d1, d1), e = simd_dot(d2, d2), f = simd_dot(d2, r)
        var s = 0.0, t = 0.0
        if a < 1e-12 && e < 1e-12 { return simd_distance(p0, q0) }
        if a < 1e-12 {
            t = min(max(f / e, 0), 1)
        } else {
            let c = simd_dot(d1, r)
            if e < 1e-12 {
                s = min(max(-c / a, 0), 1)
            } else {
                let b = simd_dot(d1, d2), denom = a * e - b * b
                s = denom > 1e-12 ? min(max((b * f - c * e) / denom, 0), 1) : 0
                t = (b * s + f) / e
                if t < 0 {
                    t = 0; s = min(max(-c / a, 0), 1)
                } else if t > 1 {
                    t = 1; s = min(max((b - c) / a, 0), 1)
                }
            }
        }
        return simd_distance(p0 + d1 * s, q0 + d2 * t)
    }

    static func bones(_ b: BodyPose) -> [(SIMD3<Double>, SIMD3<Double>)] {
        [(b.leftHip, b.leftKnee), (b.leftKnee, b.leftFoot), (b.rightHip, b.rightKnee), (b.rightKnee, b.rightFoot)]
    }

    /// The closest leader leg bone to follower leg bone distance in one frame.
    static func clearance(_ l: BodyPose, _ f: BodyPose) -> Double {
        var best = Double.infinity
        for (a0, a1) in bones(l) { for (b0, b1) in bones(f) { best = min(best, segmentDistance(a0, a1, b0, b1)) } }
        return best
    }

    /// The minimum clearance of each bundled step on its own, sampled every 0.05 beat, after refit.
    func perStep() -> [(id: String, clearance: Double, beat: Double)] {
        CouplePoseSolverTests.library.map { step in
            let seq = CouplePoseSolverTests.single(step)
            var worst = (Double.infinity, 0.0), beat = 0.0
            while beat <= seq.durationBeats + 1e-9 {
                let l = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .leader), to: .leader,
                                            solverAnkleHeight: solver.dimensions.ankleHeight)
                let f = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .follower), to: .follower,
                                            solverAnkleHeight: solver.dimensions.ankleHeight)
                let c = Self.clearance(l, f)
                if c < worst.0 { worst = (c, beat) }
                beat += 0.05
            }
            return (step.id, worst.0, worst.1)
        }
    }

    @Test func segmentDistanceKnownCases() {
        // Crossing at right angles, 0.1 apart in y.
        #expect(abs(Self.segmentDistance(SIMD3(-1, 0, 0), SIMD3(1, 0, 0), SIMD3(0, 0.1, -1), SIMD3(0, 0.1, 1)) - 0.1) < 1e-12)
        // Parallel, overlapping.
        #expect(abs(Self.segmentDistance(SIMD3(0, 0, 0), SIMD3(1, 0, 0), SIMD3(0.5, 0.2, 0), SIMD3(2, 0.2, 0)) - 0.2) < 1e-12)
        // End to end along a line.
        #expect(abs(Self.segmentDistance(SIMD3(0, 0, 0), SIMD3(1, 0, 0), SIMD3(1.3, 0, 0), SIMD3(2, 0, 0)) - 0.3) < 1e-12)
    }

    /// Bone to bone, two legs meet skin to skin at about the sum of their radii. An adult knee is roughly
    /// 0.09 to 0.10 m across (anthropometric surveys; not measured on the bundled meshes), so two knees
    /// touch at about 0.09 m between the bones and 0.06 m is already legs pressed together, the closest a
    /// tango couple walking in line gets. Less is one leg passing through the other.
    static let minimumClearance = 0.06

    /// Steps whose floor plan alone puts the partners' legs closer than the minimum, so no knee geometry can
    /// part them. Each is a known issue in the step data (agent-notes/fig.md, DG-42): crosswalk puts the
    /// follower's left foot on the leader's right foot mark at beat 10, basic8 crosses the follower's left
    /// foot 0.16 m from the leader's left at the cruzada, rebote rocks both partners in one track with both
    /// hips low, and the turns walk the follower round within a knee's width of the leader's pivot. When the
    /// data is fixed the known issue stops being recorded and this list must shrink.
    static let floorPlanLimited: Set<String> = ["tango.crosswalk", "tango.basic8", "tango.rebote",
                                                "tango.giro.left", "vals.turn"]

    @Test func partnersLegsNeverMeet() {
        let steps = perStep()
        #expect(steps.count >= 20)
        for s in steps.sorted(by: { $0.id < $1.id }) {
            print("LEG-CLEARANCE \(s.id) \(String(format: "%.3f", s.clearance)) m at beat \(String(format: "%.2f", s.beat))")
        }
        for s in steps where !Self.floorPlanLimited.contains(s.id) {
            #expect(s.clearance >= Self.minimumClearance,
                    "\(s.id): legs \(String(format: "%.3f", s.clearance)) m apart at beat \(s.beat)")
        }
        for s in steps where Self.floorPlanLimited.contains(s.id) {
            withKnownIssue("\(s.id) is limited by its floor plan") {
                #expect(s.clearance >= Self.minimumClearance,
                        "\(s.id): legs \(String(format: "%.3f", s.clearance)) m apart at beat \(s.beat)")
            }
        }
        #expect(Set(steps.map(\.id)).isSuperset(of: Self.floorPlanLimited))
    }
}
