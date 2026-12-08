import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// Her back hand in the giro (DG-183, round 14 ruling U2, agent-notes/hand2-r14.md).
@Suite("Back hand")
struct BackHandTests {
    /// In giro.right her chest comes square on him, up to the 90 deg chest to pelvis limit ("Followers must
    /// dissociate, keeping their chest facing the leader as much as possible", https://fredosaurus.com/tango/giro/),
    /// so her left shoulder stays near enough for her hand to rest on his back with the arm at its usual bend. With
    /// her chest held 60 from her pelvis it turned 29 to 34 deg off him at the F3 landing, her shoulder came 0.51 m
    /// in front of his chest, and her hand came off his back, 0.048 m in front of his chest (the 0.035 gate is
    /// handsRestOnThePartnersBack's). Her arm must not straighten to get there: a straight arm round his side was
    /// a7c45c1's stopgap, which this replaces.
    @Test func giroSquareChestKeepsHerHandOnHisBack() throws {
        let rig = HumanRigTests()
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.giro.right" })
        #expect(step.chestFromPelvis == 90)
        let seq = CouplePoseSolverTests.single(step)
        let reach = HumanRig.follower.upperArm + HumanRig.follower.forearm
        var worst = -Double.infinity, worstAt = 0.0, longest = 0.0, checked = 0
        for i in 0..<128 {
            let beat = seq.durationBeats * Double(i) / 127
            let l = rig.fitted(rig.solver.pose(sequence: seq, atBeat: beat, role: .leader), .leader)
            let f = rig.fitted(rig.solver.pose(sequence: seq, atBeat: beat, role: .follower), .follower)
            let t = HumanRetarget.embrace(step.embrace, leader: l, follower: f)
            let hand = HumanRigTests.unleaned(t.followerLeft.hand, l, .leader)
            let inFront = simd_dot(hand - HumanRigTests.chestMiddle(l, .leader), HumanRetarget.forward(yaw: l.torsoYaw))
            if inFront > worst { worst = inFront; worstAt = beat }
            let shoulder = HumanRetarget.shoulders(f, rig: .follower).left
            longest = max(longest, simd_distance(shoulder, t.followerLeft.hand) / reach)
            checked += 1
        }
        print(String(format: "BACK-HAND giro.right worst %.4f m in front at beat %.3f, arm at most %.3f of reach",
                     worst, worstAt, longest))
        #expect(checked == 128)
        #expect(worst < 0.035, "her hand \(worst) m in front of his chest at beat \(worstAt)")
        #expect(longest <= 0.97 + 1e-6, "her arm straightened to \(longest) of its reach")
    }
}
