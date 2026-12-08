import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// Her back hand when her chest is turned off his (DG-138, round 14: T4 lets her chest give way off facing him,
/// "chest facing the leader as much as possible", https://fredosaurus.com/tango/giro/).
@Suite("Back hand")
struct BackHandTests {
    /// giro.right's F3 landing as measured (agent-notes/clamp-r14.md): her left shoulder 0.496 m in front of his
    /// chest middle plane, 0.165 m to his right, 1.292 m up; her arm 0.489 m long. At the drawing limit (0.97) no
    /// point of his back is in reach, and the old give took her hand off his back toward her shoulder, 0.048 m in
    /// front of his chest. Her hand must stay on his body, no more than handsRestOnThePartnersBack's 0.035 m in
    /// front, and within her arm's reach.
    @Test func backHandStaysOnHisSideWhenHerShoulderIsInFront() throws {
        let rig = HumanRigTests()
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.walk" })
        let seq = CouplePoseSolverTests.single(step)
        let leader = rig.fitted(rig.solver.pose(sequence: seq, atBeat: 0, role: .leader), .leader)
        let chest = HumanRigTests.chestMiddle(leader, .leader)
        let front = HumanRetarget.forward(yaw: leader.torsoYaw), right = simd_cross(front, SIMD3(0, 1, 0))
        let reach = HumanRig.follower.upperArm + HumanRig.follower.forearm
        var checked = 0
        for ahead in [0.48, 0.496, 0.505] {
            var shoulder = chest + front * ahead + right * 0.165
            shoulder.y = 1.292
            let back = HumanRetarget.onBack(of: leader, rig: .leader, below: 0.08, blade: 70, from: shoulder,
                                            reach: reach, roundTheSide: true)
            let wrist = HumanRigTests.unleaned(back.wrist, leader, .leader)
            let inFront = simd_dot(wrist - chest, front)
            #expect(inFront < 0.035, "her hand \(inFront) m in front of his chest with her shoulder \(ahead) m ahead")
            #expect(simd_distance(shoulder, back.wrist) <= reach, "her hand out of reach with her shoulder \(ahead) m ahead")
            // On his body: the palm faces his chest's surface, a hand's thickness off it, not in the air.
            let flat = wrist - chest
            let w = HumanRig.leader.chest.halfWidth + HumanRetarget.handThickness
            let d = HumanRig.leader.chest.halfDepth + HumanRetarget.handThickness
            let ellipse = pow(simd_dot(flat, right) / w, 2) + pow(simd_dot(flat, front) / d, 2)
            #expect(ellipse < 1.1, "her hand off his body (\(ellipse) of his chest) with her shoulder \(ahead) m ahead")
            checked += 1
        }
        #expect(checked == 3)
    }
}
