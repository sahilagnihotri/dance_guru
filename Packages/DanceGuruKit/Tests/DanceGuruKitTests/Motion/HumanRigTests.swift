import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// Fitting the solver's poses to a model's proportions, and the arms of the embrace.
@Suite("Human rig")
struct HumanRigTests {
    let solver = CouplePoseSolver()

    /// Both partners at 32 beats across every bundled step on its own.
    func couples() -> [(label: String, leader: BodyPose, follower: BodyPose)] {
        var out: [(String, BodyPose, BodyPose)] = []
        for step in CouplePoseSolverTests.library {
            let seq = CouplePoseSolverTests.single(step)
            for i in 0..<32 {
                let beat = seq.durationBeats * Double(i) / 31
                out.append(("\(step.id) beat \(beat)", solver.pose(sequence: seq, atBeat: beat, role: .leader),
                            solver.pose(sequence: seq, atBeat: beat, role: .follower)))
            }
        }
        return out
    }

    func fitted(_ b: BodyPose, _ role: Role) -> BodyPose {
        HumanRetarget.refit(b, to: .for(role), solverAnkleHeight: solver.dimensions.ankleHeight)
    }

    @Test func libraryIsNotEmpty() {
        #expect(couples().count >= 20 * 32)
    }

    /// The model's ankles land on the solver's ankle marks, raised or lowered by the difference in ankle
    /// height, so its soles sit on the floor where the step file puts the feet.
    @Test func refitKeepsFeetOnTheirMarks() {
        for (label, lead, follow) in couples() {
            for (role, b) in [(Role.leader, lead), (.follower, follow)] {
                let f = fitted(b, role)
                let lift = SIMD3(0, HumanRig.for(role).ankleHeight - solver.dimensions.ankleHeight, 0)
                #expect(simd_distance(f.leftFoot, b.leftFoot + lift) < 0.01, "\(role) left ankle at \(label)")
                #expect(simd_distance(f.rightFoot, b.rightFoot + lift) < 0.01, "\(role) right ankle at \(label)")
            }
        }
    }

    @Test func refitUsesTheModelsBones() {
        for (label, lead, follow) in couples() {
            for (role, b) in [(Role.leader, lead), (.follower, follow)] {
                let rig = HumanRig.for(role), f = fitted(b, role)
                for (hip, knee, ankle) in [(f.leftHip, f.leftKnee, f.leftFoot), (f.rightHip, f.rightKnee, f.rightFoot)] {
                    #expect(abs(simd_distance(hip, knee) - rig.thigh) < 1e-6, "\(role) thigh at \(label)")
                    #expect(abs(simd_distance(knee, ankle) - rig.shin) < 1e-6, "\(role) shin at \(label)")
                }
                #expect(abs(simd_distance(f.leftHip, f.rightHip) - 2 * rig.hipHalfWidth) < 1e-6)
                #expect(abs(f.pelvis.y - f.leftHip.y) < 1e-9, "pelvis left the hip line at \(label)")
            }
        }
    }

    /// The knee still bends the way the solver bent it.
    @Test func refitKeepsTheBend() {
        for (label, lead, follow) in couples() {
            for (role, b) in [(Role.leader, lead), (.follower, follow)] {
                let f = fitted(b, role)
                for (old, new) in [((b.leftHip, b.leftKnee, b.leftFoot), (f.leftHip, f.leftKnee, f.leftFoot)),
                                   ((b.rightHip, b.rightKnee, b.rightFoot), (f.rightHip, f.rightKnee, f.rightFoot))] {
                    func bend(_ h: SIMD3<Double>, _ k: SIMD3<Double>, _ a: SIMD3<Double>) -> SIMD3<Double> {
                        let axis = simd_normalize(a - h)
                        return (k - h) - axis * simd_dot(k - h, axis)
                    }
                    let was = bend(old.0, old.1, old.2), now = bend(new.0, new.1, new.2)
                    guard simd_length(was) > 0.01 else { continue }
                    #expect(simd_dot(was, now) > 0, "\(role) knee flipped at \(label)")
                }
            }
        }
    }

    @Test func twoBoneReachesAndBendsTowardThePole() {
        let root = SIMD3<Double>(0, 1, 0), target = SIMD3<Double>(0.2, 0.4, -0.1)
        let r = HumanRetarget.twoBone(root: root, target: target, upper: 0.4, lower: 0.35, pole: SIMD3(0, 0, -1))
        #expect(simd_distance(r.end, target) < 1e-9)
        #expect(abs(simd_distance(root, r.joint) - 0.4) < 1e-9)
        #expect(abs(simd_distance(r.joint, r.end) - 0.35) < 1e-9)
        let axis = simd_normalize(target - root)
        let side = (r.joint - root) - axis * simd_dot(r.joint - root, axis)
        #expect(side.z < -0.05, "joint went away from the pole")
    }

    @Test func twoBoneOutOfReachPointsAtTheTarget() {
        let root = SIMD3<Double>(0, 1, 0), target = SIMD3<Double>(0, -1, 0)
        let r = HumanRetarget.twoBone(root: root, target: target, upper: 0.4, lower: 0.35, pole: SIMD3(0, 0, -1))
        #expect(abs(simd_distance(root, r.end) - 0.999 * 0.75) < 1e-9)
        #expect(simd_distance(simd_normalize(r.end - root), SIMD3(0, -1, 0)) < 1e-9)
        #expect(abs(simd_distance(root, r.joint) - 0.4) < 1e-9)
    }

    @Test func twoBoneWithThePoleAlongTheBone() {
        let r = HumanRetarget.twoBone(root: .zero, target: SIMD3(0, -0.5, 0), upper: 0.4, lower: 0.35, pole: SIMD3(0, -1, 0))
        #expect(abs(simd_length(r.joint) - 0.4) < 1e-9)
        #expect(r.joint.x.isFinite && r.joint.z.isFinite)
    }

    /// Reach each embrace target from the estimated shoulders with the model's own arms.
    func reach(_ lead: BodyPose, _ follow: BodyPose) -> [(arm: String, miss: Double)] {
        let l = fitted(lead, .leader), f = fitted(follow, .follower)
        let t = HumanRetarget.embrace(leader: l, follower: f)
        let ls = HumanRetarget.shoulders(l, rig: .leader), fs = HumanRetarget.shoulders(f, rig: .follower)
        let lr = HumanRig.leader, fr = HumanRig.follower
        return [("leader left", ls.left, t.leaderLeft, lr), ("leader right", ls.right, t.leaderRight, lr),
                ("follower left", fs.left, t.followerLeft, fr), ("follower right", fs.right, t.followerRight, fr)]
            .map { name, shoulder, arm, rig in
                let r = HumanRetarget.twoBone(root: shoulder, target: arm.hand, upper: rig.upperArm, lower: rig.forearm,
                                              pole: arm.pole)
                return (name, simd_distance(r.end, arm.hand))
            }
    }

    @Test func embraceHandsReachTheirTargets() {
        var worst: [String: (Double, String)] = [:]
        var misses: [String: Int] = [:]
        let all = couples()
        for (label, lead, follow) in all {
            for (arm, miss) in reach(lead, follow) {
                if miss > (worst[arm]?.0 ?? -1) { worst[arm] = (miss, label) }
                if miss > 0.03 { misses[arm, default: 0] += 1 }
            }
        }
        for (arm, w) in worst.sorted(by: { $0.key < $1.key }) {
            print("EMBRACE \(arm): worst miss \(String(format: "%.3f", w.0)) m at \(w.1); over 3 cm in \(misses[arm] ?? 0) of \(all.count)")
        }
        #expect(misses.isEmpty)
    }

    /// The held hands meet: both partners reach for the same point.
    @Test func joinedHandsShareOnePoint() {
        for (_, lead, follow) in couples().prefix(100) {
            let t = HumanRetarget.embrace(leader: lead, follower: follow)
            #expect(t.leaderLeft.hand == t.followerRight.hand)
        }
    }

    /// The leader's right hand rests on the follower's back and the follower's left on the leader's: never
    /// in front of the partner's chest, and on the shoulder blade itself in most frames, sliding round
    /// toward the side only when the partner travels out of reach.
    @Test func handsRestOnThePartnersBack() {
        var onBlade = 0, total = 0
        for (label, lead, follow) in couples() {
            let l = fitted(lead, .leader), f = fitted(follow, .follower)
            let t = HumanRetarget.embrace(leader: l, follower: f)
            let fChest = (f.leftHip + f.rightHip) / 2, lChest = (l.leftHip + l.rightHip) / 2
            let behindFollower = simd_dot(t.leaderRight.hand - fChest, HumanRetarget.forward(yaw: f.torsoYaw))
            let behindLeader = simd_dot(t.followerLeft.hand - lChest, HumanRetarget.forward(yaw: l.torsoYaw))
            #expect(behindFollower < 1e-6, "leader's hand in front of the follower at \(label)")
            #expect(behindLeader < 1e-6, "follower's hand in front of the leader at \(label)")
            onBlade += (behindFollower < -0.05 ? 1 : 0) + (behindLeader < -0.05 ? 1 : 0)
            total += 2
        }
        print("EMBRACE hands on the blade in \(onBlade) of \(total)")
        #expect(Double(onBlade) >= 0.9 * Double(total))
    }

    /// An arm bone hangs along its segment, and a bent arm faces the way the hand swings.
    @Test func armBoneLandsAndFacesTheSwing() {
        let shoulder = SIMD3<Double>(-0.2, 1.4, 0), elbow = SIMD3<Double>(-0.3, 1.2, 0.05)
        let hand = SIMD3<Double>(-0.3, 1.35, -0.2)
        for (from, to) in [(shoulder, elbow), (elbow, hand)] {
            let q = HumanRetarget.armBone(from: from, to: to, shoulder: shoulder, elbow: elbow, hand: hand, chestYaw: 0)
            #expect(simd_distance(q.act(HumanRetarget.restDown), simd_normalize(to - from)) < 1e-9)
            let axis = simd_normalize(hand - shoulder)
            let swing = -((elbow - shoulder) - axis * simd_dot(elbow - shoulder, axis))
            #expect(simd_dot(q.act(HumanRetarget.restForward), swing) > 0, "faces the elbow, not the swing")
        }
    }
}
