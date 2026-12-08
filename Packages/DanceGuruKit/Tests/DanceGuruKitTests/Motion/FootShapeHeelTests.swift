import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// A raised heel (DG-69): the foot stands on the heel tip and the sole under the ball, heel up by the shoe,
/// and every pitch the steps ask for is counted from there.
@Suite("Foot shape: raised heel")
struct FootShapeHeelTests {
    /// Her tango sandal: a 7.5 cm heel (Tango-L, 2007: 7.5 to 8.5 cm best for stability, "most wear an 8cm
    /// heel", https://mailman.mit.edu/pipermail/tango-l/2007-October/005372.html) on a 3 mm sole (R6,
    /// `HumanRig.shoeSole`). Her foot as measured on her mesh (HumanFigureTests.footShapeFitsHerMesh).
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

    /// The dancer barefoot, whatever shoes the rig wears by default (DG-69: shod by default once every gate
    /// holds in heels), so these tests compare shoes against bare feet either way.
    static func barefoot(_ role: Role) -> HumanRig { HumanRig.for(role).wearing(heel: 0) }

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
        #expect(abs(foot.restPitch - -asin((HumanRig.sandalHeel - HumanRig.shoeSole) / 0.19) * 180 / .pi) < 1e-9)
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
        let bare = HumanRetarget.refit(b, to: Self.barefoot(.follower), solverAnkleHeight: d.ankleHeight)
        let shod = HumanRetarget.refit(b, to: HumanRig.follower.wearing(heel: HumanRig.sandalHeel),
                                       solverAnkleHeight: d.ankleHeight)
        #expect(Self.barefoot(.follower).standHeight == HumanRig.follower.ankleHeight)
        #expect(abs(bare.leftFoot.y - HumanRig.follower.ankleHeight) < 1e-9)
        #expect(abs(shod.leftFoot.y - Self.sandal.standHeight) < 1e-9)
        #expect(abs(shod.rightFoot.y - Self.sandal.standHeight) < 1e-9)
        #expect(shod.pelvis.y > bare.pelvis.y + 0.02)
        print("HEEL refit pelvis bare \(bare.pelvis.y), shod \(shod.pelvis.y)")
    }

    /// In heels the knees bend a little more (R6, DG-69): by Titchenal 2015's midstance figures, 1.06 degrees
    /// in a 3.8 cm heel and 3.92 in an 8.3 cm heel over flat, straight lines between. Every leg of a shod
    /// refit bends that much more than the same refit with no extra bend, and the hips come down only by
    /// what that bend takes off the leg, so each dancer still stands taller than barefoot (Opila 1988: the
    /// alignment at the hip does not change in heels). Barefoot nothing changes.
    @Test func heelsBendTheKneesBySource() throws {
        #expect(HumanRig.kneeBend(heel: 0) == 0)
        #expect(abs(HumanRig.kneeBend(heel: 0.038) - 1.06) < 1e-9)
        #expect(abs(HumanRig.kneeBend(heel: 0.083) - 3.92) < 1e-9)
        let sandal = HumanRig.kneeBend(heel: HumanRig.sandalHeel), his = HumanRig.kneeBend(heel: HumanRig.leaderHeel)
        #expect(sandal > 1.06 && sandal < 3.92 && his > 0 && his < 1.06)
        func flexion(_ hip: SIMD3<Double>, _ knee: SIMD3<Double>, _ ankle: SIMD3<Double>) -> Double {
            let a = simd_normalize(knee - hip), b = simd_normalize(ankle - knee)
            return acos(min(max(simd_dot(a, b), -1), 1)) * 180 / .pi
        }
        let solver = CouplePoseSolver(), d = solver.dimensions
        var legs = 0, least = 99.0, most = 0.0, drop = (low: 9.0, high: 0.0), taller = 9.0
        for id in ["tango.walk", "tango.ochos.forward", "ballroom.tango.walks"] {
            let step = try #require(CouplePoseSolverTests.library.first { $0.id == id })
            let seq = CouplePoseSolverTests.single(step)
            var beat = 0.0
            while beat < seq.durationBeats {
                for (role, heel) in [(Role.follower, HumanRig.sandalHeel), (.leader, HumanRig.leaderHeel)] {
                    let b = solver.pose(sequence: seq, atBeat: beat, role: role)
                    let rig = HumanRig.for(role).wearing(heel: heel)
                    let bent = HumanRetarget.refit(b, to: rig, solverAnkleHeight: d.ankleHeight)
                    let plain = HumanRetarget.refit(b, to: rig, solverAnkleHeight: d.ankleHeight, kneeBend: 0)
                    let bare = HumanRetarget.refit(b, to: Self.barefoot(role), solverAnkleHeight: d.ankleHeight)
                    #expect(bare == HumanRetarget.refit(b, to: Self.barefoot(role), solverAnkleHeight: d.ankleHeight, kneeBend: 0))
                    let extra = HumanRig.kneeBend(heel: heel)
                    for (x, y) in [((bent.leftHip, bent.leftKnee, bent.leftFoot), (plain.leftHip, plain.leftKnee, plain.leftFoot)),
                                   ((bent.rightHip, bent.rightKnee, bent.rightFoot), (plain.rightHip, plain.rightKnee, plain.rightFoot))] {
                        let more = flexion(x.0, x.1, x.2) - flexion(y.0, y.1, y.2)
                        least = min(least, more - extra)
                        most = max(most, more - extra)
                        #expect(abs(more - extra) < 0.01, "\(id) \(role) beat \(beat): knee bends \(more) more, source \(extra)")
                        legs += 1
                    }
                    let down = plain.pelvis.y - bent.pelvis.y
                    drop = (min(drop.low, down), max(drop.high, down))
                    taller = min(taller, bent.pelvis.y - bare.pelvis.y)
                }
                beat += 0.25
            }
        }
        print("HEEL knee bend sandal \(sandal) deg, his \(his) deg; \(legs) legs bend \(least) to \(most) deg past the "
            + "source; hips come down \(drop.low) to \(drop.high) m, still at least \(taller) m over barefoot")
        #expect(legs > 100)
        #expect(drop.low >= 0, "a hip rises when the knee bends more")
        #expect(taller > 0, "shod she stands lower than barefoot")
    }

    /// The hip height refit gives `rig` standing tall: the solver's hips at its pelvis height, each straight
    /// over its ankle.
    static func standingHip(_ rig: HumanRig) -> (left: Double, right: Double) {
        let d = BodyDimensions.default, w = rig.hipHalfWidth
        let b = BodyPose(pelvis: SIMD3(0, d.pelvisHeight, 0), torsoYaw: 0,
                         leftHip: SIMD3(-w, d.pelvisHeight, 0), rightHip: SIMD3(w, d.pelvisHeight, 0),
                         leftKnee: SIMD3(-w, (d.pelvisHeight + d.ankleHeight) / 2, -0.01),
                         rightKnee: SIMD3(w, (d.pelvisHeight + d.ankleHeight) / 2, -0.01),
                         leftFoot: SIMD3(-w, d.ankleHeight, 0), rightFoot: SIMD3(w, d.ankleHeight, 0),
                         leftFootYaw: 0, rightFootYaw: 0)
        let fitted = HumanRetarget.refit(b, to: rig, solverAnkleHeight: d.ankleHeight)
        return (fitted.leftHip.y, fitted.rightHip.y)
    }

    /// Grounding's standing level (`PoseDetail.standingHeight`, which the heel room lifts toward) is the hip
    /// height refit gives a dancer standing tall in the same shoes, knees bent `HumanRig.kneeBend` more by
    /// Titchenal 2015 (DG-69). Each rig in its own heel and in the other's, and barefoot.
    @Test func standingLevelIsRefitsStandingHipInHeels() {
        for (role, heel) in [(Role.follower, HumanRig.sandalHeel), (.follower, HumanRig.leaderHeel),
                             (.leader, HumanRig.leaderHeel), (.leader, HumanRig.sandalHeel), (.follower, 0), (.leader, 0)] {
            let rig = HumanRig.for(role).wearing(heel: heel), hip = Self.standingHip(rig)
            let level = PoseDetail.standingHeight(foot: rig.foot, thigh: rig.thigh, shin: rig.shin)
            print("HEEL standing level \(role) heel \(heel): refit hip \(hip.left), grounding \(level)")
            #expect(abs(hip.left - level) < 1e-9 && abs(hip.right - level) < 1e-9,
                    "\(role) heel \(heel): refit stands the hip at \(hip.left), grounding's level \(level)")
        }
    }

    /// The heel room (ballroom tango, DG-117) raises a heel only for a leg that falls short of the standing
    /// level. A shod leg that reaches 0.1 mm over the level refit gives in heels keeps its heel down; 1 cm
    /// short of it, the room lifts the heel. Measured on the shod probe (agent-notes/shod-r13.md): with the
    /// level left straight-kneed, the open reverse turn's back step kept her heel 5.3 degrees up.
    @Test func heelRoomLeavesALegThatReachesTheShodLevel() {
        for (role, heel) in [(Role.follower, HumanRig.sandalHeel), (.leader, HumanRig.leaderHeel)] {
            let rig = HumanRig.for(role).wearing(heel: heel), foot = rig.foot, w = rig.hipHalfWidth
            let level = Self.standingHip(rig).right
            let reach = 0.999 * (rig.thigh + rig.shin)
            func shown(over: Double) -> Double {
                // The right leg reaches back: the hip 0.1 m short of the level, the ankle where the leg
                // reaches `over` the level from the hip's floor point, the toes pointing at the hip (-z).
                let rise = level + over - foot.standHeight
                let flat = (reach * reach - rise * rise).squareRoot()
                let hipY = level - 0.1
                let pose = BodyPose(pelvis: SIMD3(0, hipY, -flat), torsoYaw: 0,
                                    leftHip: SIMD3(-w, hipY, -flat), rightHip: SIMD3(w, hipY, -flat),
                                    leftKnee: SIMD3(-w, (hipY + foot.standHeight) / 2, -flat - 0.05),
                                    rightKnee: SIMD3(w, (hipY + foot.standHeight) / 2, -flat / 2 - 0.05),
                                    leftFoot: SIMD3(-w, foot.standHeight, -flat), rightFoot: SIMD3(w, foot.standHeight, 0),
                                    leftFootYaw: 0, rightFootYaw: 0)
                let g = PoseDetail.grounded(pose, detail: PoseDetail(rightHeelRoom: -25), foot: foot,
                                            thigh: rig.thigh, shin: rig.shin)
                return g.detail.rightFootPitch
            }
            let reaching = shown(over: 1e-4), short = shown(over: -0.01)
            print("HEEL room \(role) heel \(heel): level \(level), reaching \(reaching) deg, 1 cm short \(short) deg")
            #expect(reaching == 0, "\(role): a leg reaching the shod level is lifted \(reaching) degrees onto its ball")
            #expect(short < -1, "\(role): a leg 1 cm short of the level is not lifted (\(short))")
        }
    }
}
