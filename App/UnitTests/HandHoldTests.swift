import Foundation
import RealityKit
import simd
import Testing
import DanceGuruKit
@testable import DanceGuru

/// The joined hands on the loaded skeletons: the leader's left holds the follower's right (DG-64).
@MainActor
struct HandHoldTests {
    let solver = CouplePoseSolver()
    static let fingers = ["index", "middle", "ring", "pinky"]

    /// Measurements also go to a file beside the renders, so a run can be read without the whole log.
    func note(_ line: String) {
        print("HAND-HOLD \(line)")
        let url = FigureRenderTests.folder.appendingPathComponent("hands-log.txt")
        try? FileManager.default.createDirectory(at: FigureRenderTests.folder, withIntermediateDirectories: true)
        let old = Self.started ? ((try? String(contentsOf: url, encoding: .utf8)) ?? "") : ""
        Self.started = true
        try? (old + line + "\n").write(to: url, atomically: true, encoding: .utf8)
    }

    /// The first note of a run starts the file afresh.
    static var started = false

    struct Couple {
        var lead: HumanFigure, follow: HumanFigure
        var l: BodyPose, f: BodyPose
        var arms: EmbraceTargets
    }

    /// The close embrace lesson at `fraction` of the way through its first movement, where the arms rise
    /// into the hold (1 is the hold).
    func couple(raised fraction: Double = 1, mirrored: Bool = false) async throws -> Couple {
        let lead = try #require(await HumanFigure.load(role: .leader, highlighted: true))
        let follow = try #require(await HumanFigure.load(role: .follower, highlighted: false))
        let step = try #require(StepCatalog.library.first { $0.id == "tango.lesson.embrace.close" })
        let sequence = PracticeSequence.single(step)
        let beat = fraction * (try #require(step.movements.first).endBeat)
        var l = HumanRetarget.refit(solver.pose(sequence: sequence, atBeat: beat, role: .leader), to: lead.rig,
                                    solverAnkleHeight: solver.dimensions.ankleHeight)
        var f = HumanRetarget.refit(solver.pose(sequence: sequence, atBeat: beat, role: .follower), to: follow.rig,
                                    solverAnkleHeight: solver.dimensions.ankleHeight)
        var arms = HumanRetarget.embrace(sequence: sequence, atBeat: beat, leader: l, follower: f,
                                         leaderRig: lead.rig, followerRig: follow.rig)
        if mirrored {
            l = HumanRetarget.mirrored(l)
            f = HumanRetarget.mirrored(f)
            arms = arms.mirrored
        }
        return Couple(lead: lead, follow: follow, l: l, f: f, arms: arms)
    }

    func pose(_ c: Couple, open: Bool = false) {
        var arms = c.arms
        if open {
            for arm in [\EmbraceTargets.leaderLeft, \.leaderRight, \.followerLeft, \.followerRight] {
                arms[keyPath: arm].curl = 0
                arms[keyPath: arm].thumb = 0
            }
        }
        c.lead.apply(c.l, left: arms.leaderLeft, right: arms.leaderRight)
        c.follow.apply(c.f, left: arms.followerLeft, right: arms.followerRight)
    }

    func joint(_ figure: HumanFigure, _ name: String) throws -> SIMD3<Double> {
        SIMD3<Double>(try #require(figure.position(of: name), "\(figure.role) has no joint \(name)"))
    }

    /// The middle of the palm: half way from the wrist to the middle finger's knuckle.
    func palm(_ figure: HumanFigure, _ side: String) throws -> SIMD3<Double> {
        (try joint(figure, "hand_\(side)") + joint(figure, "middle_01_\(side)")) / 2
    }

    /// The package places one hand in the other by the palm's length, so the files must agree with it.
    @Test(arguments: [Role.leader, .follower])
    func bundledPalmMatchesThePackage(role: Role) async throws {
        let figure = try #require(await HumanFigure.load(role: role, highlighted: false))
        #expect(abs(figure.rig.palm - HumanRig.for(role).palm) < 0.001,
                "\(role) palm: file \(figure.rig.palm), package \(HumanRig.for(role).palm)")
    }

    /// In the close embrace each hand holds the other: every fingertip of the leader's left hand ends
    /// behind the follower's right hand (on the far side of her palm from his own), close to it, and
    /// nearer his own palm than with the hand open; the same for her fingers round his hand; and the two
    /// palms' middles are about 2 cm apart. Each thumb closes in toward its palm. Mirrored, the same hands
    /// are his right and her left.
    @Test(arguments: [false, true])
    func joinedHandsWrapRoundEachOther(mirrored: Bool) async throws {
        let c = try await couple(mirrored: mirrored)
        let his = mirrored ? "r" : "l", hers = mirrored ? "l" : "r"
        let hisArm = mirrored ? c.arms.leaderRight : c.arms.leaderLeft
        let herArm = mirrored ? c.arms.followerLeft : c.arms.followerRight
        func tips(_ figure: HumanFigure, _ side: String) throws -> [SIMD3<Double>] {
            try Self.fingers.map { try joint(figure, "\($0)_04_leaf_\(side)") }
        }
        pose(c, open: true)
        let openHis = try tips(c.lead, his), openHers = try tips(c.follow, hers)
        let openThumbs = [try simd_distance(joint(c.lead, "thumb_04_leaf_\(his)"), palm(c.lead, his)),
                          try simd_distance(joint(c.follow, "thumb_04_leaf_\(hers)"), palm(c.follow, hers))]
        pose(c)
        let hisPalm = try palm(c.lead, his), herPalm = try palm(c.follow, hers)
        let apart = simd_distance(hisPalm, herPalm)
        note("mirrored \(mirrored): palm middles \(apart) m apart")
        #expect(apart < 0.03, "the palms are \(apart) m apart")
        for (who, figure, side, own, open, other, otherFaces) in [
            ("leader", c.lead, his, hisPalm, openHis, herPalm, try #require(herArm.palm)),
            ("follower", c.follow, hers, herPalm, openHers, hisPalm, try #require(hisArm.palm))] {
            for (i, tip) in try tips(figure, side).enumerated() {
                let finger = Self.fingers[i]
                // How far the tip is behind the partner's hand: against the way the partner's palm faces.
                let behind = -simd_dot(tip - other, otherFaces)
                let near = simd_distance(tip, other), closed = simd_distance(tip, own), was = simd_distance(open[i], own)
                note("mirrored \(mirrored) \(who) \(finger): \(behind) m behind the partner's palm, \(near) m from its middle, "
                    + "\(closed) m from own palm (open \(was))")
                #expect(behind > 0.005, "\(who) \(finger) tip is not round the partner's hand: \(behind) m behind it")
                #expect(near < 0.1, "\(who) \(finger) tip is \(near) m from the partner's hand")
                #expect(closed < was - 0.02, "\(who) \(finger) is not curled: \(closed) m from the palm, open \(was)")
            }
            // The thumb closes too: its tip comes in toward the palm.
            let thumb = simd_distance(try joint(figure, "thumb_04_leaf_\(side)"), own)
            let thumbWas = openThumbs[who == "leader" ? 0 : 1]
            note("mirrored \(mirrored) \(who) thumb tip \(thumb) m from own palm (open \(thumbWas))")
            #expect(thumb < thumbWas - 0.01, "\(who) thumb is not closed: \(thumb) m from the palm, open \(thumbWas)")
        }
    }

    /// The hands on the partner's back stay as the model was built: no curl reaches a hand that holds
    /// nothing, so each fingertip is as far from its wrist as in the bind pose. Invariant: only the joined
    /// hands carry a curl (`HumanRetarget.joinedHands`).
    @Test func handsOnTheBackStayOpen() async throws {
        let c = try await couple()
        pose(c)
        for (figure, side) in [(c.lead, "r"), (c.follow, "l")] {
            for finger in Self.fingers + ["thumb"] {
                let tip = "\(finger)_04_leaf_\(side)", wrist = "hand_\(side)"
                let built = simd_distance(try #require(figure.restPosition(of: tip)), try #require(figure.restPosition(of: wrist)))
                let posed = simd_distance(try joint(figure, tip), try joint(figure, wrist))
                #expect(abs(Double(built) - posed) < 1e-4, "\(figure.role) \(tip): \(posed) m from the wrist, built \(built)")
            }
        }
    }

    /// In the lesson the fingers close as the arms rise: open while the arms hang, partway half way up.
    @Test func fingersCloseAsTheArmsRise() async throws {
        var reach: [Double] = []
        for fraction in [0.0, 0.5, 1.0] {
            let c = try await couple(raised: fraction)
            pose(c)
            reach.append(simd_distance(try joint(c.lead, "middle_04_leaf_l"), try palm(c.lead, "l")))
        }
        let c = try await couple(raised: 0)
        pose(c, open: true)
        let open = simd_distance(try joint(c.lead, "middle_04_leaf_l"), try palm(c.lead, "l"))
        note("leader middle fingertip to palm: hanging \(reach[0]), half way \(reach[1]), hold \(reach[2]), open \(open)")
        #expect(abs(reach[0] - open) < 1e-5, "the hanging hand is curled")
        #expect(reach[1] < reach[0] - 0.005 && reach[1] > reach[2] + 0.005, "the curl does not rise with the arms: \(reach)")
    }

    /// The hold leaves both elbows bent and below the hands, and sits clear of her chest.
    @Test func holdKeepsTheElbowsDownAndBent() async throws {
        let c = try await couple()
        pose(c)
        for (who, figure, side) in [("leader", c.lead, "l"), ("follower", c.follow, "r")] {
            let shoulder = try joint(figure, "upperarm_\(side)"), elbow = try joint(figure, "lowerarm_\(side)")
            let wrist = try joint(figure, "hand_\(side)")
            let bend = acos(simd_dot(simd_normalize(shoulder - elbow), simd_normalize(wrist - elbow))) * 180 / .pi
            note("\(who): elbow angle \(bend) degrees, elbow \(wrist.y - elbow.y) m below the wrist, wrist at \(wrist.y) m, "
                + "shoulder at \(shoulder.y) m")
            #expect(bend > 70 && bend < 150, "\(who)'s elbow is cramped or nearly straight: \(bend) degrees")
            #expect(elbow.y < wrist.y - 0.05, "\(who)'s elbow is not below the hand")
        }
        let chest = (try joint(c.follow, "upperarm_l") + joint(c.follow, "upperarm_r")) / 2
        let hold = try palm(c.follow, "r")
        let flat = simd_length(SIMD2(hold.x - chest.x, hold.z - chest.z))
        note("hold \(flat) m from the middle of her chest over the floor, \(hold.y - chest.y) m above her shoulders")
        #expect(flat > 0.3, "the hold sits \(flat) m from the middle of her chest")
    }

    /// The hand targets are taken from the grounded bodies (DG-142). Grounding raises the hips and pelvis
    /// where ballroom heel room lets a foot rise onto its ball (DG-117), and the shoulders rise with them, so
    /// the hands must rise too. Found on a generated ballroom sequence (advanced, 4 phrases, seed 7, the
    /// sequence `ballroomGroundingNeverJumps` measures): the beat with the largest pelvis raise, which must
    /// be over 2 cm or the check would compare two equal poses. There every hand target the scene uses must
    /// be the embrace of the poses it draws, and some hand must sit higher than its target taken before
    /// grounding.
    @Test func handTargetsFollowTheGroundedBodies() throws {
        let sequence = try SequenceGenerator.generate(
            SequenceRequest(style: .ballroomTango, level: .advanced, phrases: 4, seed: 7), library: StepCatalog.library)
        let ankle = solver.dimensions.ankleHeight
        let leadRig = HumanRig.for(.leader), followRig = HumanRig.for(.follower)
        func posed(_ beat: Double) -> (raise: Double, fitted: (BodyPose, BodyPose),
                                       scene: (lead: BodyPose, leadDetail: PoseDetail, follow: BodyPose,
                                               followDetail: PoseDetail, arms: EmbraceTargets)) {
            let l = solver.pose(sequence: sequence, atBeat: beat, role: .leader)
            let f = solver.pose(sequence: sequence, atBeat: beat, role: .follower)
            let scene = CoupleScene.human(
                sequence: sequence, atBeat: beat, l, PoseDetail.at(sequence: sequence, atBeat: beat, role: .leader),
                rig: leadRig, f, PoseDetail.at(sequence: sequence, atBeat: beat, role: .follower), rig: followRig,
                solverAnkleHeight: ankle)
            let fl = HumanRetarget.refit(l, to: leadRig, solverAnkleHeight: ankle)
            let ff = HumanRetarget.refit(f, to: followRig, solverAnkleHeight: ankle)
            let raise = max(scene.lead.pelvis.y - fl.pelvis.y, scene.follow.pelvis.y - ff.pelvis.y)
            return (raise, (fl, ff), scene)
        }
        var best = (raise: 0.0, beat: 0.0), beat = 0.0
        while beat <= sequence.durationBeats {
            let r = posed(beat).raise
            if r > best.raise { best = (r, beat) }
            beat += 0.05
        }
        note("largest pelvis raise \(best.raise) m at beat \(best.beat)")
        #expect(best.raise > 0.02, "no frame raises the pelvis: \(best.raise) m")
        let p = posed(best.beat)
        let expected = HumanRetarget.embrace(sequence: sequence, atBeat: best.beat, leader: p.scene.lead,
                                             follower: p.scene.follow, leaderRig: leadRig, followerRig: followRig)
        for (name, arm) in [("leader left", \EmbraceTargets.leaderLeft), ("leader right", \.leaderRight),
                            ("follower left", \.followerLeft), ("follower right", \.followerRight)] {
            let off = simd_distance(p.scene.arms[keyPath: arm].hand, expected[keyPath: arm].hand)
            #expect(off < 1e-9, "\(name) hand target is \(off) m from the grounded body's hold")
        }
        let before = HumanRetarget.embrace(sequence: sequence, atBeat: best.beat, leader: p.fitted.0,
                                           follower: p.fitted.1, leaderRig: leadRig, followerRig: followRig)
        let rise = [\EmbraceTargets.leaderLeft, \.leaderRight, \.followerLeft, \.followerRight]
            .map { p.scene.arms[keyPath: $0].hand.y - before[keyPath: $0].hand.y }.max() ?? 0
        note("the hand targets rise up to \(rise) m with grounding")
        #expect(rise > 0.005, "no hand rises with the body: \(rise) m")
    }

    /// The joined hands in the close embrace, close up from four sides (DG-64). Saved for a person to look
    /// at: the leader's left hand holding the follower's right.
    @Test(arguments: [(SIMD3<Float>(-0.45, 0.05, 0.1), "open-side"), (SIMD3<Float>(0.1, 0.1, 0.45), "behind-leader"),
                      (SIMD3<Float>(-0.1, 0.1, -0.45), "behind-follower"), (SIMD3<Float>(-0.25, 0.4, 0.05), "above")])
    func renderJoinedHands(offset: SIMD3<Float>, name: String) async throws {
        let scene = await CoupleScene.make(me: .leader, human: true)
        let lead = try #require(scene.leader as? HumanFigure), follow = try #require(scene.follower as? HumanFigure)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.lesson.embrace.close" })
        let held = try #require(step.movements.first).endBeat
        scene.update(sequence: .single(step), beat: held, me: .leader, camera: .orbit, orbitDegrees: 0, showMarks: false)
        let a = try #require(lead.position(of: "middle_01_l")), b = try #require(follow.position(of: "middle_01_r"))
        let centre = (a + b) / 2
        scene.camera.look(at: centre, from: centre + offset, relativeTo: nil)
        let renders = FigureRenderTests()
        let image = try renders.render(scene, size: 768)
        try renders.save(image, "hands-\(name)")
        #expect(renders.colours(image) > 20, "the hands are in the picture")
    }
}
