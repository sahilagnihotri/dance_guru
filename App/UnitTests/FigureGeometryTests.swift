import Testing
import simd
import DanceGuruKit
@testable import DanceGuru

struct FigureGeometryTests {
    func close(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ tol: Float = 1e-4) -> Bool { simd_distance(a, b) < tol }

    /// A dancer standing at `x`, facing `yaw`, with the pelvis at 0.9 m.
    func standing(x: Double = 0, z: Double = 0, yaw: Double = 0) -> BodyPose {
        let p = SIMD3(x, 0.9, z)
        return BodyPose(pelvis: p, torsoYaw: yaw, leftHip: p, rightHip: p, leftKnee: p, rightKnee: p,
                        leftFoot: SIMD3(x, 0.08, z), rightFoot: SIMD3(x, 0.08, z), leftFootYaw: yaw, rightFootYaw: yaw)
    }

    @Test func boneSpansItsTwoJoints() {
        let a = SIMD3<Float>(0.1, 0.9, -0.2), b = SIMD3<Float>(0.3, 0.5, 0.1)
        let bone = FigureGeometry.bone(from: a, to: b)
        #expect(abs(bone.length - simd_distance(a, b)) < 1e-5)
        let halfAxis = bone.orientation.act(SIMD3(0, 1, 0)) * (bone.length / 2)
        #expect(close(bone.position + halfAxis, b) && close(bone.position - halfAxis, a))
    }

    @Test func boneStraightDownIsStillValid() {
        let bone = FigureGeometry.bone(from: SIMD3(0, 1, 0), to: SIMD3(0, 0, 0))
        #expect(!bone.orientation.vector.x.isNaN)
        #expect(close(bone.position + bone.orientation.act(SIMD3(0, 1, 0)) * 0.5, SIMD3(0, 0, 0)))
    }

    @Test func toesPointTheWayTheFootFaces() {
        // Yaw 0 faces +y on the floor plan, which is -z in the scene; 90 degrees counterclockwise faces -x.
        #expect(close(FigureGeometry.forward(0), SIMD3(0, 0, -1)))
        #expect(close(FigureGeometry.forward(90), SIMD3(-1, 0, 0)))
        let toe = FigureGeometry.toe(ankle: SIMD3(0, 0.08, 0), yaw: 0)
        #expect(toe.z < -0.1 && abs(toe.x) < 1e-5 && toe.y < 0.08)
    }

    @Test func shouldersSitAcrossTheTorso() {
        let upper = FigureGeometry.upperBody(standing(yaw: 0))
        #expect(upper.rightShoulder.x > upper.leftShoulder.x)
        #expect(upper.head.y > upper.chest.y && upper.chest.y > 0.9)
        let turned = FigureGeometry.upperBody(standing(yaw: 90))
        // Facing -x, the dancer's right hand side is -z.
        #expect(turned.rightShoulder.z < turned.leftShoulder.z)
    }

    @Test func camerasLookAtTheCouple() {
        let leader = standing(z: 0, yaw: 0), follower = standing(z: -0.35, yaw: 180)
        let centre = SIMD3<Float>(0, 1.0, -0.175)
        for mode in CameraMode.allCases {
            let cam = FigureGeometry.camera(mode, orbitDegrees: 30, me: .leader, leader: leader, follower: follower)
            #expect(simd_distance(cam.position, cam.target) > 1, "\(mode) sits on its target")
            if mode != .myView { #expect(close(cam.target, centre, 0.01), "\(mode) is not aimed at the couple") }
        }
        let top = FigureGeometry.camera(.top, orbitDegrees: 0, me: .leader, leader: leader, follower: follower)
        #expect(top.position.y > 3)
        let side = FigureGeometry.camera(.side, orbitDegrees: 0, me: .leader, leader: leader, follower: follower)
        #expect(abs(side.position.x) > 2 && abs(side.position.z - centre.z) < 0.01)
    }

    @Test func myViewStandsBehindMeFacingMyPartner() {
        let leader = standing(z: 0, yaw: 0), follower = standing(z: -0.35, yaw: 180)
        let lead = FigureGeometry.camera(.myView, orbitDegrees: 0, me: .leader, leader: leader, follower: follower)
        #expect(lead.position.z > 0.3, "the leader faces -z, so behind is +z")
        #expect(lead.target.z < lead.position.z)
        let follow = FigureGeometry.camera(.myView, orbitDegrees: 0, me: .follower, leader: leader, follower: follower)
        #expect(follow.position.z < -0.6 && follow.target.z > follow.position.z)
    }

    @Test func orbitTurnsAroundTheCouple() {
        let leader = standing(), follower = standing(z: -0.35, yaw: 180)
        let a = FigureGeometry.camera(.orbit, orbitDegrees: 0, me: .leader, leader: leader, follower: follower)
        let b = FigureGeometry.camera(.orbit, orbitDegrees: 90, me: .leader, leader: leader, follower: follower)
        let ra = SIMD2(a.position.x - a.target.x, a.position.z - a.target.z)
        let rb = SIMD2(b.position.x - b.target.x, b.position.z - b.target.z)
        #expect(abs(simd_length(ra) - simd_length(rb)) < 1e-3)
        #expect(abs(simd_dot(ra, rb)) < 1e-3, "90 degrees of orbit should be a quarter turn")
    }
}
