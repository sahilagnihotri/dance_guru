import Foundation
import simd
import Testing
@testable import DanceGuruKit

/// Fitting the solver's poses to a model's proportions, and the arms of the embrace.
@Suite("Human rig")
struct HumanRigTests {
    let solver = CouplePoseSolver()

    /// Both partners at 32 beats across every bundled step on its own.
    func couples(lessons: Bool = true) -> [(label: String, leader: BodyPose, follower: BodyPose, embrace: Embrace)] {
        var out: [(String, BodyPose, BodyPose, Embrace)] = []
        for step in CouplePoseSolverTests.library where lessons || !step.isLesson {
            let seq = CouplePoseSolverTests.single(step)
            for i in 0..<32 {
                let beat = seq.durationBeats * Double(i) / 31
                out.append(("\(step.id) beat \(beat)", solver.pose(sequence: seq, atBeat: beat, role: .leader),
                            solver.pose(sequence: seq, atBeat: beat, role: .follower), step.embrace))
            }
        }
        return out
    }

    /// A pose moved by `d`.
    static func shifted(_ b: BodyPose, by d: SIMD3<Double>) -> BodyPose {
        BodyPose(pelvis: b.pelvis + d, torsoYaw: b.torsoYaw, leftHip: b.leftHip + d, rightHip: b.rightHip + d,
                 leftKnee: b.leftKnee + d, rightKnee: b.rightKnee + d, leftFoot: b.leftFoot + d,
                 rightFoot: b.rightFoot + d, leftFootYaw: b.leftFootYaw, rightFootYaw: b.rightFootYaw)
    }

    /// Every couple standing at the close distance (chests within 1 cm, `HumanRetarget.chestGap`) with the
    /// follower moved `extra` metres further from the leader, along the line between their pelvises, as an
    /// open embrace stands. Figures only: the lessons already stand at their own distance, and so do the open
    /// figures' open frames (DG-179), which moved further would stand beyond any embrace danced.
    func apart(_ extra: Double) -> [(label: String, leader: BodyPose, follower: BodyPose, embrace: Embrace)] {
        couples(lessons: false).filter {
            HumanRetarget.chestGap(leader: fitted($0.leader, .leader), follower: fitted($0.follower, .follower)) < 0.01
        }.map { label, l, f, e in
            var d = f.pelvis - l.pelvis
            d.y = 0
            return ("\(label) apart \(extra)", l, Self.shifted(f, by: simd_normalize(d) * extra), e)
        }
    }

    /// A point near `b`'s upper body as it would sit with the chest upright: the pose's lean undone about the
    /// base of the spine, so "behind her back" and "below her shoulders" mean the same leaning or not.
    static func unleaned(_ p: SIMD3<Double>, _ b: BodyPose, _ rig: HumanRig) -> SIMD3<Double> {
        let pivot = (b.leftHip + b.rightHip) / 2 + SIMD3(0, rig.leanPivot, 0)
        return pivot + HumanRetarget.leanRotation(b).inverse.act(p - pivot)
    }

    /// The middle of `b`'s chest on the floor plan: its rig's chest ellipse middle (`HumanRig.chest`, measured
    /// on the mesh, DG-177), at hip height. Her back's middle plane, which the hands are measured from.
    static func chestMiddle(_ b: BodyPose, _ rig: HumanRig) -> SIMD3<Double> {
        (b.leftHip + b.rightHip) / 2 + HumanRetarget.forward(yaw: b.torsoYaw) * rig.chest.forward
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
        for (label, lead, follow, _) in couples() {
            for (role, b) in [(Role.leader, lead), (.follower, follow)] {
                let f = fitted(b, role)
                let lift = SIMD3(0, HumanRig.for(role).standHeight - solver.dimensions.ankleHeight, 0)
                #expect(simd_distance(f.leftFoot, b.leftFoot + lift) < 0.01, "\(role) left ankle at \(label)")
                #expect(simd_distance(f.rightFoot, b.rightFoot + lift) < 0.01, "\(role) right ankle at \(label)")
            }
        }
    }

    @Test func refitUsesTheModelsBones() {
        for (label, lead, follow, _) in couples() {
            for (role, b) in [(Role.leader, lead), (.follower, follow)] {
                let rig = HumanRig.for(role), f = fitted(b, role)
                for (hip, knee, ankle) in [(f.leftHip, f.leftKnee, f.leftFoot), (f.rightHip, f.rightKnee, f.rightFoot)] {
                    #expect(abs(simd_distance(hip, knee) - rig.thigh) < 1e-6, "\(role) thigh at \(label)")
                    #expect(abs(simd_distance(knee, ankle) - rig.shin) < 1e-6, "\(role) shin at \(label)")
                }
                #expect(abs(simd_distance(f.leftHip, f.rightHip) - 2 * rig.hipHalfWidth) < 1e-6)
                // The hip line may tilt (DG-42), but the pelvis stays at its middle and the tilt stays
                // within the solver's hip drop scaled to the model's leg.
                #expect(simd_distance(f.pelvis, (f.leftHip + f.rightHip) / 2) < 1e-9, "pelvis left the hip line at \(label)")
                let scale = (rig.thigh + rig.shin) / (solver.dimensions.thigh + solver.dimensions.shin)
                #expect(abs(f.leftHip.y - f.rightHip.y) <= solver.dimensions.hipDrop * scale + 1e-9,
                        "hips tilt too far at \(label)")
            }
        }
    }

    /// The knee still bends the way the solver bent it.
    @Test func refitKeepsTheBend() {
        for (label, lead, follow, _) in couples() {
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
    func reach(_ lead: BodyPose, _ follow: BodyPose, _ kind: Embrace) -> [(arm: String, miss: Double)] {
        let l = fitted(lead, .leader), f = fitted(follow, .follower)
        let t = HumanRetarget.embrace(kind, leader: l, follower: f)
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

    /// The embrace reaches from the shoulders it is given (DG-28): with every shoulder moved 3 cm back and
    /// 2 cm down from the estimate, as a real skeleton's can sit, the joined hands and the hanging arms reach
    /// exactly from the given shoulders, and the targets move with the shoulders. The hands on the partner's
    /// back slide round the back toward the given shoulder as far as the back allows (`onBack`); where the
    /// partner travels too far round even that is short, so they are held to 5 cm (measured 2026-12-05:
    /// 4.3 cm, leader right in tango.ochos.back, where the estimate itself misses by 1.6 cm).
    @Test func embraceReachesFromTheGivenShoulders() {
        var worst = (0.0, ""), worstBack = (0.0, ""), moved = 0.0, checked = 0
        for (label, lead, follow, kind) in couples() {
            func given(_ b: BodyPose, _ rig: HumanRig) -> Shoulders {
                let s = HumanRetarget.shoulders(b, rig: rig)
                let back = -HumanRetarget.forward(yaw: b.torsoYaw) * 0.03 + SIMD3(0, -0.02, 0)
                return Shoulders(left: s.left + back, right: s.right + back)
            }
            let ls = given(lead, .leader), fs = given(follow, .follower)
            let t = HumanRetarget.embrace(kind, leader: lead, follower: follow, leaderShoulders: ls, followerShoulders: fs)
            let estimated = HumanRetarget.embrace(kind, leader: lead, follower: follow)
            let down = HumanRetarget.hanging(leader: lead, follower: follow, leaderShoulders: ls, followerShoulders: fs)
            func miss(_ shoulder: SIMD3<Double>, _ arm: EmbraceTargets.Arm, _ rig: HumanRig) -> Double {
                let r = HumanRetarget.twoBone(root: shoulder, target: arm.hand, upper: rig.upperArm, lower: rig.forearm,
                                              pole: arm.pole)
                return simd_distance(r.end, arm.hand)
            }
            for (name, shoulder, arm, rig) in [("leader left", ls.left, t.leaderLeft, HumanRig.leader),
                                               ("follower right", fs.right, t.followerRight, .follower),
                                               ("hanging leader left", ls.left, down.leaderLeft, .leader),
                                               ("hanging leader right", ls.right, down.leaderRight, .leader),
                                               ("hanging follower left", fs.left, down.followerLeft, .follower),
                                               ("hanging follower right", fs.right, down.followerRight, .follower)] {
                let m = miss(shoulder, arm, rig)
                if m > worst.0 { worst = (m, "\(name) \(label)") }
                checked += 1
            }
            for (name, shoulder, arm, rig) in [("leader right", ls.right, t.leaderRight, HumanRig.leader),
                                               ("follower left", fs.left, t.followerLeft, .follower)] {
                let m = miss(shoulder, arm, rig)
                if m > worstBack.0 { worstBack = (m, "\(name) \(label)") }
            }
            moved = max(moved, simd_distance(t.leaderLeft.hand, estimated.leaderLeft.hand),
                        simd_distance(t.followerLeft.hand, estimated.followerLeft.hand))
        }
        // Through the sequence entry point too: the given shoulders reach the hold and the raising arms.
        let lesson = CouplePoseSolverTests.library.first { $0.id == "tango.lesson.embrace.close" }!
        let seq = CouplePoseSolverTests.single(lesson)
        let l = solver.pose(sequence: seq, atBeat: 0.3, role: .leader), f = solver.pose(sequence: seq, atBeat: 0.3, role: .follower)
        let shift = Shoulders(left: HumanRetarget.shoulders(l, rig: .leader).left + SIMD3(0, -0.04, 0),
                              right: HumanRetarget.shoulders(l, rig: .leader).right + SIMD3(0, -0.04, 0))
        let viaSequence = HumanRetarget.embrace(sequence: seq, atBeat: 0.3, leader: l, follower: f, leaderShoulders: shift)
        let plain = HumanRetarget.embrace(sequence: seq, atBeat: 0.3, leader: l, follower: f)
        print("EMBRACE given shoulders: worst miss \(worst.0) m at \(worst.1), back hands \(worstBack.0) m at \(worstBack.1), \(checked) arms, targets moved up to \(moved) m, sequence leader right moved \(simd_distance(viaSequence.leaderRight.hand, plain.leaderRight.hand))")
        #expect(checked > 1000)
        #expect(worst.0 < 0.001, "\(worst.1) misses by \(worst.0) m from its given shoulder")
        #expect(worstBack.0 < 0.05, "\(worstBack.1) misses by \(worstBack.0) m from its given shoulder")
        #expect(moved > 0.01, "the targets ignore the given shoulders")
        #expect(simd_distance(viaSequence.leaderRight.hand, plain.leaderRight.hand) > 0.01)
    }

    /// Every hand reaches its embrace target to within 1 cm as the app draws it (DG-173): the sequence's
    /// embrace (`embrace(sequence:)`, blends and raising included) from the skeleton's own shoulders
    /// (`skeletonShoulders`), every bundled step every 0.05 beat, the 1 cm the app's skeletonLandsOnThePose
    /// holds. The estimated shoulders the other reach checks use sat up to 8 cm off the skeleton's, so with
    /// them the sanguchito of 2ceb14a missed by 0 here and by 3.2 cm in the app.
    @Test func armsReachTheirTargetsFromTheSkeletonsShoulders() throws {
        var worst = (0.0, ""), checked = 0
        var misses: [String] = []
        for step in CouplePoseSolverTests.library {
            let seq = CouplePoseSolverTests.single(step)
            var beat = 0.0
            while beat <= seq.durationBeats + 1e-9 {
                let l = fitted(solver.pose(sequence: seq, atBeat: beat, role: .leader), .leader)
                let f = fitted(solver.pose(sequence: seq, atBeat: beat, role: .follower), .follower)
                let ls = try #require(HumanRetarget.skeletonShoulders(l, rig: .leader))
                let fs = try #require(HumanRetarget.skeletonShoulders(f, rig: .follower))
                let t = HumanRetarget.embrace(sequence: seq, atBeat: beat, leader: l, follower: f, leaderShoulders: ls,
                                              followerShoulders: fs)
                for (name, shoulder, arm, rig) in [("leader left", ls.left, t.leaderLeft, HumanRig.leader),
                                                   ("leader right", ls.right, t.leaderRight, HumanRig.leader),
                                                   ("follower left", fs.left, t.followerLeft, HumanRig.follower),
                                                   ("follower right", fs.right, t.followerRight, HumanRig.follower)] {
                    let r = HumanRetarget.twoBone(root: shoulder, target: arm.hand, upper: rig.upperArm,
                                                  lower: rig.forearm, pole: arm.pole)
                    let miss = simd_distance(r.end, arm.hand), at = "\(name) \(step.id) beat \(beat)"
                    if miss > worst.0 { worst = (miss, at) }
                    if miss > 0.01 { misses.append(String(format: "%@ %.3f", at, miss)) }
                    checked += 1
                }
                beat += 0.05
            }
        }
        print("EMBRACE skeleton shoulders: \(checked) arms, worst miss \(worst.0) m at \(worst.1), \(misses.count) over 1 cm")
        #expect(checked > 10000)
        #expect(misses.isEmpty, "\(misses.prefix(10))")
    }

    /// DG-175: with no shoulders given, the embrace places its targets from the skeleton's shoulders, where the
    /// app draws the arms, not from the estimate (DG-173; his measured here up to 0.11 m off, leaning). Every check that calls
    /// `embrace` or `shoulders` without shoulders (the hold, reach and lean tests) then reads what is drawn.
    /// Every frame of `couples()`, every hand, to rounding.
    @Test func embracePlacesFromTheSkeletonsShouldersByDefault() throws {
        var worst = (0.0, ""), estimateOff = 0.0
        for (label, lead, follow, kind) in couples() {
            let l = fitted(lead, .leader), f = fitted(follow, .follower)
            let ls = try #require(HumanRetarget.skeletonShoulders(l, rig: .leader))
            let fs = try #require(HumanRetarget.skeletonShoulders(f, rig: .follower))
            let plain = HumanRetarget.embrace(kind, leader: l, follower: f)
            let given = HumanRetarget.embrace(kind, leader: l, follower: f, leaderShoulders: ls, followerShoulders: fs)
            for (a, b) in [(plain.leaderLeft, given.leaderLeft), (plain.leaderRight, given.leaderRight),
                           (plain.followerLeft, given.followerLeft), (plain.followerRight, given.followerRight)] {
                let d = simd_distance(a.hand, b.hand)
                if d > worst.0 { worst = (d, label) }
            }
            let e = HumanRetarget.estimatedShoulders(l, rig: .leader)
            estimateOff = max(estimateOff, simd_distance(e.left, ls.left), simd_distance(e.right, ls.right))
        }
        print("EMBRACE default shoulders: hands at most \(worst.0) m from the skeleton shoulder embrace (\(worst.1)); "
            + "the estimate sits up to \(estimateOff) m off his skeleton's shoulders")
        #expect(worst.0 < 1e-9, "the default embrace is \(worst.0) m off the skeleton's at \(worst.1)")
    }

    @Test func embraceHandsReachTheirTargets() {
        var worst: [String: (Double, String)] = [:]
        var misses: [String: Int] = [:]
        let all = couples()
        for (label, lead, follow, kind) in all {
            for (arm, miss) in reach(lead, follow, kind) {
                if miss > (worst[arm]?.0 ?? -1) { worst[arm] = (miss, label) }
                if miss > 0.03 { misses[arm, default: 0] += 1 }
            }
        }
        for (arm, w) in worst.sorted(by: { $0.key < $1.key }) {
            print("EMBRACE \(arm): worst miss \(String(format: "%.3f", w.0)) m at \(w.1); over 3 cm in \(misses[arm] ?? 0) of \(all.count)")
        }
        #expect(misses.isEmpty)
    }

    /// The same reach check for every embrace kind on every frame, and for the open embrace with the
    /// follower a further `openExtra` away in the standing start shape, as the open embrace lesson stands.
    /// (Travelling figures at that distance miss by up to 8.5 cm in the ochos, measured 2026-12-02; no
    /// figure is danced that far apart, see the deferred open figures item.)
    @Test(arguments: [Embrace.close, .open, .v])
    func embraceHandsReachTheirTargetsEveryKind(kind: Embrace) {
        var worst: [String: (Double, String)] = [:], misses = 0
        let frames = couples() + (kind == .open ? standingApart() : [])
        for (label, lead, follow, _) in frames {
            for (arm, miss) in reach(lead, follow, kind) {
                if miss > (worst[arm]?.0 ?? -1) { worst[arm] = (miss, label) }
                if miss > 0.03 { misses += 1 }
            }
        }
        for (arm, w) in worst.sorted(by: { $0.key < $1.key }) {
            print("EMBRACE \(kind) \(arm): worst miss \(String(format: "%.3f", w.0)) m at \(w.1)")
        }
        #expect(misses == 0, "\(kind): \(misses) arms miss by over 3 cm in \(frames.count) frames")
    }

    /// The pelvis to pelvis and shoulder to shoulder distances of the close embrace start, printed for the
    /// agent notes, and equal on both sides when the partners stand square.
    @Test func closeEmbraceChestGapMeasured() throws {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.basic8" })
        let seq = CouplePoseSolverTests.single(step)
        let l = fitted(solver.pose(sequence: seq, atBeat: 0, role: .leader), .leader)
        let f = fitted(solver.pose(sequence: seq, atBeat: 0, role: .follower), .follower)
        let g = HumanRetarget.chestGaps(leader: l, follower: f)
        print("EMBRACE close start: pelvis to pelvis \(simd_distance(l.pelvis, f.pelvis)) m, shoulders closed side \(g.closedSide) m, open side \(g.openSide) m")
        #expect(abs(g.closedSide - g.openSide) < 0.005)
        #expect(g.closedSide > 0.2 && g.closedSide < 0.5)
    }

    /// How much further apart the open embrace lesson stands than the close embrace (follower's feet at y 0.42
    /// instead of 0.35). Chosen so the leader's right hand still reaches her shoulder blade with these
    /// models' arms (measured 2026-12-02: at 0.10 the hand slides round to her side).
    static let openExtra = 0.07

    /// Only the standing start shape: the open embrace lesson holds still, and in travelling frames the
    /// hand may slide round as the partner moves, as the close embrace tests allow.
    func standingApart() -> [(label: String, leader: BodyPose, follower: BodyPose, embrace: Embrace)] {
        apart(Self.openExtra).filter { $0.label.contains(" beat 0.0 ") }
    }

    /// The open embrace: the follower's left hand rests on the outside of the leader's right upper arm, as the
    /// open embrace is taught; not on his back. Every frame, at the close distance and at the lesson's. Round
    /// 14 ruling T15 (agent-notes/research-r14.md): "the follower grasping the leader's upper arm slightly above
    /// elbow level" (FWF e-book p.166), read as 0.05 to 0.10 m above his elbow, drawn at 0.075. Where her arm
    /// cannot reach that spot from her skeleton's shoulder, her hand slides along his arm to the nearest
    /// point she can reach, so the bound for every frame stays "on his upper arm" (0.15 of it to the elbow),
    /// and most frames must hold the drawn spot.
    @Test func openEmbraceFollowerHandOnUpperArm() {
        var most = 0.0, drawn = 0, total = 0
        let above = (lo: 1 - 0.10 / HumanRig.leader.upperArm, hi: 1 - 0.05 / HumanRig.leader.upperArm)
        defer { print("OPEN-EMBRACE her hand at most \(most) of his upper arm, \(drawn) of \(total) frames 0.05 to 0.10 m above his elbow") }
        for (label, lead, follow, _) in apart(Self.openExtra) + couples() {
            let l = fitted(lead, .leader), f = fitted(follow, .follower)
            let t = HumanRetarget.embrace(.open, leader: l, follower: f)
            let shoulder = HumanRetarget.shoulders(l, rig: .leader).right
            let elbow = HumanRetarget.twoBone(root: shoulder, target: t.leaderRight.hand, upper: HumanRig.leader.upperArm,
                                              lower: HumanRig.leader.forearm, pole: t.leaderRight.pole).joint
            let bone = elbow - shoulder
            let s = simd_dot(t.followerLeft.hand - shoulder, bone) / simd_length_squared(bone)
            let closest = shoulder + bone * min(max(s, 0), 1)
            let off = simd_distance(t.followerLeft.hand, closest)
            most = max(most, s)
            total += 1
            drawn += s >= above.lo - 0.005 && s <= above.hi + 0.005 ? 1 : 0
            #expect(s >= 0.15 && s < 1, "follower's hand not on the upper arm (at \(s) of it) at \(label)")
            #expect(abs(off - 0.075) < 0.02, "follower's hand \(off) m off the arm at \(label)")
            let lRight = simd_cross(HumanRetarget.forward(yaw: l.torsoYaw), SIMD3(0, 1, 0))
            #expect(simd_dot(t.followerLeft.hand - closest, lRight) > 0, "hand inside the arm at \(label)")
            let palm = t.followerLeft.palm ?? .zero
            #expect(simd_dot(palm, closest - t.followerLeft.hand) > 0.9 * off, "palm faces off the arm at \(label)")
        }
        #expect(drawn * 10 > total * 9, "her hand 0.05 to 0.10 m above his elbow in only \(drawn) of \(total) frames")
    }

    /// The open embrace apart: the leader's right hand goes from her shoulder blade with the chests touching
    /// (Fredosaurus, her scapula) to the side of her rib cage, "about 6 inches under their armpit"
    /// (tangotopics), as the chests open to the open embrace gap (round 14 ruling T15,
    /// `HumanRetarget.openRibBelow`). The figures moved apart from the close distance, and every frame of the
    /// open embrace lesson itself, which stands at the open gap or wider: there the hand is at her side seam
    /// (within 3 cm of her back's middle plane) at the sourced height (within 2 cm). Everywhere it stays on
    /// her left half, never in front of her side, between her shoulder line and the rib height.
    @Test func openEmbraceLeaderHandFromBladeToRibs() {
        let lesson = couples().filter { $0.label.hasPrefix("tango.lesson.embrace.open ") }
        #expect(lesson.count == 32)
        let frames = standingApart() + lesson
        #expect(frames.count >= 50)
        var risen = 0, highest = 9.0
        for (label, lead, follow, _) in frames {
            let l = fitted(lead, .leader), f = fitted(follow, .follower)
            let t = HumanRetarget.embrace(.open, leader: l, follower: f)
            let centre = Self.chestMiddle(f, .follower)
            let ff = HumanRetarget.forward(yaw: f.torsoYaw), fRight = simd_cross(ff, SIMD3(0, 1, 0))
            let d = Self.unleaned(t.leaderRight.hand, f, .follower) - centre
            let below = HumanRig.follower.shoulderHeight - d.y
            #expect(simd_dot(d, ff) < 0.01, "leader's hand \(simd_dot(d, ff)) m in front of her side at \(label)")
            #expect(simd_dot(d, fRight) < -0.05, "leader's hand not on her left side at \(label)")
            #expect(below > 0.03 && below < HumanRetarget.openRibBelow + 0.02,
                    "leader's hand \(below) m below her shoulders at \(label)")
            if HumanRetarget.chestGap(leader: l, follower: f) >= HumanRetarget.openChestGap {
                #expect(abs(simd_dot(d, ff)) < 0.03, "leader's hand \(simd_dot(d, ff)) m off her side seam at \(label)")
                // The rib height where his arm reaches it; where it does not, the hand rides up her side
                // (`onBack`), still between her shoulder blade and her ribs.
                let rib = HumanRetarget.leaned(centre + SIMD3(0, HumanRig.follower.shoulderHeight - HumanRetarget.openRibBelow, 0)
                                               - fRight * (HumanRig.follower.chest.halfWidth + HumanRetarget.handThickness),
                                               f, rig: .follower)
                let ls = HumanRetarget.shoulders(l, rig: .leader)
                if simd_distance(ls.right, rib) <= 0.97 * (HumanRig.leader.upperArm + HumanRig.leader.forearm) {
                    #expect(abs(below - HumanRetarget.openRibBelow) < 0.02, "leader's hand \(below) m below her shoulders, not at her ribs, at \(label)")
                } else {
                    risen += 1
                    highest = min(highest, below)
                }
            }
        }
        print("OPEN-EMBRACE his hand at her ribs out of reach in \(risen) frames, rode up to \(highest) m below her shoulders")
    }

    /// The figures danced in open embrace (the ochos; the ocho cortado is close since round 14, T13), at
    /// their own distance in every frame:
    /// each hand reaches its target within 3 cm and the leader's right hand stays on the follower's back on
    /// her left half (DG-44). Their floor plans are not moved apart: they chain with close embrace figures.
    @Test func openFiguresHoldTheOpenEmbrace() {
        let open = couples(lessons: false).filter { $0.embrace == .open }
        let ids = Set(open.map { $0.label.components(separatedBy: " beat ")[0] })
        #expect(ids.isSuperset(of: ["tango.ochos.forward", "tango.ochos.back"]), "\(ids)")
        var widest = 0.0
        for (label, lead, follow, _) in open {
            for (arm, miss) in reach(lead, follow, .open) {
                #expect(miss < 0.03, "\(arm) misses by \(miss) m at \(label)")
            }
            let l = fitted(lead, .leader), f = fitted(follow, .follower)
            widest = max(widest, simd_distance(SIMD2(l.pelvis.x, l.pelvis.z), SIMD2(f.pelvis.x, f.pelvis.z)))
            let t = HumanRetarget.embrace(.open, leader: l, follower: f)
            let ff = HumanRetarget.forward(yaw: f.torsoYaw), fRight = simd_cross(ff, SIMD3(0, 1, 0))
            let d = Self.unleaned(t.leaderRight.hand, f, .follower) - Self.chestMiddle(f, .follower)
            // At the widest point of the back ochos the hand slides round to her side seam (90 degrees), so
            // "on her back" here means not past the side; where even that is out of his reach the embrace
            // gives and the hand comes off her side toward his shoulder (DG-28), measured 2026-12-05 at most
            // 3.0 cm forward of the seam (tango.ochos.back and vals.ochos.back), held to 3.5.
            #expect(simd_dot(d, ff) < 0.035, "leader's hand \(simd_dot(d, ff)) m in front of her back at \(label)")
            #expect(simd_dot(d, fRight) < -0.05, "leader's hand not on her left side at \(label)")
        }
        print("EMBRACE open figures: \(open.count) frames, pelvises at most \(String(format: "%.3f", widest)) m apart")
    }

    /// The ballroom closed hold (DG-72, sources in `HumanRetarget.ballroomHold`), every ballroom figure at 32
    /// beats against the Argentine close embrace at the same poses: every hand within 3 cm of reach; his left
    /// hand above his shoulder line with the elbow raised out to the side (the Argentine elbow hangs); his
    /// right hand low on her back and further toward her spine than the Argentine hand, the fingers
    /// pointing down and reaching past her spine (Finch, Dance Central); her left hand tucked under his
    /// right upper arm near the armpit, not on his back.
    @Test func ballroomHoldIsTheBallroomFrame() {
        let up = SIMD3<Double>(0, 1, 0)
        var n = 0, worstMiss = 0.0, lowestHand = Double.infinity, lowestElbow = Double.infinity
        var elbowGain = Double.infinity, bladeGain = Double.infinity, worstPast = -Double.infinity, higher = 0, atSpine = 0
        for step in CouplePoseSolverTests.library where step.style == .ballroomTango {
            let seq = CouplePoseSolverTests.single(step)
            for i in 0..<32 {
                let beat = seq.durationBeats * Double(i) / 31, label = "\(step.id) beat \(beat)"
                let l = fitted(solver.pose(sequence: seq, atBeat: beat, role: .leader), .leader)
                let f = fitted(solver.pose(sequence: seq, atBeat: beat, role: .follower), .follower)
                let t = HumanRetarget.embrace(step.embrace, leader: l, follower: f, style: .ballroomTango)
                let a = HumanRetarget.embrace(step.embrace, leader: l, follower: f)
                let ls = HumanRetarget.shoulders(l, rig: .leader), fs = HumanRetarget.shoulders(f, rig: .follower)
                let lr = HumanRig.leader, fr = HumanRig.follower
                let lf = HumanRetarget.forward(yaw: l.torsoYaw), lRight = simd_cross(lf, up)
                func solve(_ s: SIMD3<Double>, _ arm: EmbraceTargets.Arm, _ rig: HumanRig) -> (end: SIMD3<Double>, joint: SIMD3<Double>) {
                    let r = HumanRetarget.twoBone(root: s, target: arm.hand, upper: rig.upperArm, lower: rig.forearm, pole: arm.pole)
                    return (r.end, r.joint)
                }
                for (name, sh, arm, rig) in [("leader left", ls.left, t.leaderLeft, lr), ("leader right", ls.right, t.leaderRight, lr),
                                             ("follower left", fs.left, t.followerLeft, fr), ("follower right", fs.right, t.followerRight, fr)] {
                    let miss = simd_distance(solve(sh, arm, rig).end, arm.hand)
                    worstMiss = max(worstMiss, miss)
                    #expect(miss < 0.03, "\(name) misses by \(miss) m at \(label)")
                }
                // His left hand above his shoulder line, the elbow out to the side and raised above the
                // Argentine hold's.
                lowestHand = min(lowestHand, t.leaderLeft.hand.y - ls.left.y)
                #expect(t.leaderLeft.hand.y > ls.left.y, "his left hand below his shoulder at \(label)")
                let elbow = solve(ls.left, t.leaderLeft, lr).joint, argentine = solve(ls.left, a.leaderLeft, lr).joint
                lowestElbow = min(lowestElbow, elbow.y - ls.left.y)
                elbowGain = min(elbowGain, elbow.y - argentine.y)
                #expect(elbow.y > ls.left.y - 0.15, "his left elbow \(ls.left.y - elbow.y) m below the shoulder at \(label)")
                #expect(simd_dot(elbow - ls.left, -lRight) > 0.1, "his left elbow not out to the side at \(label)")
                #expect(elbow.y > argentine.y + 0.05, "his left elbow no higher than the Argentine hold at \(label)")
                // His right hand toward her spine, nearer it than the Argentine hand wherever neither had to
                // slide round out of reach; the knuckles at or past her spine, so the fingertips pass it.
                let ff = HumanRetarget.forward(yaw: f.torsoYaw), fRight = simd_cross(ff, up)
                let mid = (f.leftHip + f.rightHip) / 2
                let knuckle = t.leaderRight.hand + (t.leaderRight.fingers ?? .zero) * lr.palm
                let past = simd_dot(knuckle - mid, fRight)
                let toSpine = abs(simd_dot(t.leaderRight.hand - mid, fRight))
                let argentineToSpine = abs(simd_dot(a.leaderRight.hand - mid, fRight))
                bladeGain = min(bladeGain, past)
                worstPast = max(worstPast, past)
                // Out of his reach the hand slides round toward her side (`onBack`), as every hold does; it
                // must still never come round past her spine.
                #expect(past < 0.06, "his knuckles \(past) m past her spine at \(label)")
                if past > -0.02 { atSpine += 1 }
                if toSpine < argentineToSpine - 0.02 { higher += 1 }
                #expect((t.leaderRight.fingers ?? .zero).y < -0.3, "his fingers not pointing down at \(label)")
                // Her left hand under his right upper arm, near the armpit.
                let shoulder = ls.right, upper = solve(ls.right, t.leaderRight, lr).joint - shoulder
                let s = simd_dot(t.followerLeft.hand - shoulder, upper) / simd_length_squared(upper)
                let closest = shoulder + upper * min(max(s, 0), 1)
                let off = simd_distance(t.followerLeft.hand, closest)
                #expect(s > 0.05 && s < 0.45, "her hand at \(s) of his upper arm at \(label)")
                #expect(abs(off - 0.075) < 0.02, "her hand \(off) m off his arm at \(label)")
                #expect(simd_dot(t.followerLeft.hand - closest, up) < -0.05, "her hand not under his arm at \(label)")
                n += 1
            }
        }
        #expect(n >= 200, "\(n) ballroom frames")
        // Measured 2026-12-05: at rest the knuckles sit 1 cm past her spine; at the solver's ballroom
        // distance his arm reaches that low point in 69 of 256 frames and the hand slides round toward her
        // side in the rest (to 20 cm short), nearer her spine than the Argentine hand in 176. Held to 50
        // and 150 so a hold that stops reaching for the spine fails.
        #expect(atSpine >= 50, "his knuckles at or past her spine in only \(atSpine) of \(n)")
        #expect(higher >= 150, "his right hand nearer her spine than the Argentine one in only \(higher) of \(n)")
        print("BALLROOM-HOLD \(n) frames: worst miss \(String(format: "%.4f", worstMiss)) m, his left hand at least \(String(format: "%.3f", lowestHand)) m above his shoulder, elbow at least \(String(format: "%.3f", lowestElbow)) m from it and \(String(format: "%.3f", elbowGain)) m above the Argentine elbow, knuckles \(String(format: "%.3f", bladeGain)) to \(String(format: "%.3f", worstPast)) m past her spine (within 2 cm of it or past in \(atSpine)), nearer it than the Argentine hand in \(higher)")
    }

    /// A ballroom sequence holds the ballroom frame and an Argentine one the close embrace (DG-72).
    @Test func sequenceEmbracePicksTheHoldByStyle() throws {
        for step in CouplePoseSolverTests.library where step.style == .ballroomTango || step.id == "tango.ochos.back" {
            let seq = CouplePoseSolverTests.single(step), beat = seq.durationBeats * 0.4
            let l = solver.pose(sequence: seq, atBeat: beat, role: .leader)
            let f = solver.pose(sequence: seq, atBeat: beat, role: .follower)
            let got = HumanRetarget.embrace(sequence: seq, atBeat: beat, leader: l, follower: f)
            let want = HumanRetarget.embrace(step.embrace, leader: l, follower: f, style: step.style)
            #expect(got == want, "\(step.id)")
            let ballroom = HumanRetarget.embrace(.close, leader: l, follower: f, style: .ballroomTango)
            let argentine = HumanRetarget.embrace(.close, leader: l, follower: f)
            #expect(ballroom != argentine, "\(step.id)")
            if step.style == .ballroomTango { #expect(got == ballroom, "\(step.id)") }
            else { #expect(got != ballroom, "\(step.id)") }
        }
    }

    @Test func blendIsEndpointsAtZeroAndOne() throws {
        let (_, lead, follow, _) = try #require(couples().first)
        let a = HumanRetarget.embrace(.close, leader: lead, follower: follow)
        let b = HumanRetarget.embrace(.open, leader: lead, follower: follow)
        #expect(EmbraceTargets.blend(a, b, 0) == a)
        #expect(EmbraceTargets.blend(a, b, 1) == b)
        #expect(EmbraceTargets.blend(a, b, -1) == a)
        #expect(EmbraceTargets.blend(a, b, 2) == b)
        let mid = EmbraceTargets.blend(a, b, 0.5)
        #expect(simd_distance(mid.followerLeft.hand, (a.followerLeft.hand + b.followerLeft.hand) / 2) < 1e-9)
        #expect(abs(simd_length(try #require(mid.followerLeft.palm)) - 1) < 1e-9)
        #expect(a.followerLeft.hand != b.followerLeft.hand)
    }

    /// A close figure followed by an open one: mid step each has its own embrace, and the hands never jump
    /// across the boundary.
    @Test func sequenceEmbraceBlendsAtBoundary() throws {
        let walk = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.walk" })
        let ochos = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.ochos.forward" })
        #expect(walk.embrace == .close && ochos.embrace == .open)
        let offset = SequenceGenerator.centre(walk.end) - SequenceGenerator.centre(ochos.start)
        let seq = PracticeSequence(style: .tango, placed: [
            PlacedStep(step: walk, startBeat: 0, offset: .zero),
            PlacedStep(step: ochos, startBeat: walk.durationBeats, offset: offset)],
            durationBeats: walk.durationBeats + ochos.durationBeats)
        let b = walk.durationBeats
        #expect(seq.embrace(atBeat: b / 2) == (.close, nil, 0))
        #expect(seq.embrace(atBeat: b + 2) == (.open, nil, 0))
        let near = seq.embrace(atBeat: b - 0.25)
        #expect(near.current == .close && near.next == .open && abs(near.t - 0.25) < 1e-9)

        var worst = 0.0
        var beat = b - 1
        while beat < b + 1 {
            func hands(_ x: Double) -> EmbraceTargets {
                let l = fitted(solver.pose(sequence: seq, atBeat: x, role: .leader), .leader)
                let f = fitted(solver.pose(sequence: seq, atBeat: x, role: .follower), .follower)
                return HumanRetarget.embrace(sequence: seq, atBeat: x, leader: l, follower: f)
            }
            let p = hands(beat), q = hands(beat + 0.01)
            worst = max(worst, simd_distance(p.followerLeft.hand, q.followerLeft.hand),
                        simd_distance(p.leaderRight.hand, q.leaderRight.hand))
            beat += 0.01
        }
        print("EMBRACE worst hand move in 0.01 beat across a close to open boundary: \(worst) m")
        #expect(worst < 0.02, "a hand jumps \(worst) m in 0.01 beat")
    }

    /// The held hands meet palm to palm and hold (DG-64): the palms face each other with their middles a
    /// hand's thickness apart, the hands cross so each one's fingers have the other's edge to close round
    /// (his lean out to his left, hers lean in), and the hold is out to the leader's left at the follower's
    /// shoulder to eye height, not by his head or against her chest.
    ///
    /// Until DG-64 this pinned flat hands: wrists 0.03 m apart and all fingers upright. Hands that hold
    /// each other cross, so the wrists are no longer opposite each other and the fingers lean. The palm
    /// to palm check now measures the middles of the palms.
    ///
    /// Where the hold sits is the sourced reading of R9 (agent-notes/research-r13.md, DG-175): joined hands
    /// "at about the follower's shoulder height" (fredosaurus.com/tango/embrace/), "in the middle between
    /// the two bodies" (Dance Central embrace), out on the open side and never inside either chest. With P
    /// the middle of the two palm middles: (a) P lies on his left of the flat line between the two chest
    /// middles; (b) both wrists and both palm middles stay outside both chest ellipses (`chestDepth` at
    /// least 1); (c) the palms sit 0 to 0.22 m above her right shoulder; (d) in the Argentine family only, P
    /// projects between his left shoulder and her right one (the ballroom hold has its own sourced place,
    /// DG-72). Until round 13 the hold had to stay 0.06 m out beyond his left shoulder, a number with no
    /// source; it is printed, not asserted.
    @Test func joinedHandsMeetPalmToPalm() throws {
        var out = 1.0, crossing = (low: 180.0, high: 0.0), apart = 0.0, heights = (low: 9.0, high: -9.0)
        var pulledIn = 0, openSide = (9.0, ""), inChest = (9.0, ""), between = (low: (9.0, ""), high: (-9.0, ""))
        for (label, lead, follow, kind) in couples() {
            let l = fitted(lead, .leader), f = fitted(follow, .follower)
            let t = HumanRetarget.embrace(kind, leader: l, follower: f)
            let a = t.leaderLeft, b = t.followerRight
            let palmA = try #require(a.palm), palmB = try #require(b.palm)
            let fingersA = try #require(a.fingers), fingersB = try #require(b.fingers)
            // The middle of each palm: half way from the wrist to the knuckles.
            let middleA = a.hand + fingersA * HumanRig.leader.palm / 2
            let middleB = b.hand + fingersB * HumanRig.follower.palm / 2
            let across = simd_dot(middleB - middleA, palmA)
            #expect(abs(across - HumanRetarget.holdGap) < 1e-9, "palms \(across) m apart at \(label)")
            #expect(simd_distance(middleA, middleB) < 0.03, "palms do not overlap at \(label)")
            apart = max(apart, simd_distance(middleA, middleB))
            #expect(simd_dot(palmA, palmB) < -0.99, "\(label)")
            #expect(abs(simd_dot(palmA, fingersA)) < 1e-9 && abs(simd_dot(palmB, fingersB)) < 1e-9, "\(label)")
            #expect(fingersA.y > 0.5 && fingersB.y > 0.5, "fingers not rising at \(label)")
            let ls = HumanRetarget.shoulders(l, rig: .leader), fs = HumanRetarget.shoulders(f, rig: .follower)
            let lRight = simd_cross(HumanRetarget.forward(yaw: l.torsoYaw), SIMD3(0, 1, 0))
            #expect(simd_dot(fingersA, -lRight) > 0.3, "his fingers do not lean out at \(label)")
            #expect(simd_dot(fingersB, lRight) > 0.3, "her fingers do not lean in at \(label)")
            let angle = acos(simd_dot(fingersA, fingersB)) * 180 / .pi
            crossing = (min(crossing.low, angle), max(crossing.high, angle))
            // Fingers and thumbs close on the holding hands only.
            #expect(a.curl > 0.5 && a.curl <= 1 && b.curl > 0.5 && b.curl <= 1, "\(label)")
            #expect(a.thumb > 0 && b.thumb > 0, "\(label)")
            #expect(t.leaderRight.curl == 0 && t.followerLeft.curl == 0, "hands on the back stay flat at \(label)")
            let height = (middleA.y + middleB.y) / 2 - fs.right.y
            heights = (min(heights.low, height), max(heights.high, height))
            let beyond = simd_dot(a.hand - ls.left, -lRight)
            out = min(out, beyond)
            if beyond < 0.2 { pulledIn += 1 }
            // R9 (a): P on his left of the line between the chest middles.
            let p = (middleA + middleB) / 2
            func flat(_ v: SIMD3<Double>) -> SIMD3<Double> { SIMD3(v.x, 0, v.z) }
            func chestMiddle(_ b: BodyPose, _ rig: HumanRig) -> SIMD3<Double> {
                (b.leftHip + b.rightHip) / 2 + HumanRetarget.forward(yaw: b.torsoYaw) * rig.chest.forward
            }
            let hisMiddle = chestMiddle(l, .leader), axis = flat(chestMiddle(f, .follower) - hisMiddle)
            let side = simd_dot(flat(p - hisMiddle), simd_normalize(simd_cross(SIMD3<Double>(0, 1, 0), axis)))
            if side < openSide.0 { openSide = (side, label) }
            #expect(side > 0, "joined hands not on the open side at \(label)")
            // R9 (b): no wrist or palm middle inside either chest.
            for q in [a.hand, b.hand, middleA, middleB] {
                for (body, rig) in [(l, HumanRig.leader), (f, .follower)] {
                    if let d = HumanRetarget.chestDepth(q, of: body, rig: rig), d < inChest.0 { inChest = (d, label) }
                }
            }
            // R9 (d): between his left shoulder and her right one, in the Argentine family.
            if !label.hasPrefix("ballroom.") {
                let line = flat(fs.right - ls.left)
                let t = simd_dot(flat(p - ls.left), line) / simd_length_squared(line)
                if t < between.low.0 { between.low = (t, label) }
                if t > between.high.0 { between.high = (t, label) }
            }
            // Standing in the embrace, nothing pulls the hold in.
            if label.hasPrefix("tango.lesson.embrace.close") {
                #expect(beyond > 0.2, "hold only \(beyond) m out at \(label)")
            }
        }
        print("EMBRACE joined hands pulled in below 0.2 m out in \(pulledIn) of \(couples().count) frames")
        print("EMBRACE joined hands at least \(out) m out beyond the leader's left shoulder, hands cross at "
            + "\(crossing.low) to \(crossing.high) degrees, palm middles at most \(apart) m apart")
        print("EMBRACE joined palms \(heights.low) to \(heights.high) m above the follower's right shoulder")
        print("EMBRACE joined hands R9: at least \(openSide.0) m to the open side (\(openSide.1)); shallowest "
            + "\(inChest.0) of a chest (\(inChest.1)); between the shoulders \(between.low.0) (\(between.low.1)) "
            + "to \(between.high.0) (\(between.high.1))")
        #expect(heights.low > 0 && heights.high < 0.22, "hold \(heights) m above her shoulder")
        #expect(crossing.low > 60 && crossing.high < 110, "hands cross at \(crossing)")
        #expect(inChest.0 >= 1, "joined hands inside a chest (\(inChest.0)) at \(inChest.1)")
        #expect(between.low.0 >= 0 && between.high.0 <= 1,
                "joined hands not between the shoulders: \(between.low) to \(between.high)")
    }

    /// The joined hands stay out of both chests whatever shoulders the hold is placed from (DG-178, R9: "never
    /// inside either chest"). From the skeleton's shoulders no bundled frame needs it (measured round 13:
    /// 0 of 1696 frames pushed), but the app hands the embrace its own shoulders (CoupleScene), so the guard
    /// in `HumanRetarget.joinedHands` is checked from the estimated shoulders, which put his left wrist 0.747
    /// deep in her chest ellipse in the sanguchito sandwich at beat 4.97 before it.
    @Test func joinedHandsStayOutOfTheChestsFromGivenShoulders() throws {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.sanguchito" })
        let seq = CouplePoseSolverTests.single(step)
        var pushed = 0, shallowest = (9.0, 0.0)
        for i in 0..<32 {
            let beat = seq.durationBeats * Double(i) / 31
            let l = fitted(solver.pose(sequence: seq, atBeat: beat, role: .leader), .leader)
            let f = fitted(solver.pose(sequence: seq, atBeat: beat, role: .follower), .follower)
            let hold = HumanRetarget.joinedHands(leader: l, follower: f, leaderRig: .leader, followerRig: .follower,
                                                 leaderShoulders: HumanRetarget.estimatedShoulders(l, rig: .leader),
                                                 followerShoulders: HumanRetarget.estimatedShoulders(f, rig: .follower))
            if hold.pushedOut > 1e-6 { pushed += 1 }
            let points = [hold.leader.hand, hold.follower.hand,
                          hold.leader.hand + (hold.leader.fingers ?? .zero) * HumanRig.leader.palm / 2,
                          hold.follower.hand + (hold.follower.fingers ?? .zero) * HumanRig.follower.palm / 2]
            for q in points {
                for (body, rig) in [(l, HumanRig.leader), (f, .follower)] {
                    if let d = HumanRetarget.chestDepth(q, of: body, rig: rig), d < shallowest.0 { shallowest = (d, beat) }
                }
            }
        }
        print("JOINED-CHEST from estimated shoulders: \(pushed) of 32 sanguchito frames pushed out, shallowest "
            + "\(shallowest.0) of a chest (beat \(shallowest.1))")
        #expect(pushed > 0, "no hold needed pushing, so this checks nothing")
        #expect(shallowest.0 >= 1 - 1e-6, "joined hands \(shallowest.0) deep in a chest at beat \(shallowest.1)")
    }

    /// The joined hands come in toward the shoulders only to keep an arm from straightening, and only as far
    /// as that needs (DG-116). In 187 of the 1600 frames of `couples()` (2026-12-04) the hold sits under
    /// 0.2 m out beyond the leader's left shoulder, against 0.28 (`holdOut`) at rest, with no test saying
    /// why. Every such frame must be one where the hold was pulled in; both wrists end within `holdReach` of
    /// their shoulders (about 1 mm allowed); and wherever it was pulled in, the arm that set the pull ends
    /// within about 1 cm of that reach, so the hold came no further in than the reach asked, unless it then
    /// had to stay between the shoulders (R9, `keptBetween`) or move out of a chest (DG-178, `pushedOut`),
    /// either of which may leave the arm shorter. The R9 reading in
    /// `joinedHandsMeetPalmToPalm` (open side, outside both chests) bounds how close it may come.
    @Test func joinedHandsComeInOnlyToKeepTheArmsInReach() {
        var pulled = 0, pushed = 0, kept = 0, under = 0, restLow = (1.0, ""), slack = (0.0, ""), over = (0.0, "")
        var unexplained: [String] = []
        for (label, lead, follow, _) in couples() {
            let l = fitted(lead, .leader), f = fitted(follow, .follower)
            let hold = HumanRetarget.joinedHands(leader: l, follower: f, leaderRig: .leader, followerRig: .follower)
            let ls = HumanRetarget.shoulders(l, rig: .leader), fs = HumanRetarget.shoulders(f, rig: .follower)
            let lRight = simd_cross(HumanRetarget.forward(yaw: l.torsoYaw), SIMD3(0, 1, 0))
            let beyond = simd_dot(hold.leader.hand - ls.left, -lRight)
            // Each wrist's distance from its shoulder, as a fraction of the reach the pull keeps it within.
            let his = simd_distance(hold.leader.hand, ls.left)
                / (HumanRetarget.holdReach * (HumanRig.leader.upperArm + HumanRig.leader.forearm))
            let hers = simd_distance(hold.follower.hand, fs.right)
                / (HumanRetarget.holdReach * (HumanRig.follower.upperArm + HumanRig.follower.forearm))
            let reach = max(his, hers)
            if reach - 1 > over.0 { over = (reach - 1, label) }
            if hold.pushedOut > 1e-6 { pushed += 1 }
            if hold.keptBetween > 1e-6 { kept += 1 }
            let moved = hold.pushedOut > 1e-6 || hold.keptBetween > 1e-6
            if hold.pulledIn > 1e-6 {
                pulled += 1
                if !moved, 1 - reach > slack.0 { slack = (1 - reach, label) }
            } else if beyond < restLow.0 {
                restLow = (beyond, label)
            }
            if beyond < 0.2 {
                under += 1
                if hold.pulledIn <= 1e-6 && !moved { unexplained.append("\(label) \(beyond) m out") }
            }
        }
        print("JOINED-PULL \(pulled) frames pulled in, \(pushed) pushed out of a chest, \(kept) kept between the shoulders, \(under) under 0.2 m out, \(unexplained.count) of them not "
              + "pulled; unpulled at least \(restLow.0) m out (\(restLow.1)); after a pull the reaching arm short by "
              + "at most \(slack.0) of its reach (\(slack.1)); over reach at most \(over.0) (\(over.1))")
        #expect(pulled > 50, "no pulled hold measured")
        let first = unexplained.first ?? ""
        #expect(unexplained.isEmpty, "hold under 0.2 m out, no arm out of reach: \(unexplained.count) frames, \(first)")
        // Each hold reach is about 0.44 m (0.9 of a 0.49 m arm), so 0.02 of it is about 9 mm, 0.002 about 1 mm.
        #expect(slack.0 < 0.02, "hold pulled in further than the reach asks at \(slack.1)")
        #expect(over.0 < 0.002, "an arm reaches past the hold at \(over.1)")
    }

    /// The fingers' curl and the thumb travel with the arm: a blend moves them in step, a mirrored couple
    /// keeps them on the same joined hands (now the leader's right and the follower's left), and in an
    /// embrace lesson they close as the arms rise, from the open hanging hand to the hold.
    @Test func curlBlendsMirrorsAndRisesWithTheArms() throws {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.lesson.embrace.close" })
        let seq = CouplePoseSolverTests.single(step)
        func targets(_ beat: Double) -> EmbraceTargets {
            HumanRetarget.embrace(sequence: seq, atBeat: beat,
                                  leader: fitted(solver.pose(sequence: seq, atBeat: beat, role: .leader), .leader),
                                  follower: fitted(solver.pose(sequence: seq, atBeat: beat, role: .follower), .follower))
        }
        let held = try #require(step.movements.first).endBeat
        let down = targets(0), half = targets(held / 2), hold = targets(held)
        for (label, arm) in [("leader", \EmbraceTargets.leaderLeft), ("follower", \EmbraceTargets.followerRight)] {
            #expect(down[keyPath: arm].curl == 0 && down[keyPath: arm].thumb == 0, "\(label) hand closed while hanging")
            #expect(hold[keyPath: arm].curl == HumanRetarget.holdCurl, "\(label)")
            #expect(half[keyPath: arm].curl > 0.2 * HumanRetarget.holdCurl
                && half[keyPath: arm].curl < 0.8 * HumanRetarget.holdCurl, "\(label) curl half way: \(half[keyPath: arm].curl)")
            #expect(half[keyPath: arm].thumb > 0 && half[keyPath: arm].thumb < hold[keyPath: arm].thumb, "\(label)")
        }
        #expect(hold.leaderLeft.thumb == HumanRetarget.holdLeaderThumb)
        #expect(hold.followerRight.thumb == HumanRetarget.holdFollowerThumb)
        let quarter = EmbraceTargets.blend(down, hold, 0.25)
        #expect(abs(quarter.leaderLeft.curl - 0.25 * HumanRetarget.holdCurl) < 1e-12)
        #expect(abs(quarter.followerRight.thumb - 0.25 * HumanRetarget.holdFollowerThumb) < 1e-12)
        let mirror = hold.mirrored
        #expect(mirror.leaderRight.curl == hold.leaderLeft.curl && mirror.leaderRight.thumb == hold.leaderLeft.thumb)
        #expect(mirror.followerLeft.curl == hold.followerRight.curl && mirror.followerLeft.thumb == hold.followerRight.thumb)
        #expect(mirror.leaderLeft.curl == 0 && mirror.followerRight.curl == 0)
    }

    /// `b` turned `degrees` about the vertical through its pelvis, torso and feet with it.
    static func turned(_ b: BodyPose, by degrees: Double) -> BodyPose {
        let a = degrees * .pi / 180, c = b.pelvis
        func r(_ p: SIMD3<Double>) -> SIMD3<Double> {
            let d = p - c
            return c + SIMD3(d.x * cos(a) + d.z * sin(a), d.y, -d.x * sin(a) + d.z * cos(a))
        }
        var out = b
        out.leftHip = r(b.leftHip); out.rightHip = r(b.rightHip); out.leftKnee = r(b.leftKnee)
        out.rightKnee = r(b.rightKnee); out.leftFoot = r(b.leftFoot); out.rightFoot = r(b.rightFoot)
        out.torsoYaw += degrees; out.leftFootYaw += degrees; out.rightFootYaw += degrees
        return out
    }

    /// DG-163 and DG-176: a back arm goes round the partner. The fixture turns each partner of the close
    /// embrace lesson's stance in place, 5 degrees at a time to 150 either way, as a promenade or a swivel
    /// turns her away; with the hold's own poles some of these put a forearm through the partner's chest
    /// (the fixture must find them, or it tests nothing). Wherever any pole, searched every 5 degrees round
    /// the line from shoulder to hand, keeps the elbow and forearm out of the chest (`backThrough`), `embrace`
    /// keeps the hand where the hold put it and its pole clears. Where none does, the hand slides round the
    /// back toward the arm's own shoulder, at most 60 degrees about the chest's middle, at the same height
    /// and distance from it and within reach, and clears.
    @Test func backArmsGoRoundThePartner() throws {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.lesson.embrace.close" })
        let seq = CouplePoseSolverTests.single(step)
        let l0 = fitted(solver.pose(sequence: seq, atBeat: 0, role: .leader), .leader)
        let f0 = fitted(solver.pose(sequence: seq, atBeat: 0, role: .follower), .follower)
        var heldInside = 0, slid = 0, inside: [String] = [], atReach: [String] = [], checked = 0
        for who in [Role.follower, .leader] {
            for degrees in Swift.stride(from: -150.0, through: 150, by: 5) {
                let l = who == .leader ? Self.turned(l0, by: degrees) : l0
                let f = who == .follower ? Self.turned(f0, by: degrees) : f0
                let ls = HumanRetarget.shoulders(l, rig: .leader), fs = HumanRetarget.shoulders(f, rig: .follower)
                let held = HumanRetarget.held(.close, leader: l, follower: f, leaderRig: .leader, followerRig: .follower,
                                              leaderShoulders: nil, followerShoulders: nil, style: nil)
                let t = HumanRetarget.embrace(.close, leader: l, follower: f)
                for (name, shoulder, rig, body, bodyRig, heldArm, arm) in [
                    ("leader right", ls.right, HumanRig.leader, f, HumanRig.follower, held.leaderRight, t.leaderRight),
                    ("follower left", fs.left, HumanRig.follower, l, HumanRig.leader, held.followerLeft, t.followerLeft)] {
                    let at = String(format: "%@ with the %@ turned %.0f", name, "\(who)", degrees)
                    func depth(_ hand: SIMD3<Double>, _ pole: SIMD3<Double>) -> Double {
                        let r = HumanRetarget.twoBone(root: shoulder, target: hand, upper: rig.upperArm,
                                                      lower: rig.forearm, pole: pole)
                        return (0...10).compactMap { HumanRetarget.chestDepth(r.joint + (r.end - r.joint) * (Double($0) / 10),
                                                                               of: body, rig: bodyRig) }.min() ?? 9
                    }
                    let axis = simd_normalize(heldArm.hand - shoulder)
                    let some = (0..<72).contains {
                        depth(heldArm.hand, simd_quatd(angle: Double($0) * .pi / 36, axis: axis).act(heldArm.pole)) >= HumanRetarget.backThrough
                    }
                    if depth(heldArm.hand, heldArm.pole) < 0.95 { heldInside += 1 }
                    if depth(arm.hand, arm.pole) < 0.95 {
                        let row = String(format: "%@: %.3f", at, depth(arm.hand, arm.pole))
                        // Slid round as far as the arm reaches, and still not out of the chest.
                        let stuck = simd_distance(arm.hand, heldArm.hand) > 1e-9
                        if stuck { atReach.append(row) } else { inside.append(row) }
                    }
                    if some {
                        #expect(simd_distance(arm.hand, heldArm.hand) < 1e-9, "\(at): a pole clears, yet the hand moved")
                    } else if simd_distance(arm.hand, heldArm.hand) > 1e-9 {
                        slid += 1
                        let c = Self.chestMiddle(body, bodyRig)
                        func flat(_ v: SIMD3<Double>) -> SIMD3<Double> { simd_normalize(SIMD3(v.x, 0, v.z)) }
                        let turnedBy = acos(min(1, simd_dot(flat(arm.hand - c), flat(heldArm.hand - c)))) * 180 / .pi
                        #expect(turnedBy <= 60.001, "\(at): the hand slid \(turnedBy) degrees")
                        #expect(simd_dot(flat(arm.hand - c), flat(shoulder - c)) > simd_dot(flat(heldArm.hand - c), flat(shoulder - c)),
                                "\(at): the hand slid away from the shoulder")
                        #expect(abs(simd_distance(SIMD2(arm.hand.x, arm.hand.z), SIMD2(c.x, c.z))
                                    - simd_distance(SIMD2(heldArm.hand.x, heldArm.hand.z), SIMD2(c.x, c.z))) < 1e-9
                                && abs(arm.hand.y - heldArm.hand.y) < 1e-9, "\(at): the hand left the back")
                        #expect(simd_distance(arm.hand, shoulder) <= max(0.97 * (rig.upperArm + rig.forearm),
                                                                         simd_distance(heldArm.hand, shoulder)) + 1e-9)
                    }
                    checked += 1
                }
            }
        }
        print("BACK-ARMS \(checked) arms: \(heldInside) through the partner on the hold's own poles and hands, "
              + "\(slid) hands slid round, \(inside.count) still through, \(atReach.count) slid as far as they reach and still through")
        #expect(heldInside >= 20, "the fixture puts too few forearms through the partner")
        #expect(slid >= 5, "the fixture has too few arms no pole clears")
        #expect(inside.isEmpty, "\(inside)")
        // Measured 2026-12-05: her left arm with the leader turned -50 to -70 in place. Her hand starts at the
        // end of her reach (onBack put it there) and slides 8.6 to 9.6 cm round his back toward her shoulder
        // before the next step would leave her reach, and her forearm is still 0.66 to 0.90 of his chest
        // ellipse. DEFER(DG-176).
        withKnownIssue("a hand slid as far round as the arm reaches still leaves the forearm in the partner, DG-176") {
            #expect(atReach.isEmpty, "\(atReach)")
        }
    }

    /// Nothing passes through the partner: the back arm's elbow and forearm stay outside the partner's
    /// torso, and the hand lies on the back, palm in, fingers toward the spine.
    @Test func backArmsWrapRoundThePartner() throws {
        var worst: [String: (Double, String)] = [:], inside: [String: Int] = [:], deep: [String] = []
        let all = couples()
        for (label, lead, follow, kind) in all {
            let l = fitted(lead, .leader), f = fitted(follow, .follower)
            // Ballroom figures in the ballroom hold, as the app draws them (DG-177).
            let style: Style? = label.hasPrefix("ballroom.") ? .ballroomTango : nil
            let t = HumanRetarget.embrace(kind, leader: l, follower: f, style: style)
            // In the open embrace and the ballroom hold the follower's left hand rests on his upper arm, not
            // his back.
            for (name, arm, shoulder, rig, body, bodyRig) in [
                ("leader right", t.leaderRight, HumanRetarget.shoulders(l, rig: .leader).right, HumanRig.leader, f, HumanRig.follower),
                ("follower left", t.followerLeft, HumanRetarget.shoulders(f, rig: .follower).left, HumanRig.follower, l, HumanRig.leader)]
                where !((kind == .open || style != nil) && name == "follower left") {
                let r = HumanRetarget.twoBone(root: shoulder, target: arm.hand, upper: rig.upperArm, lower: rig.forearm,
                                              pole: arm.pole)
                // Inside means within the partner's chest ellipse (`HumanRig.chest`) at chest height.
                let fwd = HumanRetarget.forward(yaw: body.torsoYaw)
                let centre = (body.leftHip + body.rightHip) / 2
                for k in 0...10 {
                    let p = r.joint + (r.end - r.joint) * (Double(k) / 10)
                    guard let depth = HumanRetarget.chestDepth(p, of: body, rig: bodyRig) else { continue }
                    if depth < (worst[name]?.0 ?? 9) { worst[name] = (depth, "\(label) point \(k) height \(p.y - centre.y - bodyRig.shoulderHeight)") }
                    if depth < 0.95 {
                        inside[name, default: 0] += 1
                        if depth < 0.9 { deep.append(String(format: "%@ %@ %.3f", name, label, depth)) }
                        break
                    }
                }
                let palm = try #require(arm.palm), fingers = try #require(arm.fingers)
                #expect(simd_dot(palm, centre - arm.hand) > 0 || simd_dot(palm, -fwd) < 0, "palm faces out at \(label)")
                #expect(abs(simd_dot(palm, fingers)) < 1e-9)
            }
        }
        for (name, w) in worst.sorted(by: { $0.key < $1.key }) {
            print("EMBRACE \(name) forearm: closest \(String(format: "%.3f", w.0)) of the chest ellipse at \(w.1); inside in \(inside[name] ?? 0) of \(all.count)")
        }
        #expect(deep.isEmpty, "\(deep.prefix(10))")
        #expect(inside.isEmpty, "a forearm passes through the partner")
    }

    /// The leader's right hand rests on the follower's back and the follower's left on the leader's: never
    /// in front of the partner's chest, and on the shoulder blade itself in most frames, sliding round
    /// toward the side only when the partner travels out of reach. Past the side seam, still out of reach,
    /// the hand comes off her side toward his shoulder (DG-28): never more than 3.5 cm forward of her back's
    /// middle plane, and only in the frames where the slide alone falls short.
    @Test func handsRestOnThePartnersBack() {
        var onBlade = 0, total = 0, given = 0
        for (label, lead, follow, kind) in couples() {
            let l = fitted(lead, .leader), f = fitted(follow, .follower)
            let t = HumanRetarget.embrace(kind, leader: l, follower: f)
            let fChest = Self.chestMiddle(f, .follower), lChest = Self.chestMiddle(l, .leader)
            // Measured in each partner's upright frame: a leaning back still has the hand on it (DG-44).
            let behindFollower = simd_dot(Self.unleaned(t.leaderRight.hand, f, .follower) - fChest, HumanRetarget.forward(yaw: f.torsoYaw))
            let behindLeader = simd_dot(Self.unleaned(t.followerLeft.hand, l, .leader) - lChest, HumanRetarget.forward(yaw: l.torsoYaw))
            #expect(behindFollower < 0.035, "leader's hand in front of the follower at \(label)")
            if behindFollower > 1e-6 { given += 1 }
            onBlade += behindFollower < -0.05 ? 1 : 0
            total += 1
            // In the open embrace the follower's left hand is on his upper arm (its own test).
            guard kind != .open else { continue }
            #expect(behindLeader < 0.035, "follower's hand in front of the leader at \(label)")
            if behindLeader > 1e-6 { given += 1 }
            onBlade += behindLeader < -0.05 ? 1 : 0
            total += 1
        }
        print("EMBRACE hands on the blade in \(onBlade) of \(total), off the side toward the shoulder in \(given)")
        #expect(Double(onBlade) >= 0.9 * Double(total))
        #expect(given * 50 < total, "the hand leaves the back in \(given) of \(total) frames")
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

    // MARK: Torso lean (DG-44)

    /// The open embrace lesson with the follower moved back until the bodies stand `leaningApart` apart,
    /// beyond `Embrace.leanFull`: since round 14 no bundled step stands that far apart (T14, the open
    /// lesson stands upright in the band), so the lean's own tests use this synthetic couple.
    static let leaningApart = 0.53
    static func leaningCouple() throws -> PracticeSequence {
        var step = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.lesson.embrace.open" })
        func weighted(_ p: DancerPose) -> SIMD2<Double> { p.weight == .left ? p.left.pos : p.right.pos }
        let along = weighted(step.start.follower) - weighted(step.start.leader)
        let move = simd_normalize(along) * (leaningApart - simd_length(along))
        func moved(_ p: DancerPose) -> DancerPose {
            var q = p
            q.left.pos += move
            q.right.pos += move
            return q
        }
        step.start.follower = moved(step.start.follower)
        for i in step.movements.indices { step.movements[i].follower = moved(step.movements[i].follower) }
        return CouplePoseSolverTests.single(step)
    }

    /// A couple in open embrace standing beyond the sourced band, `leaningApart` apart body to body, leans
    /// the full open lean in every frame, and every hand still reaches its target.
    @Test func leaningCoupleLeansAndReachesBeyondTheBand() throws {
        let seq = try Self.leaningCouple()
        var nearest = 9.0, worst = 0.0
        for i in 0..<32 {
            let beat = seq.durationBeats * Double(i) / 31
            let l = solver.pose(sequence: seq, atBeat: beat, role: .leader)
            let f = solver.pose(sequence: seq, atBeat: beat, role: .follower)
            #expect(abs(l.torsoLean - Embrace.openLean) < 1e-9 && abs(f.torsoLean - Embrace.openLean) < 1e-9,
                    "lean \(l.torsoLean), \(f.torsoLean) at beat \(beat)")
            nearest = min(nearest, simd_distance(SIMD2(l.pelvis.x, l.pelvis.z), SIMD2(f.pelvis.x, f.pelvis.z)))
            for (arm, miss) in reach(l, f, .open) {
                worst = max(worst, miss)
                #expect(miss < 1e-3, "\(arm) misses by \(miss) m at beat \(beat)")
            }
        }
        print("LEAN leaning couple: pelvises at least \(String(format: "%.3f", nearest)) m apart, worst hand miss \(String(format: "%.4f", worst)) m")
        #expect(nearest >= 0.50)
    }

    /// Every bundled step stands upright. Close and V have no lean, and the open figures and the open
    /// lesson stand at most the sourced band apart: at the close distance a lean would bring the chests
    /// closer than the close embrace itself, and at the open embrace gap each partner is over their own
    /// axis (round 14 ruling T14, `Embrace.leanRoom`). Until round 14 the open lesson leaned 10 deg at
    /// 0.52 m apart; it is left out here until it moves into the band (content-r14, DG-179), and that commit
    /// takes it off `leaningLesson`.
    static let leaningLesson: Set<String> = ["tango.lesson.embrace.open"]
    @Test func everyStepStandsUpright() {
        var checked = 0, openArms = 0
        for step in CouplePoseSolverTests.library where !Self.leaningLesson.contains(step.id) {
            let seq = CouplePoseSolverTests.single(step)
            for i in 0..<64 {
                let beat = seq.durationBeats * Double(i) / 63
                for role in Role.allCases {
                    let b = solver.pose(sequence: seq, atBeat: beat, role: role)
                    #expect(b.torsoLean == 0, "\(step.id) \(role) leans \(b.torsoLean) at beat \(beat)")
                    checked += 1
                }
            }
            openArms += step.embrace == .open ? 1 : 0
        }
        #expect(openArms >= 3, "the open figures should be among the steps checked")
        #expect(checked > 2000)
    }

    /// The lean has room only as the bodies stand apart: none at the close distance or anywhere in the
    /// sourced open embrace band (chest gap up to 0.15 m, 0.503 m apart, T14), all of it at the open lesson's
    /// 0.52 m, and no jump between. The ramp is 17 mm, so the eased room rises at most 0.088 a millimetre;
    /// a switch would jump by 1. (Until round 14 the ramp was 30 mm, bound 0.05.)
    @Test func leanRoomGrowsSmoothlyWithDistance() {
        #expect(Embrace.leanRoom(apart: 0.35) == 0)
        #expect(Embrace.leanRoom(apart: 0.35 + 0.15) == 0)
        #expect(Embrace.leanRoom(apart: Embrace.leanFrom) == 0)
        #expect(Embrace.leanRoom(apart: Embrace.leanFull) == 1)
        #expect(Embrace.leanRoom(apart: 0.52) == 1)
        var last = 0.0, d = 0.40
        while d < 0.55 {
            let r = Embrace.leanRoom(apart: d)
            #expect(r >= last && r - last < 0.1, "room jumps from \(last) to \(r) at \(d) m")
            last = r
            d += 0.001
        }
    }

    /// Across a change of embrace the lean blends the way the arms do: the earlier embrace's lean, then the
    /// later one's, with no jump at the boundary.
    @Test func leanBlendsAcrossAnEmbraceChange() throws {
        let walk = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.walk" })
        let ochos = try #require(CouplePoseSolverTests.library.first { $0.id == "tango.ochos.forward" })
        let seq = PracticeSequence(style: .tango, placed: [
            PlacedStep(step: walk, startBeat: 0, offset: .zero),
            PlacedStep(step: ochos, startBeat: walk.durationBeats,
                       offset: SequenceGenerator.centre(walk.end) - SequenceGenerator.centre(ochos.start))],
            durationBeats: walk.durationBeats + ochos.durationBeats)
        let b = walk.durationBeats
        #expect(seq.torsoLean(atBeat: b - 1) == 0)
        #expect(abs(seq.torsoLean(atBeat: b + 1) - Embrace.openLean) < 1e-9)
        #expect(abs(seq.torsoLean(atBeat: b - 0.25) - 0.25 * Embrace.openLean) < 1e-9)
        var beat = b - 1, worst = 0.0
        while beat < b + 1 {
            worst = max(worst, abs(seq.torsoLean(atBeat: beat + 0.01) - seq.torsoLean(atBeat: beat)))
            beat += 0.01
        }
        #expect(worst < 0.2, "the lean jumps \(worst) degrees in 0.01 beat")
    }

    /// A leaning pose carries its shoulders toward the partner: the skeleton turns its spine from spine_01 up
    /// by the lean (`HumanRetarget.solve`), so the shoulders come forward by the rise from spine_01 to the
    /// shoulder times the sine of the lean.
    ///
    /// Until DG-175 this read the estimated shoulders, which pivot about a point straight below them and so
    /// came down as they leaned (`a.left.y < u.left.y`). The skeleton's shoulder joints sit about 4 cm
    /// behind the spine, and turning that offset forward lifts them as much as the lean lowers them, so
    /// the height now only has to stay within 1 cm.
    @Test func leanCarriesTheShouldersForward() throws {
        let f = fitted(solver.pose(sequence: try Self.leaningCouple(), atBeat: 5, role: .follower), .follower)
        var upright = f
        upright.torsoLean = 0
        let fwd = HumanRetarget.forward(yaw: f.torsoYaw)
        let a = HumanRetarget.shoulders(f, rig: .follower), u = HumanRetarget.shoulders(upright, rig: .follower)
        let spine = try #require(HumanRig.follower.spine)
        let rise = spine.middle.y + spine.chest.y + spine.leftShoulder.y
        let lean = f.torsoLean * .pi / 180
        let forward = simd_dot(a.left - u.left, fwd)
        print("LEAN \(f.torsoLean) deg: shoulder \(forward) m forward (rise \(rise) m gives \(rise * sin(lean))), "
            + "\(a.left.y - u.left.y) m up")
        #expect(f.torsoLean > 5)
        #expect(abs(forward - rise * sin(lean)) < 0.01, "shoulder \(forward) m forward for the lean")
        #expect(abs(a.left.y - u.left.y) < 0.01, "shoulder moves \(a.left.y - u.left.y) m up as it leans")
    }

    /// The lean never jumps in time: across every bundled step and the leaning couple, each dancer's lean
    /// changes at most 0.2 deg in 0.01 beat, the bound `leanBlendsAcrossAnEmbraceChange` holds at a change
    /// of embrace. With the lean starting at 0.47 m apart, inside the open band, the opened figures switched
    /// it on and off at up to 0.31 deg per 0.01 beat (sacada, content-r14's patch, agent-notes/body-r14.md).
    @Test func leanIsContinuousInEveryStep() throws {
        var worst = (0.0, "")
        let steps = CouplePoseSolverTests.library.map { (CouplePoseSolverTests.single($0), $0.id) }
            + [(try Self.leaningCouple(), "leaning couple")]
        for (seq, id) in steps {
            for role in Role.allCases {
                var beat = 0.0, last = solver.pose(sequence: seq, atBeat: 0, role: role).torsoLean
                while beat < seq.durationBeats {
                    beat += 0.01
                    let lean = solver.pose(sequence: seq, atBeat: beat, role: role).torsoLean
                    if abs(lean - last) > worst.0 { worst = (abs(lean - last), "\(id) \(role) beat \(beat)") }
                    last = lean
                }
            }
        }
        print("LEAN continuity: worst \(worst.0) deg in 0.01 beat at \(worst.1)")
        #expect(worst.0 <= 0.2, "the lean jumps \(worst.0) deg in 0.01 beat at \(worst.1)")
    }
}
