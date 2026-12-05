import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// A raised heel (DG-69): the foot stands on the heel tip and the sole under the ball, heel up by the shoe,
/// and every pitch the steps ask for is counted from there.
@Suite("Foot shape: raised heel")
struct FootShapeHeelTests {
    /// Her tango sandal: a 7.5 cm heel (Tango-L, 2007: 7.5 to 8.5 cm best for stability, "most wear an 8cm
    /// heel", https://mailman.mit.edu/pipermail/tango-l/2007-October/005372.html). The 1 cm sole is NOT FROM A
    /// SOURCE. Her foot as measured on her mesh (HumanFigureTests.footShapeFitsHerMesh).
    static let sandal = FootShape(ankleHeight: HumanRig.follower.ankleHeight, heel: HumanRig.sandalHeel,
                                  sole: HumanRig.shoeSole)

    /// The heel tip's and the ball's floor points for an ankle at `ankle` pitched `pitch` from rest.
    static func points(_ foot: FootShape, ankle: SIMD3<Double>, yaw: Double, pitch: Double)
        -> (heel: SIMD3<Double>, ball: SIMD3<Double>) {
        let r = pitch * .pi / 180, f = PoseDetail.toes(yaw), c = foot.contacts
        func at(_ p: (along: Double, up: Double)) -> SIMD3<Double> {
            ankle + f * (p.along * cos(r) - p.up * sin(r)) + SIMD3(0, p.along * sin(r) + p.up * cos(r), 0)
        }
        return (at(c.heel), at(c.ball))
    }

    @Test func noHeelIsTheBareFoot() {
        let bare = FootShape(ankleHeight: 0.071)
        #expect(bare.restPitch == 0 && bare.standHeight == 0.071)
        #expect(bare.contacts.heel.along == -0.05 && bare.contacts.heel.up == -0.071)
        #expect(bare.contacts.ball.along == 0.14 && bare.contacts.ball.up == -0.071)
    }

    /// Standing, the heel tip and the sole both touch the floor, the foot heel up by the rise over its
    /// length, and the ankle higher than barefoot.
    @Test func standsOnTheHeelTipAndTheBall() {
        let foot = Self.sandal
        let ankle = SIMD3(0, foot.standHeight, 0)
        let p = Self.points(foot, ankle: ankle, yaw: 30, pitch: 0)
        print("HEEL sandal rest pitch \(foot.restPitch), stands \(foot.standHeight), heel tip \(p.heel), ball \(p.ball)")
        #expect(abs(p.heel.y) < 1e-9 && abs(p.ball.y) < 1e-9)
        #expect(abs(foot.restPitch - -asin(0.065 / 0.19) * 180 / .pi) < 1e-9)
        #expect(foot.standHeight > foot.ankleHeight + 0.04)
        #expect(simd_distance(p.heel, p.ball) > 0.1)
    }

    /// Rolled by any pitch the steps use, standing: the point it rolls about stays put on the floor and the
    /// other never goes below it.
    @Test func rollsAboutTheHeelTipOrTheBall() {
        let foot = Self.sandal, yaw = -60.0
        let ankle = SIMD3(0.3, foot.standHeight, -0.2)
        let rest = Self.points(foot, ankle: ankle, yaw: yaw, pitch: 0)
        var checked = 0
        for pitch in Swift.stride(from: -40.0, through: 25, by: 1) where pitch != 0 {
            let moved = PoseDetail.roll(ankle: ankle, yaw: yaw, pitch: pitch, foot: foot)
            let p = Self.points(foot, ankle: moved, yaw: yaw, pitch: pitch)
            let pivot = pitch > 0 ? (p.heel, rest.heel) : (p.ball, rest.ball)
            #expect(simd_distance(pivot.0, pivot.1) < 1e-9, "pitch \(pitch): pivot moved \(simd_distance(pivot.0, pivot.1))")
            #expect(min(p.heel.y, p.ball.y) > -1e-9, "pitch \(pitch): heel \(p.heel.y), ball \(p.ball.y)")
            checked += 1
        }
        #expect(checked == 65)
    }

    /// Grounded as the app grounds her, shod, through a walk and a giro: no heel tip or ball below the floor,
    /// and a foot asked flat with the weight on it stands on both.
    @Test func groundedShodFeetStayOnTheFloor() throws {
        let solver = CouplePoseSolver(), d = solver.dimensions
        let rig = HumanRig.follower.wearing(heel: HumanRig.sandalHeel)
        #expect(rig.foot == Self.sandal && rig.standHeight == Self.sandal.standHeight)
        var lowest = Double.infinity, flatStands = 0
        for id in ["tango.walk", "tango.giro.left", "ballroom.tango.walks"] {
            let step = try #require(CouplePoseSolverTests.library.first { $0.id == id })
            let seq = CouplePoseSolverTests.single(step)
            var beat = 0.0
            while beat <= seq.durationBeats {
                let pose = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: .follower), to: rig,
                                               solverAnkleHeight: d.ankleHeight)
                let g = PoseDetail.grounded(pose, detail: PoseDetail.at(sequence: seq, atBeat: beat, role: .follower),
                                            foot: Self.sandal, thigh: rig.thigh, shin: rig.shin)
                for side in Foot.allCases {
                    let ankle = side == .left ? g.pose.leftFoot : g.pose.rightFoot
                    let yaw = side == .left ? g.pose.leftFootYaw : g.pose.rightFootYaw
                    let p = Self.points(Self.sandal, ankle: ankle, yaw: yaw, pitch: g.detail.pitch(side))
                    lowest = min(lowest, p.heel.y, p.ball.y)
                    if g.detail.pitch(side) == 0, abs(ankle.y - Self.sandal.standHeight) < 1e-6 {
                        #expect(abs(p.heel.y) < 1e-6 && abs(p.ball.y) < 1e-6)
                        flatStands += 1
                    }
                }
                beat += 0.05
            }
        }
        print("HEEL grounded lowest point \(lowest), \(flatStands) flat stands")
        #expect(lowest > -1e-6)
        #expect(flatStands > 100)
    }

    /// Refitted to a rig in heels, a standing ankle sits at the shod height, and the hips rise with it as far
    /// as the legs reach; bare, the rig is as measured.
    @Test func refitStandsTheAnklesInTheShoes() throws {
        let solver = CouplePoseSolver(), d = solver.dimensions
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.walk" })
        let b = solver.pose(sequence: CouplePoseSolverTests.single(step), atBeat: 0, role: .follower)
        let bare = HumanRetarget.refit(b, to: .follower, solverAnkleHeight: d.ankleHeight)
        let shod = HumanRetarget.refit(b, to: HumanRig.follower.wearing(heel: HumanRig.sandalHeel),
                                       solverAnkleHeight: d.ankleHeight)
        #expect(HumanRig.follower.standHeight == HumanRig.follower.ankleHeight)
        #expect(abs(bare.leftFoot.y - HumanRig.follower.ankleHeight) < 1e-9)
        #expect(abs(shod.leftFoot.y - Self.sandal.standHeight) < 1e-9)
        #expect(abs(shod.rightFoot.y - Self.sandal.standHeight) < 1e-9)
        #expect(shod.pelvis.y > bare.pelvis.y + 0.02)
        print("HEEL refit pelvis bare \(bare.pelvis.y), shod \(shod.pelvis.y)")
    }
}
