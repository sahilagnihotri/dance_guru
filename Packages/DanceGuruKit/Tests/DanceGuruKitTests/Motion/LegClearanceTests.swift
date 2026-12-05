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

    static let boneNames = ["left thigh", "left shin", "right thigh", "right shin"]

    static func bones(_ b: BodyPose) -> [(SIMD3<Double>, SIMD3<Double>)] {
        [(b.leftHip, b.leftKnee), (b.leftKnee, b.leftFoot), (b.rightHip, b.rightKnee), (b.rightKnee, b.rightFoot)]
    }

    /// The closest leader leg bone to follower leg bone distance in one frame, and which pair it is.
    static func closest(_ l: BodyPose, _ f: BodyPose) -> (distance: Double, pair: String) {
        var best = (Double.infinity, "")
        for (i, (a0, a1)) in bones(l).enumerated() {
            for (j, (b0, b1)) in bones(f).enumerated() {
                let d = segmentDistance(a0, a1, b0, b1)
                if d < best.0 { best = (d, "leader \(boneNames[i]) to follower \(boneNames[j])") }
            }
        }
        return best
    }

    /// The closest leader leg bone to follower leg bone distance in one frame.
    static func clearance(_ l: BodyPose, _ f: BodyPose) -> Double { closest(l, f).distance }

    /// The pair with the least room over its own floor (`PoseDetail.clearanceFloor` for `style`, DG-117): its
    /// margin, its distance, and its name.
    static func tightest(_ l: BodyPose, _ f: BodyPose, style: Style?) -> (margin: Double, distance: Double, pair: String) {
        var best = (Double.infinity, Double.infinity, "")
        for (i, (a0, a1)) in bones(l).enumerated() {
            for (j, (b0, b1)) in bones(f).enumerated() {
                let d = segmentDistance(a0, a1, b0, b1)
                let floor = PoseDetail.clearanceFloor(leader: PoseDetail.LegBone(rawValue: i)!,
                                                      follower: PoseDetail.LegBone(rawValue: j)!, style: style)
                if d - floor < best.0 { best = (d - floor, d, "leader \(boneNames[i]) to follower \(boneNames[j])") }
            }
        }
        return best
    }

    /// The minimum clearance of each bundled step on its own, sampled every 0.05 beat, after refit.
    /// `clearance` is the distance of the pair with the least room over its own floor (DG-117), `margin` that room.
    func perStep() -> [(id: String, clearance: Double, beat: Double, pair: String, margin: Double)] {
        CouplePoseSolverTests.library.map { step in
            let seq = CouplePoseSolverTests.single(step)
            var worst = (Double.infinity, 0.0, "", Double.infinity), beat = 0.0
            while beat <= seq.durationBeats + 1e-9 {
                let l = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .leader), to: .leader,
                                            solverAnkleHeight: solver.dimensions.ankleHeight)
                let f = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .follower), to: .follower,
                                            solverAnkleHeight: solver.dimensions.ankleHeight)
                let c = Self.tightest(l, f, style: step.style)
                if c.margin < worst.3 { worst = (c.distance, beat, c.pair, c.margin) }
                beat += 0.05
            }
            return (step.id, worst.0, worst.1, worst.2, worst.3)
        }
    }

    /// The step to trace, from LEG_TRACE in the environment or, where an environment prefix is not possible,
    /// a file `.build/LEG_TRACE` in the package holding the step id.
    static var traceID: String? {
        if let id = ProcessInfo.processInfo.environment["LEG_TRACE"] { return id }
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../../.build/LEG_TRACE")
        return (try? String(contentsOf: file, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Every frame of one step, for working on its floor plan (see `traceID`): prints the closest pair, the
    /// hips, knees and feet of both partners every 0.05 beat where the legs are closer than 0.1 m.
    func trace(_ id: String) {
        guard let step = CouplePoseSolverTests.library.first(where: { $0.id == id }) else { return }
        let seq = CouplePoseSolverTests.single(step)
        func xyz(_ v: SIMD3<Double>) -> String { String(format: "(%.2f %.2f %.2f)", v.x, v.y, v.z) }
        var beat = 0.0
        while beat <= seq.durationBeats + 1e-9 {
            let l = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .leader), to: .leader,
                                        solverAnkleHeight: solver.dimensions.ankleHeight)
            let f = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .follower), to: .follower,
                                        solverAnkleHeight: solver.dimensions.ankleHeight)
            let c = Self.closest(l, f)
            if c.distance < 0.1 { print("LEG-TRACE \(String(format: "%.2f", beat)) \(String(format: "%.3f", c.distance)) \(c.pair)"
                  + " | L pelvis \(xyz(l.pelvis)) lk \(xyz(l.leftKnee)) lf \(xyz(l.leftFoot)) rk \(xyz(l.rightKnee)) rf \(xyz(l.rightFoot))"
                  + " | F pelvis \(xyz(f.pelvis)) lk \(xyz(f.leftKnee)) lf \(xyz(f.leftFoot)) rk \(xyz(f.rightKnee)) rf \(xyz(f.rightFoot))") }
            beat += 0.05
        }
    }

    /// The contact allowance is the right thighs in ballroom tango only (DG-117): 0.045 m there, 0.06 m for
    /// the other 15 pairs and for every pair in the Argentine styles.
    @Test func allowanceIsRightThighToRightThighOnly() {
        for style in [Style.ballroomTango, .tango, .milonga, .vals] {
            for l in PoseDetail.LegBone.allCases {
                for f in PoseDetail.LegBone.allCases {
                    let want = style == .ballroomTango && l == .rightThigh && f == .rightThigh ? 0.045 : 0.06
                    #expect(PoseDetail.clearanceFloor(leader: l, follower: f, style: style) == want, "\(style) \(l) \(f)")
                }
            }
        }
        #expect(PoseDetail.clearanceFloor(leader: .rightThigh, follower: .rightThigh, style: nil) == 0.06)
    }

    /// Ballroom tango as the app draws it (human figures, feet grounded with the style): only the right thighs
    /// may come under 0.06 m, never under 0.045 m; every other pair keeps 0.06 m. Every ballroom step at 0.05 beat.
    @Test func ballroomOnlyTheRightThighsComeCloser() {
        var closestOther = (Double.infinity, ""), closestRight = (Double.infinity, ""), under = 0, frames = 0
        let d = solver.dimensions
        for step in CouplePoseSolverTests.library where step.style == .ballroomTango {
            let seq = CouplePoseSolverTests.single(step)
            var beat = 0.0
            while beat <= seq.durationBeats + 1e-9 {
                func posed(_ role: Role) -> BodyPose {
                    HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: role), to: .for(role),
                                        solverAnkleHeight: d.ankleHeight)
                }
                func legs(_ role: Role) -> PoseDetail.Legs {
                    let rig = HumanRig.for(role)
                    return PoseDetail.Legs(foot: FootShape(ankleHeight: rig.ankleHeight), thigh: rig.thigh, shin: rig.shin)
                }
                let g = PoseDetail.grounded(
                    leader: posed(.leader), PoseDetail.at(sequence: seq, atBeat: beat, role: .leader), legs: legs(.leader),
                    follower: posed(.follower), PoseDetail.at(sequence: seq, atBeat: beat, role: .follower),
                    legs: legs(.follower), style: seq.style)
                for (i, (a0, a1)) in Self.bones(g.leader.pose).enumerated() {
                    for (j, (b0, b1)) in Self.bones(g.follower.pose).enumerated() {
                        let dist = Self.segmentDistance(a0, a1, b0, b1), at = "\(step.id) beat \(beat)"
                        if i == 2 && j == 2 {
                            if dist < closestRight.0 { closestRight = (dist, at) }
                            if dist < Self.minimumClearance { under += 1 }
                        } else if dist < closestOther.0 {
                            closestOther = (dist, "\(at) leader \(Self.boneNames[i]) to follower \(Self.boneNames[j])")
                        }
                    }
                }
                frames += 1
                beat += 0.05
            }
        }
        print("BALLROOM-CONTACT \(frames) frames: right thighs at least \(closestRight), under 0.06 in \(under); other pairs at least \(closestOther)")
        #expect(frames > 500)
        #expect(closestOther.0 >= Self.minimumClearance - 1e-9, "\(closestOther)")
        #expect(closestRight.0 >= PoseDetail.ballroomThighContact - 1e-9, "\(closestRight)")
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
    // In ballroom tango the leader's right thigh and the follower's right thigh may come to
    // `PoseDetail.ballroomThighContact` (0.045 m, unsourced, DG-117 and DG-154); every other pair keeps this.

    /// Steps whose floor plan alone puts the partners' legs closer than the minimum, so no knee geometry can
    /// part them. Each is a known issue in the step data (agent-notes/fig.md, DG-42). When the data is fixed
    /// the known issue stops being recorded and this list must shrink. It is empty: the history of each fix
    /// is in agent-notes/steps.md, giro.md, crosswalk.md and basic8-rebote.md.
    static let floorPlanLimited: Set<String> = []

    @Test func partnersLegsNeverMeet() {
        if let id = Self.traceID, !id.isEmpty { trace(id) }
        let steps = perStep()
        #expect(steps.count >= 20)
        for s in steps.sorted(by: { $0.id < $1.id }) {
            print("LEG-CLEARANCE \(s.id) \(String(format: "%.3f", s.clearance)) m at beat \(String(format: "%.2f", s.beat)), \(s.pair)")
        }
        for s in steps where !Self.floorPlanLimited.contains(s.id) {
            #expect(s.margin >= 0,
                    "\(s.id): legs \(String(format: "%.3f", s.clearance)) m apart at beat \(s.beat), \(s.pair)")
        }
        for s in steps where Self.floorPlanLimited.contains(s.id) {
            withKnownIssue("\(s.id) is limited by its floor plan") {
                #expect(s.margin >= 0,
                        "\(s.id): legs \(String(format: "%.3f", s.clearance)) m apart at beat \(s.beat)")
            }
        }
        #expect(Set(steps.map(\.id)).isSuperset(of: Self.floorPlanLimited))
    }
}
