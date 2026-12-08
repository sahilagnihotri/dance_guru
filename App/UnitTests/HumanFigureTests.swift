import Foundation
import RealityKit
import simd
import Testing
import DanceGuruKit
@testable import DanceGuru

/// The rigged human figures: the bundled files, and the pose they take from the solver.
@MainActor
struct HumanFigureTests {
    let solver = CouplePoseSolver()

    func figure(_ role: Role) async throws -> HumanFigure {
        try #require(await HumanFigure.load(role: role, highlighted: role == .leader), "\(role) model not bundled")
    }

    /// The package tests run on `HumanRig.leader` and `.follower`; the files the app ships must match them.
    @Test(arguments: [Role.leader, .follower])
    func bundledRigMatchesThePackage(role: Role) async throws {
        let rig = try await figure(role).rig, expected = HumanRig.for(role)
        for (name, got, want) in [("thigh", rig.thigh, expected.thigh), ("shin", rig.shin, expected.shin),
                                  ("hip half width", rig.hipHalfWidth, expected.hipHalfWidth),
                                  ("ankle height", rig.ankleHeight, expected.ankleHeight),
                                  ("shoulder height", rig.shoulderHeight, expected.shoulderHeight),
                                  ("shoulder half width", rig.shoulderHalfWidth, expected.shoulderHalfWidth),
                                  ("upper arm", rig.upperArm, expected.upperArm), ("forearm", rig.forearm, expected.forearm),
                                  ("lean pivot", rig.leanPivot, expected.leanPivot)] {
            #expect(abs(got - want) < 0.001, "\(role) \(name): file \(got), package \(want)")
        }
    }

    /// The build merges a hairstyle onto each character's own skin, so the hair follows the head bone.
    /// RealityKit folds every mesh bound to the skeleton into the one skinned ModelEntity, so the hair is a
    /// mesh model inside it, named by the build.
    @Test(arguments: [Role.leader, .follower])
    func bundledModelHasSkinnedHair(role: Role) async throws {
        let ids = (try await figure(role).model.model?.mesh.contents.models.map(\.id)) ?? []
        #expect(ids.filter { $0.contains("Hair_") }.count == 1, "\(role) mesh models: \(ids)")
    }

    func degrees(_ a: SIMD3<Float>, _ b: SIMD3<Double>) -> Double {
        let u = simd_normalize(SIMD3<Double>(Double(a.x), 0, Double(a.z))), v = simd_normalize(SIMD3(b.x, 0, b.z))
        return acos(min(1, max(-1, simd_dot(u, v)))) * 180 / .pi
    }

    /// Forward kinematics of the posed skeleton: hips, knees and ankles land on the fitted pose, each foot
    /// points along its yaw, and the hands reach their embrace targets. Every step, 8 beats, both roles,
    /// plain and mirrored, with each step's own embrace (open steps get the open arms).
    @Test(arguments: [false, true])
    func skeletonLandsOnThePose(mirrored: Bool) async throws {
        let lead = try await figure(.leader), follow = try await figure(.follower)
        var checked = 0, worst = 0.0
        for step in StepCatalog.library {
            let sequence = PracticeSequence.single(step)
            for i in 0..<8 {
                let beat = sequence.durationBeats * Double(i) / 7
                var l = HumanRetarget.refit(solver.pose(sequence: sequence, atBeat: beat, role: .leader), to: lead.rig,
                                            solverAnkleHeight: solver.dimensions.ankleHeight)
                var f = HumanRetarget.refit(solver.pose(sequence: sequence, atBeat: beat, role: .follower), to: follow.rig,
                                            solverAnkleHeight: solver.dimensions.ankleHeight)
                var arms = HumanRetarget.embrace(sequence: sequence, atBeat: beat, leader: l, follower: f,
                                                 leaderRig: lead.rig, followerRig: follow.rig,
                                                 leaderShoulders: lead.shoulders(for: l),
                                                 followerShoulders: follow.shoulders(for: f))
                if mirrored {
                    l = HumanRetarget.mirrored(l)
                    f = HumanRetarget.mirrored(f)
                    arms = arms.mirrored
                }
                lead.apply(l, left: arms.leaderLeft, right: arms.leaderRight)
                follow.apply(f, left: arms.followerLeft, right: arms.followerRight)
                for (figure, b, left, right) in [(lead, l, arms.leaderLeft, arms.leaderRight),
                                                 (follow, f, arms.followerLeft, arms.followerRight)] {
                    let at = "\(figure.role) \(step.id) beat \(beat) mirrored \(mirrored)"
                    func joint(_ n: String) throws -> SIMD3<Float> { try #require(figure.position(of: n)) }
                    for (name, want) in [("thigh_l", b.leftHip), ("thigh_r", b.rightHip), ("calf_l", b.leftKnee),
                                         ("calf_r", b.rightKnee), ("foot_l", b.leftFoot), ("foot_r", b.rightFoot)] {
                        let miss = simd_distance(SIMD3<Double>(try joint(name)), want)
                        #expect(miss < 0.01, "\(name) off by \(miss) m at \(at)")
                    }
                    #expect(degrees(try joint("ball_l") - joint("foot_l"), HumanRetarget.forward(yaw: b.leftFootYaw)) < 3,
                            "left foot points the wrong way at \(at)")
                    #expect(degrees(try joint("ball_r") - joint("foot_r"), HumanRetarget.forward(yaw: b.rightFootYaw)) < 3,
                            "right foot points the wrong way at \(at)")
                    // Each hand reaches its target to within 1 cm: the embrace reaches from the skeleton's own
                    // shoulders (DG-28), so no arm is left straight and short of its target.
                    for (side, target) in [("l", left), ("r", right)] {
                        let miss = simd_distance(SIMD3<Double>(try joint("hand_\(side)")), target.hand)
                        worst = max(worst, miss)
                        #expect(miss < 0.01, "hand_\(side) misses its target by \(miss) m at \(at)")
                    }
                    checked += 1
                }
            }
        }
        #expect(checked >= 20 * 8 * 2)
        print("SKELETON-HANDS mirrored \(mirrored): worst hand miss \(worst) m over \(checked) poses")
    }

    /// How far a foot's ball is pitched up from the bind pose, in degrees about the foot's across axis.
    func footPitch(_ figure: HumanFigure, _ side: String) throws -> Double {
        func up(_ v: SIMD3<Float>) -> Double {
            atan2(Double(v.y), Double(simd_length(SIMD3(v.x, 0, v.z)))) * 180 / .pi
        }
        let now = try #require(figure.position(of: "ball_\(side)")) - #require(figure.position(of: "foot_\(side)"))
        let rest = try #require(figure.restPosition(of: "ball_\(side)")) - #require(figure.restPosition(of: "foot_\(side)"))
        return up(now) - up(rest)
    }

    /// `apply` pitches each foot by the detail: toes up for a heel lead on one foot, heel up on the other.
    @Test(arguments: [Role.leader, .follower])
    func footPitchFollowsTheDetail(role: Role) async throws {
        let figure = try await figure(role)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.basic8" })
        let b = HumanRetarget.refit(solver.pose(sequence: .single(step), atBeat: 0, role: role), to: figure.rig,
                                    solverAnkleHeight: solver.dimensions.ankleHeight)
        figure.apply(b)
        let flat = (try footPitch(figure, "l"), try footPitch(figure, "r"))
        figure.apply(b, detail: PoseDetail(leftFootPitch: 15, rightFootPitch: -25))
        let left = try footPitch(figure, "l") - flat.0, right = try footPitch(figure, "r") - flat.1
        #expect(abs(left - 15) < 2, "\(role) left foot pitched \(left), wants 15")
        #expect(abs(right + 25) < 2, "\(role) right foot pitched \(right), wants -25")
    }

    /// The scene draws the heel lead (DG-108): landing the first forward walk of ballroom tango the leader's
    /// left toes are up and his right heel is released. Mirrored, the figure's feet swap with the image.
    @Test(arguments: [false, true])
    func sceneLeadsWithTheHeel(mirrored: Bool) async throws {
        let scene = await CoupleScene.make(me: .leader, human: true)
        let lead = try #require(scene.leader as? HumanFigure)
        let step = try #require(StepCatalog.library.first { $0.id == "ballroom.tango.walks" })
        scene.update(sequence: .single(step), beat: 0, me: .leader, camera: .orbit, orbitDegrees: 0, mirrored: mirrored)
        let standing = (try footPitch(lead, "l"), try footPitch(lead, "r"))
        scene.update(sequence: .single(step), beat: 1.95, me: .leader, camera: .orbit, orbitDegrees: 0, mirrored: mirrored)
        let (moving, back) = mirrored ? ("r", "l") : ("l", "r")
        let lift = try footPitch(lead, moving) - (mirrored ? standing.1 : standing.0)
        let release = try footPitch(lead, back) - (mirrored ? standing.0 : standing.1)
        #expect(lift > 10, "leading foot \(moving) pitched \(lift), wants a heel lead")
        #expect(release < -10, "back foot \(back) pitched \(release), wants its heel released")
    }

    /// Degrees the head faces to the left of the chest, both read from the posed skeleton.
    static func headTurn(_ figure: HumanFigure) throws -> Double {
        func heading(_ v: SIMD3<Float>) -> Double { atan2(Double(-v.x), Double(-v.z)) * 180 / .pi }
        let d = heading(try #require(figure.facing(of: "Head"))) - heading(try #require(figure.facing(of: "spine_03")))
        let r = (d + 180).truncatingRemainder(dividingBy: 360)
        return (r < 0 ? r + 360 : r) - 180
    }

    /// `apply` turns the head from the chest by the detail's head yaw, left for positive degrees.
    @Test(arguments: [Role.leader, .follower])
    func headTurnFollowsTheDetail(role: Role) async throws {
        let figure = try await figure(role)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.basic8" })
        let b = HumanRetarget.refit(solver.pose(sequence: .single(step), atBeat: 0, role: role), to: figure.rig,
                                    solverAnkleHeight: solver.dimensions.ankleHeight)
        for want in [0.0, 30, -40] {
            figure.apply(b, detail: PoseDetail(headYaw: want))
            let got = try Self.headTurn(figure)
            #expect(abs(got - want) < 3, "\(role) head turned \(got) from the chest, wants \(want)")
        }
    }

    /// The scene draws the ballroom tango heads (DG-108 rank 10): both look left in the closed hold, and in
    /// promenade she looks right while he still looks left. Mirrored, every turn goes the other way.
    @Test(arguments: [false, true])
    func sceneTurnsHerHeadInPromenade(mirrored: Bool) async throws {
        let scene = await CoupleScene.make(me: .leader, human: true)
        let lead = try #require(scene.leader as? HumanFigure), follow = try #require(scene.follower as? HumanFigure)
        let step = try #require(StepCatalog.library.first { $0.id == "ballroom.tango.promenade" })
        let sign = mirrored ? -1.0 : 1
        for (beat, his, hers) in [(0.5, 30.0, 30.0), (2.5, 30, -40), (6.9, 30, 30)] {
            scene.update(sequence: .single(step), beat: beat, me: .leader, camera: .orbit, orbitDegrees: 0,
                         mirrored: mirrored)
            let he = try Self.headTurn(lead), she = try Self.headTurn(follow)
            #expect(abs(he - sign * his) < 4, "beat \(beat): his head turned \(he), wants \(sign * his)")
            #expect(abs(she - sign * hers) < 4, "beat \(beat): her head turned \(she), wants \(sign * hers)")
        }
    }

    /// The chest faces the solver's torso yaw: the left shoulder is on the figure's left.
    @Test func chestFacesTheTorsoYaw() async throws {
        let lead = try await figure(.leader)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.basic8" })
        let sequence = PracticeSequence.single(step)
        let b = HumanRetarget.refit(solver.pose(sequence: sequence, atBeat: 0, role: .leader), to: lead.rig,
                                    solverAnkleHeight: solver.dimensions.ankleHeight)
        lead.apply(b)
        let across = try #require(lead.position(of: "upperarm_r")) - #require(lead.position(of: "upperarm_l"))
        let right = simd_cross(HumanRetarget.forward(yaw: b.torsoYaw), SIMD3(0, 1, 0))
        #expect(simd_dot(simd_normalize(SIMD3<Double>(across)), right) > 0.95)
        // With no targets the arms hang: each hand is nearly straight below its shoulder.
        for side in ["l", "r"] {
            let shoulder = try #require(lead.position(of: "upperarm_\(side)")), hand = try #require(lead.position(of: "hand_\(side)"))
            #expect(Double(shoulder.y - hand.y) > 0.9 * (lead.rig.upperArm + lead.rig.forearm), "\(side) arm is not hanging")
        }
    }

    @Test func switchingRoleRetints() async throws {
        let lead = try await figure(.leader)
        func tints() -> [PlatformColor] {
            (lead.model.model?.materials ?? []).compactMap { ($0 as? PhysicallyBasedMaterial)?.baseColor.tint }
        }
        func arrowColour() -> PlatformColor? { (lead.arrow.model?.materials.first as? SimpleMaterial)?.color.tint }
        // SimpleMaterial keeps its colour in linear space, so compare with the colour as a material stores it.
        func stored(_ c: PlatformColor) -> PlatformColor { SimpleMaterial(color: c, isMetallic: false).color.tint }
        let mine = tints()
        #expect(!mine.isEmpty)
        #expect(arrowColour() == stored(Mannequin.mineColour), "own figure's torso arrow: \(String(describing: arrowColour()))")
        lead.setHighlighted(false)
        #expect(tints() != mine)
        // The partner's torso arrow is grey, as on the mannequin, so the two arrows can be told apart.
        #expect(arrowColour() == stored(Mannequin.partnerColour), "partner's torso arrow: \(String(describing: arrowColour()))")
        lead.showMarks(false)
        #expect(!lead.arrow.isEnabled && !lead.axis.isEnabled)
    }

    @Test func sceneUsesTheChosenFigures() async throws {
        let human = await CoupleScene.make(me: .follower, human: true)
        #expect(human.leader is HumanFigure && human.follower is HumanFigure)
        #expect(human.follower.highlighted && !human.leader.highlighted)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.basic8" })
        human.update(sequence: .single(step), beat: 2, me: .leader, camera: .orbit, orbitDegrees: 0)
        #expect(human.leader.highlighted)
        // Mirroring the scene swaps each figure's hands across the centre line: the left hand goes where the
        // right hand's mirror image was, for both partners.
        let lead = try #require(human.leader as? HumanFigure), follow = try #require(human.follower as? HumanFigure)
        func hands(_ f: HumanFigure) throws -> (SIMD3<Float>, SIMD3<Float>) {
            (try #require(f.position(of: "hand_l")), try #require(f.position(of: "hand_r")))
        }
        let before = (try hands(lead), try hands(follow))
        human.update(sequence: .single(step), beat: 2, me: .leader, camera: .orbit, orbitDegrees: 0, mirrored: true)
        let flipped = (try hands(lead), try hands(follow))
        func mirror(_ p: SIMD3<Float>) -> SIMD3<Float> { SIMD3(-p.x, p.y, p.z) }
        #expect(abs(before.0.0.x - before.0.1.x) > 0.1, "the test needs the hands apart")
        for (was, now) in [(before.0.0, flipped.0.1), (before.0.1, flipped.0.0), (before.1.0, flipped.1.1), (before.1.1, flipped.1.0)] {
            #expect(simd_distance(mirror(was), now) < 0.005, "mirrored hand at \(now), expected \(mirror(was))")
        }
        let plain = await CoupleScene.make(me: .leader, human: false)
        #expect(plain.leader is Mannequin && plain.follower is Mannequin)
    }

    /// The scene the app draws poses each lesson's own embrace: after `CoupleScene.update`, the follower's
    /// left hand and the leader's right hand sit on that embrace's targets, and in the open lesson they are
    /// clearly away from where the close embrace would put them.
    @Test(arguments: ["close", "open", "v"])
    func sceneDrawsEachLessonsEmbrace(embrace: String) async throws {
        let scene = await CoupleScene.make(me: .leader, human: true)
        let lead = try #require(scene.leader as? HumanFigure), follow = try #require(scene.follower as? HumanFigure)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.lesson.embrace.\(embrace)" })
        let sequence = PracticeSequence.single(step), beat = 3.0
        scene.update(sequence: sequence, beat: beat, me: .leader, camera: .orbit, orbitDegrees: 0)
        let l = HumanRetarget.refit(solver.pose(sequence: sequence, atBeat: beat, role: .leader), to: lead.rig,
                                    solverAnkleHeight: solver.dimensions.ankleHeight)
        let f = HumanRetarget.refit(solver.pose(sequence: sequence, atBeat: beat, role: .follower), to: follow.rig,
                                    solverAnkleHeight: solver.dimensions.ankleHeight)
        let want = HumanRetarget.embrace(step.embrace, leader: l, follower: f, leaderRig: lead.rig, followerRig: follow.rig,
                                         leaderShoulders: lead.shoulders(for: l), followerShoulders: follow.shoulders(for: f))
        let close = HumanRetarget.embrace(.close, leader: l, follower: f, leaderRig: lead.rig, followerRig: follow.rig)
        // Which hands tell the open embrace from the close one. Her left hand does: on his upper arm in the open
        // embrace, on his back in the close one (0.18 m apart). His right hand no longer does: since the open lesson
        // stands upright at the open distance (DG-179, b74a1c6) his close embrace target at that distance lies
        // 0.03 m from the open one at her rib side (T15), so the check reads her hand only, never a wider margin.
        for (figure, joint, target, closeTarget, tells) in [
            (follow, "hand_l", want.followerLeft.hand, close.followerLeft.hand, true),
            (lead, "hand_r", want.leaderRight.hand, close.leaderRight.hand, false)] {
            let hand = SIMD3<Double>(try #require(figure.position(of: joint)))
            #expect(simd_distance(hand, target) < 0.02,
                    "\(figure.role) \(joint) is \(simd_distance(hand, target)) m from the \(step.embrace) target in \(step.id)")
            if step.embrace == .open && tells {
                #expect(simd_distance(hand, closeTarget) > 0.05,
                        "\(figure.role) \(joint) is only \(simd_distance(hand, closeTarget)) m from the close embrace target")
            }
        }
    }

    // MARK: Skirt (DG-38, DG-68)

    /// The skirt shows once she wears a dress, follows her legs on every `apply` and never cuts them, and hides
    /// when the dress is taken off. Also measured against her real legs, below.
    @Test func followerWearsASkirt() async throws {
        let follow = try await figure(.follower)
        #expect(!follow.skirt.isEnabled)
        #expect(await follow.wear(dress: .classic, shoes: .sandal))
        #expect(follow.skirt.isEnabled)
        let step = try #require(StepCatalog.library.first { $0.id == "tango.walk" })
        let sequence = PracticeSequence.single(step)
        var frames = 0
        for i in 0..<16 {
            let beat = sequence.durationBeats * Double(i) / 15
            let f = HumanRetarget.refit(solver.pose(sequence: sequence, atBeat: beat, role: .follower), to: follow.rig,
                                        solverAnkleHeight: solver.dimensions.ankleHeight)
            follow.apply(f)
            let shape = try #require(follow.skirtShape)
            #expect(shape.positions.count == Skirt.rings * Skirt.segments)
            let bounds = try #require(follow.skirt.model?.mesh.bounds)
            // The lowest vertex: where a leg pushes the cloth out the hem rides up (DG-154), so not every hem vertex is lowest.
            let hemY = shape.positions.map(\.y).min()!
            #expect(abs(Double(bounds.min.y) - hemY) < 0.002, "mesh not rebuilt at beat \(beat)")
            func at(_ j: String) -> SIMD3<Double> { SIMD3<Double>(follow.position(of: j)!) }
            let legs = Skirt.Legs(pelvis: at("pelvis"), hips: (at("thigh_l"), at("thigh_r")),
                                  knees: (at("calf_l"), at("calf_r")), ankles: (at("foot_l"), at("foot_r")))
            let worst = shape.positions.map { Skirt.outside($0, legs).gap }.min()!
            #expect(worst >= Skirt.clearance - 0.001, "beat \(beat): a vertex \(worst) m outside her legs")
            frames += 1
        }
        #expect(frames == 16)
        #expect(await follow.wear(dress: nil, shoes: nil))
        #expect(!follow.skirt.isEnabled)
    }

    /// DG-169: in the scene the follower's skirt also keeps clear of the leader's legs. Through the close
    /// embrace and the ballroom walks, every vertex inside his legs is one the skirt reports caught between the
    /// two bodies (`Skirt.pinned`); without the partner wired in, the skirt runs through his legs.
    @Test func sceneSkirtClearsTheLeader() async throws {
        let scene = await CoupleScene.make(me: .leader, human: true, outfit: Outfit(dress: .classic, shoes: .court))
        let lead = try #require(scene.leader as? HumanFigure), follow = try #require(scene.follower as? HumanFigure)
        #expect(follow.partner === lead)
        var inside = 0, pinned = 0, frames = 0
        for id in ["tango.lesson.embrace.close", "ballroom.tango.walks"] {
            let step = try #require(StepCatalog.library.first { $0.id == id })
            let sequence = PracticeSequence.single(step)
            for i in 0..<12 {
                scene.update(sequence: sequence, beat: sequence.durationBeats * Double(i) / 11, me: .leader,
                             camera: .orbit, orbitDegrees: 0)
                let shape = try #require(follow.skirtShape), his = try #require(lead.skirtLegs)
                inside += shape.positions.filter { Skirt.outside($0, his).gap < Skirt.clearance - 1e-9 }.count
                pinned += shape.pinned
                frames += 1
            }
        }
        print("SKIRT-SCENE \(frames) frames, \(inside) vertices inside his legs, \(pinned) caught")
        #expect(frames == 24)
        #expect(inside == pinned)
    }

    /// The skirt keeps clear of capsules, not of the mesh, so the capsules must hold the real legs, hers and,
    /// since the skirt clears his too (DG-169), the leader's. In the
    /// bind pose each body vertex is given to the nearest bone (legs, arms, spine); along each thigh (10 to 90
    /// percent of the way from hip to knee), in tenths, the farthest vertex from the bone's axis must be within
    /// the smallest radius `Skirt` gives that tenth (`thighProfile`, which was measured here). The shins are
    /// not round about the bone; `shinCapsulesFollowTheCalf` holds them.
    @Test(arguments: [Role.follower, .leader])
    func skirtCapsulesHoldHerLegs(role: Role) async throws {
        let follow = try await figure(role)
        let contents = try #require(follow.model.model?.mesh.contents)
        var points: [SIMD3<Double>] = []
        for model in contents.models {
            for part in model.parts { points += part.positions.elements.map { SIMD3<Double>(HumanFigure.turn.act($0)) } }
        }
        func rest(_ j: String) throws -> SIMD3<Double> { SIMD3<Double>(try #require(follow.restPosition(of: j))) }
        var bones: [(name: String, a: SIMD3<Double>, b: SIMD3<Double>)] = []
        for (a, b) in [("pelvis", "spine_01"), ("spine_01", "spine_02"), ("spine_02", "spine_03"),
                       ("thigh_l", "calf_l"), ("calf_l", "foot_l"), ("thigh_r", "calf_r"), ("calf_r", "foot_r"),
                       ("upperarm_l", "lowerarm_l"), ("lowerarm_l", "hand_l"), ("upperarm_r", "lowerarm_r"),
                       ("lowerarm_r", "hand_r")] {
            bones.append(("\(a)", try rest(a), try rest(b)))
        }
        var report: [String] = [], failed = false
        let thigh = role == .leader ? Skirt.leaderThighProfile : Skirt.thighProfile
        for (bone, profile, upTo) in [("thigh_l", thigh, 0.9), ("thigh_r", thigh, 0.9)] {
            let me = try #require(bones.firstIndex { $0.name == bone })
            var band = [Double](repeating: 0, count: 10)
            for p in points {
                let near = bones.indices.min { simd_length(p - Skirt.closest(p, bones[$0].a, bones[$0].b).0)
                    < simd_length(p - Skirt.closest(p, bones[$1].a, bones[$1].b).0) }!
                guard near == me else { continue }
                let (q, t) = Skirt.closest(p, bones[me].a, bones[me].b)
                guard t > 0.1, t < upTo else { continue }
                let k = min(Int(t * 10), 9)
                band[k] = max(band[k], simd_length(p - q))
            }
            var line = bone
            for k in 1..<Int(upTo * 10) {
                let t = (Double(k) + 0.5) / 10
                let allowed = min(Skirt.radius(profile, Double(k) / 10), Skirt.radius(profile, Double(k + 1) / 10))
                line += String(format: " %.1f:%.3f/%.3f", t, band[k], allowed)
                if band[k] > allowed { failed = true }
            }
            report.append(line)
        }
        print("SKIRT-CAPSULES \(role) points \(points.count): " + report.joined(separator: "; "))
        #expect(points.count > 1000)
        #expect(!failed, "\(report)")
    }

    /// Each shin's capsule holds the calf behind the bone and stays close to the shin bone in front (DG-180):
    /// every body vertex nearest a shin, from 0.1 to 0.9 of the way down it, lies inside its circle of
    /// `shinProfile` about the centre `shinBack` behind the bone (away from the toes), and from 0.1 to 0.6,
    /// where the skirt's hem and his legs meet it, the circle stands at most 2 cm in front of the mesh. The
    /// round 0.115 m it replaced stood 0.09 m proud of her shin bone, a ridge down the front of the skirt.
    @Test(arguments: [Role.follower, .leader])
    func shinCapsulesFollowTheCalf(role: Role) async throws {
        let f = try await figure(role)
        let contents = try #require(f.model.model?.mesh.contents)
        var points: [SIMD3<Double>] = []
        for model in contents.models {
            for part in model.parts { points += part.positions.elements.map { SIMD3<Double>(HumanFigure.turn.act($0)) } }
        }
        func rest(_ j: String) throws -> SIMD3<Double> { SIMD3<Double>(try #require(f.restPosition(of: j))) }
        var bones: [(name: String, a: SIMD3<Double>, b: SIMD3<Double>)] = []
        for (a, b) in [("pelvis", "spine_01"), ("spine_01", "spine_02"), ("thigh_l", "calf_l"), ("calf_l", "foot_l"),
                       ("thigh_r", "calf_r"), ("calf_r", "foot_r"), ("foot_l", "ball_l"), ("foot_r", "ball_r")] {
            bones.append((a, try rest(a), try rest(b)))
        }
        let shin = role == .leader ? Skirt.leaderShinProfile : Skirt.shinProfile
        let offset = role == .leader ? Skirt.leaderShinBack : Skirt.shinBack
        var report: [String] = [], outside = 0, proud = 0.0
        for (bone, ball) in [("calf_l", "ball_l"), ("calf_r", "ball_r")] {
            let me = try #require(bones.firstIndex { $0.name == bone })
            let (a, b) = (bones[me].a, bones[me].b)
            let axis = simd_normalize(b - a), toes = try rest(ball) - b
            let front = simd_normalize(toes - axis * simd_dot(toes, axis))
            var worst = [Double](repeating: -1, count: 10), meshFront = [Double](repeating: 0, count: 10)
            for p in points {
                let near = bones.indices.min { simd_length(p - Skirt.closest(p, bones[$0].a, bones[$0].b).0)
                    < simd_length(p - Skirt.closest(p, bones[$1].a, bones[$1].b).0) }!
                guard near == me else { continue }
                let (q, t) = Skirt.closest(p, a, b)
                guard t > 0.1, t < 0.9 else { continue }
                let k = min(Int(t * 10), 9)
                let gap = simd_length(p - q + front * Skirt.radius(offset, t)) - Skirt.radius(shin, t)
                worst[k] = max(worst[k], gap)
                if gap > 0 { outside += 1 }
                meshFront[k] = max(meshFront[k], simd_dot(p - q, front))
            }
            var line = bone
            for k in 1..<9 {
                let t = (Double(k) + 0.5) / 10
                let capsuleFront = Skirt.radius(shin, t) - Skirt.radius(offset, t)
                if k < 6 { proud = max(proud, capsuleFront - meshFront[k]) }
                line += String(format: " %.2f: out %.4f, front %.3f over %.3f", t, worst[k], capsuleFront, meshFront[k])
            }
            report.append(line)
        }
        print("SHIN-CAPSULES \(role): vertices outside \(outside), proud in front at most \(proud) m; " + report.joined(separator: "; "))
        #expect(outside == 0, "\(report)")
        #expect(proud <= 0.02, "\(report)")
    }

    /// The grounding stands each foot on its heel and ball (`FootShape`, DG-69): the default 0.05 m back and
    /// 0.14 m forward of the ankle must match the bundled meshes' feet, measured on the bind pose, and the
    /// bind pose sole must lie on the floor so a heel can stand under it.
    @Test(arguments: [Role.follower, .leader])
    func footShapeFitsTheMesh(role: Role) async throws {
        let f = try await figure(role)
        let contents = try #require(f.model.model?.mesh.contents)
        var points: [SIMD3<Double>] = []
        for model in contents.models {
            for part in model.parts { points += part.positions.elements.map { SIMD3<Double>(HumanFigure.turn.act($0)) } }
        }
        func rest(_ j: String) throws -> SIMD3<Double> { SIMD3<Double>(try #require(f.restPosition(of: j))) }
        let ankle = try rest("foot_l"), ball = try rest("ball_l")
        var forward = ball - ankle
        forward.y = 0
        forward = simd_normalize(forward)
        let across = SIMD3(-forward.z, 0, forward.x)
        // The foot: below the ankle, within 0.3 m of it and 8 cm of its line.
        let foot = points.filter { p in
            var d = p - ankle
            d.y = 0
            return p.y < ankle.y + 0.01 && simd_length(d) < 0.3 && abs(simd_dot(p - ankle, across)) < 0.08
        }
        let along = foot.map { simd_dot($0 - ankle, forward) }
        let heelBack = -(along.min() ?? 0), ballForward = simd_dot(ball - ankle, forward)
        func lowest(near a: Double) -> Double {
            foot.filter { abs(simd_dot($0 - ankle, forward) - a) < 0.015 }.map(\.y).min() ?? .infinity
        }
        let shape = FootShape(ankleHeight: ankle.y)
        print("FOOT-SHAPE \(role) heel back \(heelBack), ball forward \(ballForward), toes \(along.max() ?? 0), under heel \(lowest(near: -heelBack + 0.015)), under ball \(lowest(near: ballForward))")
        #expect(foot.count > 200)
        #expect(abs(heelBack - shape.heelBack) < 0.01)
        #expect(abs(ballForward - shape.ballForward) < 0.01)
        #expect(abs(lowest(near: -heelBack + 0.015)) < 0.01 && abs(lowest(near: ballForward)) < 0.01)
    }

    /// The package computes the shoulders from the skeleton's own chain (`skeletonShoulders`, DG-173) so its
    /// reach checks measure the arms the app draws: the pinned bind pose spine must be this model's, and
    /// the package's shoulders must land on the posed model's upper arm roots through every bundled step.
    @Test(arguments: [Role.leader, .follower])
    func packageSpineMatchesTheSkeleton(role: Role) async throws {
        let f = try await figure(role)
        func rest(_ j: String) throws -> SIMD3<Double> { SIMD3<Double>(try #require(f.restPosition(of: j))) }
        let measured = HumanRig.Spine(hips: (try rest("thigh_l"), try rest("thigh_r")), pelvis: try rest("pelvis"),
                                      spine: (try rest("spine_01"), try rest("spine_02"), try rest("spine_03")),
                                      shoulders: (try rest("upperarm_l"), try rest("upperarm_r")))
        let pinned = try #require(HumanRig.for(role).spine)
        for (name, a, b) in [("pelvis", measured.pelvis, pinned.pelvis), ("lower", measured.lower, pinned.lower),
                             ("middle", measured.middle, pinned.middle), ("chest", measured.chest, pinned.chest),
                             ("left shoulder", measured.leftShoulder, pinned.leftShoulder),
                             ("right shoulder", measured.rightShoulder, pinned.rightShoulder)] {
            #expect(simd_distance(a, b) < 0.0005, "\(role) \(name) \(a) pinned \(b)")
        }
        let solver = CouplePoseSolver()
        var worst = (0.0, ""), checked = 0
        for step in StepCatalog.library {
            let seq = PracticeSequence.single(step)
            for i in 0..<8 {
                let beat = seq.durationBeats * Double(i) / 7
                let b = HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: role), to: f.rig,
                                            solverAnkleHeight: solver.dimensions.ankleHeight)
                let real = f.shoulders(for: b)
                let package = try #require(HumanRetarget.skeletonShoulders(b, rig: HumanRig.for(role)))
                let miss = max(simd_distance(real.left, package.left), simd_distance(real.right, package.right))
                if miss > worst.0 { worst = (miss, "\(step.id) beat \(beat)") }
                checked += 1
            }
        }
        print("SPINE-FK \(role) \(checked) poses, worst \(worst.0) m at \(worst.1)")
        #expect(checked > 100)
        #expect(worst.0 < 0.002, "package shoulders \(worst.0) m off the skeleton's at \(worst.1)")
    }

    /// The package's chest ellipse (`HumanRig.chest`, DG-177) is this model's torso: measured on the bind
    /// pose over the band `chestDepth` checks (35 cm below the shoulder line to 5 cm above), the mesh's
    /// widest point either side and its furthest behind and ahead of the hip joints' middle, arms left out.
    @Test(arguments: [Role.leader, .follower])
    func packageChestMatchesTheMesh(role: Role) async throws {
        let f = try await figure(role)
        let contents = try #require(f.model.model?.mesh.contents)
        var points: [SIMD3<Double>] = []
        for model in contents.models {
            for part in model.parts { points += part.positions.elements.map { SIMD3<Double>(HumanFigure.turn.act($0)) } }
        }
        func rest(_ j: String) throws -> SIMD3<Double> { SIMD3<Double>(try #require(f.restPosition(of: j))) }
        let mid = (try rest("thigh_l") + rest("thigh_r")) / 2
        let rig = HumanRig.for(role), line = mid.y + rig.shoulderHeight
        var bones: [(name: String, a: SIMD3<Double>, b: SIMD3<Double>)] = []
        for (a, b) in [("pelvis", "spine_01"), ("spine_01", "spine_02"), ("spine_02", "spine_03"), ("spine_03", "neck_01"),
                       ("clavicle_l", "upperarm_l"), ("clavicle_r", "upperarm_r"), ("upperarm_l", "lowerarm_l"),
                       ("lowerarm_l", "hand_l"), ("upperarm_r", "lowerarm_r"), ("lowerarm_r", "hand_r")] {
            bones.append((a, try rest(a), try rest(b)))
        }
        var torso: [SIMD3<Double>] = []
        for p in points where p.y > line - 0.35 && p.y < line + 0.05 {
            let near = bones.min { simd_length(p - Skirt.closest(p, $0.a, $0.b).0) < simd_length(p - Skirt.closest(p, $1.a, $1.b).0) }!
            if !near.name.hasPrefix("upperarm"), !near.name.hasPrefix("lowerarm") { torso.append(p) }
        }
        let measured = HumanRig.Chest(halfWidth: torso.map { abs($0.x - mid.x) }.max() ?? 0,
                                      back: torso.map { $0.z - mid.z }.max() ?? 0,
                                      front: torso.map { mid.z - $0.z }.max() ?? 0)
        let pinned = rig.chest
        // The deepest any torso vertex lies in the pinned ellipse, as `chestDepth` measures (forward is -z).
        let deepest = torso.map { p -> Double in
            let x = (p.x - mid.x) / pinned.halfWidth, z = ((mid.z - p.z) - pinned.forward) / pinned.halfDepth
            return (x * x + z * z).squareRoot()
        }.max() ?? 0
        print("CHEST \(role) \(torso.count) torso points: measured \(measured), pinned \(pinned), outermost at \(deepest) of it")
        #expect(torso.count > 300)
        #expect(abs(measured.halfWidth - pinned.halfWidth) < 0.002, "\(role) half width \(measured.halfWidth)")
        #expect(abs(measured.halfDepth - pinned.halfDepth) < 0.002, "\(role) half depth \(measured.halfDepth)")
        #expect(abs(measured.forward - pinned.forward) < 0.002, "\(role) forward \(measured.forward)")
    }
}
