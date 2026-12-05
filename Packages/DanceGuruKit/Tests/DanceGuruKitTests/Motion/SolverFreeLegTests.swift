import Foundation
import Testing
@testable import DanceGuruKit

/// DG-70: the step format's free leg (`FreeLeg`), how high the moving ankle rises and how far its knee bends at the
/// middle of the foot's travel, and the solver honouring it. The gancho itself is not authored here.
@Suite("Solver free leg")
struct SolverFreeLegTests {
    let solver = CouplePoseSolver()

    /// A forward step on the right foot, weight on the left, in the neutral action (the foot's clock is the
    /// movement's), so the middle of the travel is t 0.5.
    static let from = DancerPose(left: FootPlacement(pos: SIMD2(-0.06, 0), angle: 0),
                                 right: FootPlacement(pos: SIMD2(0.06, 0), angle: 0), weight: .left, torso: 0, pivot: 0)
    static let to = DancerPose(left: FootPlacement(pos: SIMD2(-0.06, 0), angle: 0),
                               right: FootPlacement(pos: SIMD2(0.06, 0.4), angle: 0), weight: .right, torso: 0, pivot: 0)

    func at(_ t: Double, _ leg: FreeLeg?) -> BodyPose {
        solver.solve(from: Self.from, to: Self.to, t: t, offset: .zero, freeLeg: leg)
    }

    /// The knee's bend from a straight leg, degrees.
    static func bend(hip: SIMD3<Double>, knee: SIMD3<Double>, ankle: SIMD3<Double>) -> Double {
        let a = hip - knee, b = ankle - knee
        let c = (a * b).sum() / ((a * a).sum().squareRoot() * (b * b).sum().squareRoot())
        return 180 - acos(min(max(c, -1), 1)) * 180 / .pi
    }

    /// A bundled step's JSON with `freeLeg` written into its first movement for the follower.
    static func withFreeLeg(_ json: String) throws -> (plain: Step, legged: Step) {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.walk" })
        var object = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(step)) as? [String: Any])
        var movements = try #require(object["movements"] as? [[String: Any]])
        movements[0]["freeLeg"] = try JSONSerialization.jsonObject(with: Data(json.utf8))
        object["movements"] = movements
        let legged = try JSONDecoder().decode(Step.self, from: JSONSerialization.data(withJSONObject: object))
        return (step, legged)
    }

    @Test func freeLegReadsFromTheStepFormat() throws {
        let (plain, legged) = try Self.withFreeLeg(#"{"follower": {"ankleHeight": 0.3, "kneeBend": 90}}"#)
        #expect(plain.movements.allSatisfy { $0.freeLeg == nil })
        #expect(legged.movements[0].freeLeg?.follower == FreeLeg(ankleHeight: 0.3, kneeBend: 90))
        #expect(legged.movements[0].freeLeg?.leader == nil)
        // Either value may be left out.
        let (_, half) = try Self.withFreeLeg(#"{"leader": {"kneeBend": 45}}"#)
        #expect(half.movements[0].freeLeg?.leader == FreeLeg(ankleHeight: nil, kneeBend: 45))
    }

    @Test func freeAnkleRisesToItsHeight() {
        let dims = solver.dimensions
        let lifted = at(0.5, FreeLeg(ankleHeight: 0.2))
        #expect(abs(lifted.rightFoot.y - 0.2) < 1e-9, "free ankle \(lifted.rightFoot.y) m up at the middle")
        // On the floor as it leaves and lands, and the standing ankle never lifts.
        #expect(abs(at(0, FreeLeg(ankleHeight: 0.2)).rightFoot.y - dims.ankleHeight) < 1e-9)
        #expect(abs(at(1, FreeLeg(ankleHeight: 0.2)).rightFoot.y - dims.ankleHeight) < 1e-9)
        #expect(abs(lifted.leftFoot.y - dims.ankleHeight) < 1e-9)
        // Without the field the step keeps its own lift.
        #expect(abs(at(0.5, nil).rightFoot.y - (dims.ankleHeight + dims.footLift)) < 1e-9)
    }

    @Test func freeKneeBendsAsAsked() {
        for asked in [45.0, 90.0] {
            let p = at(0.5, FreeLeg(kneeBend: asked))
            let bent = Self.bend(hip: p.rightHip, knee: p.rightKnee, ankle: p.rightFoot)
            print("FREE-LEG knee asked \(asked) got \(bent), ankle \(p.rightFoot.y) m up")
            #expect(abs(bent - asked) < 0.5, "knee bends \(bent) degrees, asked \(asked)")
            #expect(p.rightFoot.y >= solver.dimensions.ankleHeight - 1e-9)
        }
        // The plain step at the same moment, collected under the hip, bends its knee far less than 90 degrees.
        let plain = at(0.5, nil)
        let plainBend = Self.bend(hip: plain.rightHip, knee: plain.rightKnee, ankle: plain.rightFoot)
        print("FREE-LEG plain step knee \(plainBend)")
        #expect(plainBend < 60)
        // Eased: near the start the knee is close to the plain step's.
        let early = at(0.02, FreeLeg(kneeBend: 90)), earlyPlain = at(0.02, nil)
        #expect(abs(Self.bend(hip: early.rightHip, knee: early.rightKnee, ankle: early.rightFoot)
            - Self.bend(hip: earlyPlain.rightHip, knee: earlyPlain.rightKnee, ankle: earlyPlain.rightFoot)) < 5)
    }

    /// `ankleFor` on its own: with the ankle straight under the hip there is no way to come in along, so it
    /// rises to the distance the bend asks for; with room below it keeps its height and comes in.
    @Test func ankleForABend() {
        let hip = SIMD3(0.0, 0.93, 0.0), thigh = 0.45, shin = 0.43
        let reach90 = (thigh * thigh + shin * shin).squareRoot()
        let under = CouplePoseSolver.ankleFor(kneeBend: 90, hip: hip, ankle: SIMD3(0, 0.08, 0), thigh: thigh, shin: shin)
        #expect(abs(under.y - (0.93 - reach90)) < 1e-12 && abs(under.x) < 1e-12 && abs(under.z) < 1e-12)
        let ahead = CouplePoseSolver.ankleFor(kneeBend: 30, hip: hip, ankle: SIMD3(0, 0.08, -0.3), thigh: thigh, shin: shin)
        let reach30 = (thigh * thigh + shin * shin + 2 * thigh * shin * cos(30 * Double.pi / 180)).squareRoot()
        #expect(abs(ahead.y - 0.08) < 1e-12 && ahead.z < 0 && abs(ahead.x) < 1e-12)
        #expect(abs(((ahead - hip) * (ahead - hip)).sum().squareRoot() - reach30) < 1e-12)
    }

    /// The field reaches the solver from a step in a sequence, for the role it names only.
    @Test func sequenceCarriesTheFreeLeg() throws {
        let (_, legged) = try Self.withFreeLeg(#"{"follower": {"ankleHeight": 0.3}}"#)
        let seq = CouplePoseSolverTests.single(legged)
        let m = legged.movements[0]
        let mid = m.startBeat + m.beats / 2
        let free = legged.start.follower.weight.other
        let pose = solver.pose(sequence: seq, atBeat: mid, role: .follower)
        let ankle = free == .left ? pose.leftFoot : pose.rightFoot
        #expect(abs(ankle.y - 0.3) < 1e-6, "follower free ankle \(ankle.y) m up")
        let leader = solver.pose(sequence: seq, atBeat: mid, role: .leader)
        #expect(max(leader.leftFoot.y, leader.rightFoot.y) < 0.2, "leader keeps his step")
    }
}
