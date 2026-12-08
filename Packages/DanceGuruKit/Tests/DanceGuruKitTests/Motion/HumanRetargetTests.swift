import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// Forward kinematics: hang the rest skeleton from the solver's hips with the retargeted rotations and
/// check it lands where the solver put every joint.
@Suite("Human retarget")
struct HumanRetargetTests {
    let solver = CouplePoseSolver()
    var dims: BodyDimensions { solver.dimensions }

    /// Every bundled step on its own, at 32 beats across it, both roles, plain and mirrored.
    func poses() throws -> [(label: String, pose: BodyPose)] {
        var out: [(String, BodyPose)] = []
        for step in CouplePoseSolverTests.library {
            let seq = CouplePoseSolverTests.single(step)
            for i in 0..<32 {
                let beat = seq.durationBeats * Double(i) / 31
                for role in Role.allCases {
                    let p = solver.pose(sequence: seq, atBeat: beat, role: role)
                    out.append(("\(step.id) \(role) beat \(beat)", p))
                    out.append(("\(step.id) \(role) beat \(beat) mirrored", HumanRetarget.mirrored(p)))
                }
            }
        }
        return out
    }

    func degrees(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double {
        acos(min(1, max(-1, simd_dot(simd_normalize(a), simd_normalize(b))))) * 180 / .pi
    }

    func flat(_ v: SIMD3<Double>) -> SIMD3<Double> { SIMD3(v.x, 0, v.z) }

    @Test func libraryIsNotEmpty() {
        #expect(CouplePoseSolverTests.library.count >= 20)
    }

    @Test func legsLandOnTheSolverJoints() throws {
        let down = HumanRetarget.restDown
        for (label, b) in try poses() {
            let s = HumanRetarget.solve(b)
            for (hip, knee, ankle, thigh, shin) in [(b.leftHip, b.leftKnee, b.leftFoot, s.leftThigh, s.leftShin),
                                                    (b.rightHip, b.rightKnee, b.rightFoot, s.rightThigh, s.rightShin)] {
                let k = hip + thigh.act(down) * dims.thigh
                let a = k + shin.act(down) * dims.shin
                #expect(simd_distance(k, knee) < 0.01, "knee off at \(label)")
                #expect(simd_distance(a, ankle) < 0.01, "ankle off at \(label)")
            }
        }
    }

    /// The twist: a leg bone's front faces the way the knee bends, so the model's kneecap points there.
    @Test func kneesFaceForward() throws {
        let forward = HumanRetarget.restForward
        for (label, b) in try poses() {
            let s = HumanRetarget.solve(b)
            for (hip, knee, ankle, yaw, thigh, shin) in
                [(b.leftHip, b.leftKnee, b.leftFoot, b.leftFootYaw, s.leftThigh, s.leftShin),
                 (b.rightHip, b.rightKnee, b.rightFoot, b.rightFootYaw, s.rightThigh, s.rightShin)] {
                let axis = simd_normalize(ankle - hip)
                let bend = (knee - hip) - axis * simd_dot(knee - hip, axis)
                let expected = simd_length(bend) > 0.002 ? bend : HumanRetarget.forward(yaw: yaw)
                for (name, bone, along) in [("thigh", thigh, knee - hip), ("shin", shin, ankle - knee)] {
                    // A bone can only face square to itself, so compare with the bend seen square to the bone.
                    let d = simd_normalize(along)
                    let square = expected - d * simd_dot(expected, d)
                    #expect(degrees(bone.act(forward), square) < 2, "\(name) twisted at \(label)")
                }
            }
        }
    }

    /// The solver bends every knee over the toes, so on its poses facing the bend and facing the toes are
    /// the same and `kneesFaceForward` alone cannot tell them apart. Here the knee bends straight ahead
    /// while the foot turns out 40 degrees: the kneecap must follow the knee, not the toes.
    @Test func kneeFollowsTheBendNotTheToes() {
        let hip = SIMD3<Double>(0.1, 0.9, 0)
        let knee = SIMD3<Double>(0.1, 0.5, -0.1)
        let ankle = SIMD3<Double>(0.1, 0.1, 0)
        let q = HumanRetarget.limb(from: hip, to: knee, hip: hip, knee: knee, ankle: ankle, toes: -40)
        let front = q.act(HumanRetarget.restForward)
        // Straight ahead and square to the thigh, which leans forward in the y-z plane.
        #expect(abs(front.x) < 1e-6)
        #expect(front.z < -0.5)
    }

    @Test func feetPointWhereTheSolverSays() throws {
        for (label, b) in try poses() {
            let s = HumanRetarget.solve(b)
            #expect(degrees(s.leftFoot.act(HumanRetarget.restForward), HumanRetarget.forward(yaw: b.leftFootYaw)) < 2,
                    "left foot at \(label)")
            #expect(degrees(s.rightFoot.act(HumanRetarget.restForward), HumanRetarget.forward(yaw: b.rightFootYaw)) < 2,
                    "right foot at \(label)")
        }
    }

    /// The pelvis carries the hip joints: its right side points at the right hip, tilting with the hip line
    /// when one hip sits lower (DG-42), and the chest faces the torso yaw, so dissociation shows, tipped
    /// forward and down by the pose's lean (DG-44). Since round 14 no bundled step leans (T14), so the leaning
    /// poses come from `HumanRigTests.leaningCouple()`, the open lesson's couple 0.53 m apart.
    @Test func pelvisAndChestFaceTheRightWay() throws {
        let right = SIMD3<Double>(1, 0, 0)
        var leaned = 0
        let leaning = try HumanRigTests.leaningCouple()
        var leaningPoses: [(label: String, pose: BodyPose)] = []
        for i in 0..<32 {
            let beat = leaning.durationBeats * Double(i) / 31
            for role in Role.allCases {
                let p = solver.pose(sequence: leaning, atBeat: beat, role: role)
                leaningPoses.append(("leaning couple \(role) beat \(beat)", p))
                leaningPoses.append(("leaning couple \(role) beat \(beat) mirrored", HumanRetarget.mirrored(p)))
            }
        }
        for (label, b) in try poses() + leaningPoses {
            let s = HumanRetarget.solve(b)
            #expect(s.hipsPosition == b.pelvis)
            #expect(degrees(s.hips.act(right), b.rightHip - b.leftHip) < 0.5, "pelvis at \(label)")
            let facing = HumanRetarget.forward(yaw: b.torsoYaw)
            let chestFacing = s.chest.act(HumanRetarget.restForward)
            #expect(degrees(chestFacing, HumanRetarget.leanRotation(b).act(facing)) < 2, "chest at \(label)")
            #expect(abs(asin(-chestFacing.y) * 180 / .pi - b.torsoLean) < 2, "chest lean at \(label)")
            leaned += b.torsoLean > 5 ? 1 : 0
            // Hips and chest never face more than a quarter turn apart.
            #expect(degrees(s.hips.act(HumanRetarget.restForward), s.chest.act(HumanRetarget.restForward)) < 90,
                    "hips face away from the chest at \(label)")
        }
        #expect(leaned > 0, "no leaning pose was checked")
    }

    /// Her chest turns at most 60 deg from her pelvis (DG-138, round 14 ruling T4): Myers et al. 2008 measured the
    /// maximum torso to pelvis separation of golfers at 45.6 to 61.8 deg, group means
    /// (https://chs.uky.edu/sites/default/files/2023-12/Myers_2008_Role%20of%20upper%20torso%20and%20pelvis%20during%20golf%20swing.pdf).
    /// Read flat, as yaws: the pelvis faces square to her hip line, the chest the pose's torso yaw. Every follower
    /// pose, plain and mirrored, at 128 beats across each bundled step.
    /// The figures the giro's sources cover: both giros, the media luna (half a giro) and the vals turn (the molinete
    /// danced to vals). Main's ruling, 2026-12-08: an explicit list, so no other figure can take the 90 by its name.
    static let giroFamily: Set<String> = ["tango.giro.left", "tango.giro.right", "tango.media.luna", "vals.turn"]

    @Test func chestTurnsAtMostSixtyFromThePelvis() throws {
        // Only the giro family may bring her chest square on him, up to the 90 deg invariant (U2: "Followers must
        // dissociate, keeping their chest facing the leader as much as possible", https://fredosaurus.com/tango/giro/;
        // the giro asks a "high degree of dissociation",
        // https://yangningyuan.blogspot.com/2017/03/dancing-around-man.html). Every other figure keeps the 60.
        var worst = -Double.infinity, worstAt = "", checked = 0
        for step in CouplePoseSolverTests.library {
            if let cap = step.chestFromPelvis {
                #expect(Self.giroFamily.contains(step.id) && cap <= 90, "\(step.id) declares a chest to pelvis cap of \(cap)")
            }
            let limit = step.chestFromPelvis ?? 60
            let seq = CouplePoseSolverTests.single(step)
            for i in 0..<128 {
                let beat = seq.durationBeats * Double(i) / 127
                let p = solver.pose(sequence: seq, atBeat: beat, role: .follower)
                for b in [p, HumanRetarget.mirrored(p)] {
                    let across = b.rightHip - b.leftHip
                    let hips = degrees(SIMD3(across.z, 0, -across.x), HumanRetarget.forward(yaw: b.torsoYaw))
                    checked += 1
                    if hips - limit > worst { worst = hips - limit; worstAt = "\(step.id) beat \(beat), \(hips) deg" }
                }
            }
        }
        #expect(checked > 0)
        #expect(worst <= 1e-6, "chest \(worst) deg past its figure's cap (60, the giro 90) from the pelvis at \(worstAt)")
    }

    /// The mirror keeps the left leg on the figure's left, which the mannequin's mirror does not.
    @Test func mirrorKeepsLeftOnTheLeft() throws {
        for (label, b) in try poses() {
            let facing = HumanRetarget.forward(yaw: b.torsoYaw)
            let figureRight = simd_cross(facing, SIMD3(0, 1, 0))
            #expect(simd_dot(b.rightHip - b.leftHip, figureRight) > 0, "left hip on the right at \(label)")
        }
    }

    @Test func mirroringTwiceIsTheSamePose() throws {
        for (_, b) in try poses().prefix(200) {
            let back = HumanRetarget.mirrored(HumanRetarget.mirrored(b))
            #expect(simd_distance(back.leftKnee, b.leftKnee) < 1e-9)
            #expect(abs(back.rightFootYaw - b.rightFootYaw).truncatingRemainder(dividingBy: 360) < 1e-9)
        }
    }

    @Test func aimHandlesABoneAlongForward() {
        // A foot pointing straight down the forward axis has no defined twist; it must still hang right.
        let q = HumanRetarget.aim(down: HumanRetarget.restForward, forward: HumanRetarget.restForward)
        #expect(simd_distance(q.act(HumanRetarget.restDown), HumanRetarget.restForward) < 1e-9)
    }
}
