import Foundation
import os
import RealityKit
import simd
import DanceGuruKit

/// What `CoupleScene` needs from either kind of dancer.
@MainActor
protocol DancerFigure: AnyObject {
    var root: Entity { get }
    var highlighted: Bool { get }
    func setHighlighted(_ on: Bool)
    func showMarks(_ on: Bool)
}

extension Mannequin: DancerFigure {}

/// A rigged human model (`HumanLeader.usdz` or `HumanFollower.usdz`) posed from a solved `BodyPose`.
///
/// `HumanRetarget` gives orientations against a canonical rest pose that faces -z with the bones hanging
/// down. The model faces +z and stands in its own A pose, so each driven bone's skeleton space rotation is
/// `M⁻¹ · Q · A⁻¹ · M · R`: `R` is the bone's rest rotation, `M` turns the model round to face -z, `A` is
/// where the canonical rest would put the bone, and `Q` is the solved orientation.
@MainActor
final class HumanFigure: DancerFigure {
    let root = Entity()
    let role: Role
    /// Measured from the loaded skeleton.
    let rig: HumanRig
    private(set) var highlighted: Bool
    let model: ModelEntity
    let arrow: ModelEntity, axis: ModelEntity

    private let materials: [any Material]
    private let names: [String]
    private let parent: [Int?]
    private let order: [Int]
    private let rest: [Transform]
    private let restRotation: [simd_quatf]
    private let restPosition: [SIMD3<Float>]
    private let index: [String: Int]
    /// `A⁻¹` for each bone driven by a limb direction.
    private let aimInverse: [Int: simd_quatf]
    /// One finger joint's bend: the joint, the axis it closes about in the bind pose (skeleton space), and
    /// the angle it turns through when fully closed.
    private struct Bend {
        var joint: Int
        var axis: SIMD3<Float>
        var angle: Float
    }
    /// By side ("l", "r"): the three joints of each of the four fingers, and the thumb's three joints.
    private let fingerBends: [String: [Bend]]
    private let thumbBends: [String: [Bend]]

    /// A finger closed round a partner's hand (curl 1): its angles at the knuckle, the middle joint and the
    /// last joint, in degrees. The first two turn the finger round the edge of a hand about as thick as the
    /// first finger bone is long; the last stays nearly straight so the tip lies on the back of that hand.
    static let gripAngles: [Float] = [90, 90, 15]
    static let fingerNames = ["index", "middle", "ring", "pinky"]
    /// A closed thumb's fold at its middle and last joints, in degrees.
    static let thumbFoldAngles: [Float] = [35, 45]

    /// Turns the model, which faces +z, to face -z like the couple frame's yaw 0.
    static let turn = simd_quatf(angle: .pi, axis: SIMD3(0, 1, 0))

    static func float(_ q: simd_quatd) -> simd_quatf { simd_quatf(vector: SIMD4<Float>(q.vector)) }

    static func resourceName(_ role: Role) -> String { role == .leader ? "HumanLeader" : "HumanFollower" }

    private static var loaded: [Role: Entity] = [:]
    private static let log = Logger(subsystem: "DanceGuru", category: "figures")

    /// The bundled model for `role`, or nil when it is missing or does not have the expected skeleton.
    static func load(role: Role, highlighted: Bool) async -> HumanFigure? {
        if let prototype = loaded[role] {
            return HumanFigure(entity: prototype.clone(recursive: true), role: role, highlighted: highlighted)
        }
        guard let url = Bundle.main.url(forResource: resourceName(role), withExtension: "usdz") else {
            log.error("\(resourceName(role), privacy: .public).usdz is not in the bundle")
            return nil
        }
        // One failed load was seen once and never again (DEFER(DG-27)), so log the reason and try once more
        // before the scene falls back to the mannequins.
        for attempt in 1...2 {
            do {
                let entity = try await Entity(contentsOf: url)
                guard let figure = HumanFigure(entity: entity.clone(recursive: true), role: role,
                                               highlighted: highlighted) else {
                    log.error("\(resourceName(role), privacy: .public) lacks the expected skeleton")
                    return nil
                }
                loaded[role] = entity
                return figure
            } catch {
                log.error("loading \(resourceName(role), privacy: .public) failed, attempt \(attempt): \(error, privacy: .public)")
            }
        }
        return nil
    }

    init?(entity: Entity, role: Role, highlighted: Bool) {
        func skinned(_ e: Entity) -> ModelEntity? {
            if let m = e as? ModelEntity, !m.jointNames.isEmpty { return m }
            for child in e.children { if let found = skinned(child) { return found } }
            return nil
        }
        guard let model = skinned(entity) else { return nil }
        self.model = model
        self.role = role
        self.highlighted = highlighted

        let paths = model.jointNames
        let names = paths.map { $0.split(separator: "/").last.map(String.init) ?? $0 }
        let byPath = Dictionary(paths.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a })
        let parent: [Int?] = paths.map { path in
            guard let cut = path.lastIndex(of: "/") else { return nil }
            return byPath[String(path[..<cut])]
        }
        let order = paths.indices.sorted { paths[$0].filter { $0 == "/" }.count < paths[$1].filter { $0 == "/" }.count }
        let index = Dictionary(names.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a })
        let rest = model.jointTransforms

        var rotation = [simd_quatf](repeating: simd_quatf(ix: 0, iy: 0, iz: 0, r: 1), count: paths.count)
        var position = [SIMD3<Float>](repeating: .zero, count: paths.count)
        for i in order {
            let pr = parent[i].map { rotation[$0] } ?? simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
            let pp = parent[i].map { position[$0] } ?? .zero
            rotation[i] = pr * rest[i].rotation
            position[i] = pp + pr.act(rest[i].translation)
        }

        let needed = ["pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r",
                      "foot_r", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"]
        guard rest.count == paths.count, needed.allSatisfy({ index[$0] != nil }) else { return nil }
        let at = { (name: String) -> SIMD3<Float> in position[index[name]!] }
        var aimInverse: [Int: simd_quatf] = [:]
        for (bone, child) in [("thigh_l", "calf_l"), ("calf_l", "foot_l"), ("thigh_r", "calf_r"), ("calf_r", "foot_r"),
                              ("upperarm_l", "lowerarm_l"), ("lowerarm_l", "hand_l"),
                              ("upperarm_r", "lowerarm_r"), ("lowerarm_r", "hand_r")] {
            let down = Self.turn.act(at(child) - at(bone))
            let a = HumanRetarget.aim(down: SIMD3<Double>(down), forward: HumanRetarget.restForward)
            aimInverse[index[bone]!] = Self.float(a).inverse
        }
        // Hands: the rest "down" runs from the wrist to the middle knuckle and the rest "forward" is the palm,
        // found from the knuckles and signed to face the body's midline, as a hanging hand's palm does.
        for side in ["l", "r"] {
            guard let hand = index["hand_\(side)"], let middle = index["middle_01_\(side)"],
                  let first = index["index_01_\(side)"], let pinky = index["pinky_01_\(side)"] else { continue }
            let wrist = Self.turn.act(position[hand])
            let fingers = Self.turn.act(position[middle]) - wrist
            let across = Self.turn.act(position[first]) - Self.turn.act(position[pinky])
            var palm = simd_cross(across, fingers)
            if palm.x * wrist.x > 0 { palm = -palm }
            let a = HumanRetarget.aim(down: SIMD3<Double>(fingers), forward: SIMD3<Double>(palm))
            aimInverse[hand] = Self.float(a).inverse
        }
        // Fingers: each joint closes about the axis square to its own bone and to the palm's normal, so the
        // tip swings toward the palm. The palm is the side of the hand the thumb stands off, read from the
        // bind pose. The thumb closes by swinging at its root from where it was built to lie along the fingers.
        var fingerBends: [String: [Bend]] = [:], thumbBends: [String: [Bend]] = [:]
        for side in ["l", "r"] {
            guard let hand = index["hand_\(side)"], let middle = index["middle_01_\(side)"],
                  let first = index["index_01_\(side)"], let pinky = index["pinky_01_\(side)"],
                  let thumb = index["thumb_01_\(side)"], let thumbTip = index["thumb_04_leaf_\(side)"] else { continue }
            let fingers = simd_normalize(position[middle] - position[hand])
            var palm = simd_normalize(simd_cross(position[first] - position[pinky], fingers))
            if simd_dot(palm, position[thumbTip] - position[hand]) < 0 { palm = -palm }
            var bends: [Bend] = []
            for finger in Self.fingerNames {
                let chain = ["01", "02", "03", "04_leaf"].compactMap { index["\(finger)_\($0)_\(side)"] }
                guard chain.count == 4 else { continue }
                for k in 0..<3 {
                    let bone = position[chain[k + 1]] - position[chain[k]]
                    let axis = simd_cross(bone, palm)
                    guard simd_length(axis) > 1e-6 else { continue }
                    bends.append(Bend(joint: chain[k], axis: simd_normalize(axis), angle: Self.gripAngles[k] * .pi / 180))
                }
            }
            fingerBends[side] = bends
            let along = simd_normalize(position[thumbTip] - position[thumb])
            let axis = simd_cross(along, fingers)
            var thumbs: [Bend] = []
            if simd_length(axis) > 1e-6 {
                thumbs.append(Bend(joint: thumb, axis: simd_normalize(axis),
                                   angle: acos(min(1, max(-1, simd_dot(along, fingers))))))
            }
            // Its two outer joints fold the tip across toward the little finger side, over whatever the
            // hand holds.
            let across = simd_normalize(position[pinky] - position[first])
            let fold = simd_cross(along, across)
            if simd_length(fold) > 1e-6 {
                for (name, degrees) in zip(["02", "03"], Self.thumbFoldAngles) {
                    guard let joint = index["thumb_\(name)_\(side)"] else { continue }
                    thumbs.append(Bend(joint: joint, axis: simd_normalize(fold), angle: degrees * .pi / 180))
                }
            }
            thumbBends[side] = thumbs
        }
        self.fingerBends = fingerBends
        self.thumbBends = thumbBends
        let palmLength = index["middle_01_l"].map { Double(simd_distance(position[$0], at("hand_l"))) }
        rig = HumanRig(
            thigh: Double(simd_distance(at("thigh_l"), at("calf_l"))),
            shin: Double(simd_distance(at("calf_l"), at("foot_l"))),
            hipHalfWidth: Double(simd_distance(at("thigh_l"), at("thigh_r")) / 2),
            ankleHeight: Double(at("foot_l").y),
            shoulderHeight: Double((at("upperarm_l").y + at("upperarm_r").y - at("thigh_l").y - at("thigh_r").y) / 2),
            shoulderHalfWidth: Double(simd_distance(at("upperarm_l"), at("upperarm_r")) / 2),
            upperArm: Double(simd_distance(at("upperarm_l"), at("lowerarm_l"))),
            forearm: Double(simd_distance(at("lowerarm_l"), at("hand_l"))),
            leanPivot: Double(at("spine_01").y - (at("thigh_l").y + at("thigh_r").y) / 2),
            palm: palmLength ?? HumanRig.for(role).palm)
        self.names = names
        self.parent = parent
        self.order = order
        self.index = index
        self.rest = rest
        self.aimInverse = aimInverse
        restRotation = rotation
        restPosition = position

        materials = model.model?.materials ?? []
        arrow = ModelEntity(mesh: .generateCylinder(height: 1, radius: 0.02),
                            materials: [SimpleMaterial(color: Mannequin.mineColour, isMetallic: false)])
        axis = ModelEntity(mesh: .generateCylinder(height: 1, radius: 0.008),
                           materials: [SimpleMaterial(color: Mannequin.axisColour, isMetallic: false)])
        let holder = Entity()
        holder.orientation = Self.turn
        holder.addChild(entity)
        root.addChild(holder)
        root.addChild(arrow)
        root.addChild(axis)
        skirt.isEnabled = false
        root.addChild(skirt)
        tint()
    }

    // MARK: Outfit

    /// What the follower wears, once `wear` has painted it; nil before that and for the leader.
    private(set) var outfit: (dress: Dress?, shoes: Shoes?)?

    /// The follower's skirt (DG-38, DG-68): a cloth tube rebuilt from her posed legs on every `apply`
    /// (`Skirt`), shown once she wears a dress, in the dress's colour. The dress painted on the body stays
    /// for the bodice; below the waist the skirt covers it.
    let skirt = ModelEntity()

    /// Shows the skirt in `dress`'s colour, or hides it for nil.
    func dressSkirt(_ dress: Dress?) {
        guard role == .follower, let dress else {
            skirt.isEnabled = false
            return
        }
        var cloth = PhysicallyBasedMaterial()
        let c = dress.colour
        cloth.baseColor = .init(tint: PlatformColor(red: CGFloat(c.x), green: CGFloat(c.y), blue: CGFloat(c.z), alpha: 1))
        cloth.roughness = .init(floatLiteral: Float(dress.roughness))
        cloth.metallic = .init(floatLiteral: 0)
        cloth.faceCulling = .none
        skirt.model = ModelComponent(mesh: skirt.model?.mesh ?? .generateBox(size: 0.001), materials: [cloth])
        skirt.isEnabled = true
        if lastPosition.count == index.count { shapeSkirt() }
    }

    /// The skirt's vertices for the last `apply`, in the couple frame.
    private(set) var skirtShape: Skirt?

    /// The partner whose legs the skirt also keeps clear of (DG-169). The scene poses him before her each
    /// frame, so his joints are current when her skirt is built.
    weak var partner: HumanFigure?

    /// This figure's posed legs for the skirt, or nil before the first `apply`.
    var skirtLegs: Skirt.Legs? {
        guard lastPosition.count == index.count else { return nil }
        func at(_ joint: String) -> SIMD3<Double> { SIMD3<Double>(position(of: joint) ?? .zero) }
        return Skirt.Legs(pelvis: at("pelvis"), hips: (at("thigh_l"), at("thigh_r")), knees: (at("calf_l"), at("calf_r")),
                          ankles: (at("foot_l"), at("foot_r")), role: role,
                          toes: (at("ball_l") - at("foot_l"), at("ball_r") - at("foot_r")))
    }

    private func shapeSkirt() {
        guard let legs = skirtLegs else { return }
        let shape = Skirt(legs, partner: partner?.skirtLegs, length: Skirt.length(thigh: rig.thigh),
                          slit: (outfit?.dress ?? .classic) != .classic)
        skirtShape = shape
        var mesh = MeshDescriptor(name: "skirt")
        mesh.positions = MeshBuffer(shape.positions.map { SIMD3<Float>($0) })
        mesh.normals = MeshBuffer(shape.normals.map { SIMD3<Float>($0) })
        mesh.primitives = .triangles(Skirt.indices())
        do {
            skirt.model?.mesh = try MeshResource.generate(from: [mesh])
        } catch {
            Self.log.error("building the skirt failed: \(error, privacy: .public)")
        }
    }

    private static var painter: OutfitPainter?
    private static var painted: [String: OutfitPainter.Painted] = [:]

    /// The material on the mesh part with the most vertices: the body, not the hair, brows or eyes.
    private var bodyMaterial: PhysicallyBasedMaterial? {
        let parts = model.model?.mesh.contents.models.flatMap { $0.parts } ?? []
        guard let body = parts.max(by: { $0.positions.count < $1.positions.count }),
              materials.indices.contains(body.materialIndex) else { return nil }
        return materials[body.materialIndex] as? PhysicallyBasedMaterial
    }

    /// Paints the follower's outfit over her bare body textures (DG-67). Nil leaves that part bare, which
    /// only the render tests ask for. The textures are replaced in place, so every clone of the bundled model
    /// changes with them: the outfit is one setting for the whole app. Returns false when it could not paint.
    @discardableResult
    func wear(dress: Dress?, shoes: Shoes?) async -> Bool {
        guard role == .follower else { return false }
        do {
            let painter: OutfitPainter
            if let cached = Self.painter {
                painter = cached
            } else {
                painter = try await Task.detached(priority: .userInitiated) { try OutfitPainter.bundled() }.value
                Self.painter = painter
            }
            let key = "\(dress?.rawValue ?? "-") \(shoes?.rawValue ?? "-")"
            let images: OutfitPainter.Painted
            if let cached = Self.painted[key] {
                images = cached
            } else {
                images = await Task.detached(priority: .userInitiated) { painter.paint(dress: dress, shoes: shoes) }.value
                Self.painted[key] = images
            }
            guard let pbr = bodyMaterial, let base = pbr.baseColor.texture?.resource,
                  let normal = pbr.normal.texture?.resource, let roughness = pbr.roughness.texture?.resource else {
                Self.log.error("the follower's body material lacks its textures")
                return false
            }
            try base.replace(withImage: images.base, options: .init(semantic: base.semantic ?? .color))
            try normal.replace(withImage: images.normal, options: .init(semantic: normal.semantic ?? .normal))
            try roughness.replace(withImage: images.roughness, options: .init(semantic: roughness.semantic ?? .raw))
            outfit = (dress, shoes)
            dressSkirt(dress)
            return true
        } catch {
            Self.log.error("painting the follower's outfit failed: \(error, privacy: .public)")
            return false
        }
    }

    func wear(_ outfit: Outfit) async {
        await wear(dress: outfit.dress, shoes: outfit.shoes)
    }

    // MARK: Colour and marks

    /// The viewer's own role wears a slight warm tint over the model's textures, the partner a neutral one.
    /// Slight, so the clothes keep their colours: a strong tint turned the white shirt skin coloured.
    static let mineTint = PlatformColor(red: 1, green: 0.9, blue: 0.8, alpha: 1)
    static let partnerTint = PlatformColor(white: 0.85, alpha: 1)

    private func tint() {
        let colour = highlighted ? Self.mineTint : Self.partnerTint
        model.model?.materials = materials.map { material in
            guard var pbr = material as? PhysicallyBasedMaterial else { return material }
            pbr.baseColor.tint = colour
            return pbr
        }
        // The torso arrow is the viewer's own colour only on their own figure, as on the mannequin, so the
        // two arrows that meet between the chests in a close hold can be told apart.
        arrow.model?.materials = [SimpleMaterial(color: highlighted ? Mannequin.mineColour : Mannequin.partnerColour,
                                                 isMetallic: false)]
    }

    func setHighlighted(_ on: Bool) {
        guard on != highlighted else { return }
        highlighted = on
        tint()
    }

    func showMarks(_ on: Bool) {
        arrow.isEnabled = on
        axis.isEnabled = on
    }

    // MARK: Posing

    /// Joint world positions in the couple frame after the last `apply`, by joint name.
    func position(of joint: String) -> SIMD3<Float>? {
        index[joint].map { Self.turn.act(lastPosition[$0]) }
    }

    /// The same joint in the model's bind pose, turned to the couple frame's facing.
    func restPosition(of joint: String) -> SIMD3<Float>? {
        index[joint].map { Self.turn.act(restPosition[$0]) }
    }

    /// Which way a joint faces in the couple frame after the last `apply`: the way the bind pose faced,
    /// turned with the joint.
    func facing(of joint: String) -> SIMD3<Float>? {
        guard let i = index[joint], lastRotation.indices.contains(i) else { return nil }
        let turned = lastRotation[i] * restRotation[i].inverse
        return Self.turn.act(turned.act(Self.turn.inverse.act(SIMD3(0, 0, -1))))
    }

    private var lastPosition: [SIMD3<Float>] = []
    private var lastRotation: [simd_quatf] = []

    /// The head turns against the chest by the detail's head yaw, shared between the neck and the head.
    static let headTurnShares: [(bone: String, share: Double)] = [("neck_01", 0.4), ("Head", 0.6)]

    /// Poses the figure. `pose` must be fitted to `rig` and anatomical (mirror it with
    /// `HumanRetarget.mirrored`, and `detail` with `mirroredAnatomically`). Without arm targets the arms hang
    /// at the sides. `detail` pitches each foot about its own across axis, toes up for positive degrees, and
    /// turns the neck and head against the chest about the chest's up axis, to the left for positive degrees.
    func apply(_ pose: BodyPose, detail: PoseDetail = .neutral, left: EmbraceTargets.Arm? = nil,
               right: EmbraceTargets.Arm? = nil) {
        let posed = body(pose, detail: detail), pelvisAt = posed.pelvis
        var delta = posed.delta
        var bend: [Int: simd_quatf] = [:]
        func skeleton(_ q: simd_quatd, _ bone: String) {
            guard let i = index[bone] else { return }
            delta[i] = self.delta(q, i)
        }

        var pose3 = forwardKinematics(delta: delta, pelvis: pelvisAt)

        // Arms: two-bone IK from where the posed chest puts the shoulders.
        let chestYaw = pose.torsoYaw
        let facing = HumanRetarget.forward(yaw: chestYaw)
        for (side, target) in [("l", left), ("r", right)] {
            let shoulder = SIMD3<Double>(Self.turn.act(pose3.position[index["upperarm_\(side)"]!]))
            let arm = target ?? EmbraceTargets.Arm(
                hand: shoulder + SIMD3(0, -0.97 * (rig.upperArm + rig.forearm), 0) + facing * 0.04,
                pole: -facing)
            let r = HumanRetarget.twoBone(root: shoulder, target: arm.hand, upper: rig.upperArm, lower: rig.forearm,
                                          pole: arm.pole)
            skeleton(HumanRetarget.armBone(from: shoulder, to: r.joint, shoulder: shoulder, elbow: r.joint, hand: r.end,
                                           chestYaw: chestYaw), "upperarm_\(side)")
            skeleton(HumanRetarget.armBone(from: r.joint, to: r.end, shoulder: shoulder, elbow: r.joint, hand: r.end,
                                           chestYaw: chestYaw), "lowerarm_\(side)")
            if let fingers = arm.fingers, let palm = arm.palm {
                skeleton(HumanRetarget.aim(down: fingers, forward: palm), "hand_\(side)")
            }
            // The fingers and thumb close by the arm's curl; with none they stay as the model was built.
            for (amount, bends) in [(arm.curl, fingerBends[side]), (arm.thumb, thumbBends[side])] where amount > 0 {
                for b in bends ?? [] { bend[b.joint] = simd_quatf(angle: Float(min(amount, 1)) * b.angle, axis: b.axis) }
            }
        }
        // The bind pose stands upright and the couple frame only turns it about y, so the skeleton's up is y.
        if detail.headYaw != 0 {
            for (bone, share) in Self.headTurnShares {
                guard let i = index[bone] else { continue }
                bend[i] = simd_quatf(angle: Float(detail.headYaw * share * .pi / 180), axis: SIMD3(0, 1, 0))
            }
        }
        pose3 = forwardKinematics(delta: delta, bend: bend, pelvis: pelvisAt)
        model.jointTransforms = pose3.local
        lastPosition = pose3.position
        lastRotation = pose3.rotation
        if skirt.isEnabled { shapeSkirt() }

        let arrowAt = FigureGeometry.torsoArrow(pose), axisAt = FigureGeometry.axis(pose)
        place(arrow, from: arrowAt.from, to: arrowAt.to)
        place(axis, from: axisAt.from, to: axisAt.to)
    }

    /// A bone's delta from rest for a world orientation `q` in the couple frame.
    private func delta(_ q: simd_quatd, _ i: Int) -> simd_quatf {
        let world = Self.float(q) * (aimInverse[i] ?? simd_quatf(ix: 0, iy: 0, iz: 0, r: 1))
        return Self.turn.inverse * world * Self.turn
    }

    /// Body bone deltas (pelvis, spine, legs, feet) for `pose`, and where the pelvis joint goes.
    private func body(_ pose: BodyPose, detail: PoseDetail) -> (delta: [Int: simd_quatf], pelvis: SIMD3<Float>) {
        var solved = HumanRetarget.solve(pose)
        solved.leftFoot = Self.pitched(solved.leftFoot, yaw: pose.leftFootYaw, degrees: detail.leftFootPitch)
        solved.rightFoot = Self.pitched(solved.rightFoot, yaw: pose.rightFootYaw, degrees: detail.rightFootPitch)
        var delta: [Int: simd_quatf] = [:]
        func skeleton(_ q: simd_quatd, _ bone: String) {
            guard let i = index[bone] else { return }
            delta[i] = self.delta(q, i)
        }
        skeleton(solved.hips, "pelvis")
        skeleton(solved.spineLower, "spine_01")
        skeleton(solved.spineMiddle, "spine_02")
        skeleton(solved.chest, "spine_03")
        skeleton(solved.leftThigh, "thigh_l")
        skeleton(solved.leftShin, "calf_l")
        skeleton(solved.leftFoot, "foot_l")
        skeleton(solved.rightThigh, "thigh_r")
        skeleton(solved.rightShin, "calf_r")
        skeleton(solved.rightFoot, "foot_r")
        // The pelvis joint sits a little off the hip line; carry its rest offset round with the hips.
        let hips = (pose.leftHip + pose.rightHip) / 2
        let restHips = (restPosition[index["thigh_l"]!] + restPosition[index["thigh_r"]!]) / 2
        let pelvis = index["pelvis"]!
        let offset = delta[pelvis]!.act(restPosition[pelvis] - restHips)
        return (delta, Self.turn.inverse.act(SIMD3<Float>(hips)) + offset)
    }

    /// Where this model's shoulder joints (the upper arm roots) land, in the couple frame, when its body is
    /// posed as `pose`: the real joints the arms reach from, for the embrace (DG-28). The arms hang from
    /// them and do not move them, so they can be read before the hand targets are chosen.
    func shoulders(for pose: BodyPose) -> Shoulders {
        let (delta, pelvisAt) = body(pose, detail: .neutral)
        let p = forwardKinematics(delta: delta, pelvis: pelvisAt).position
        func at(_ name: String) -> SIMD3<Double> { SIMD3<Double>(Self.turn.act(p[index[name]!])) }
        return Shoulders(left: at("upperarm_l"), right: at("upperarm_r"))
    }

    /// A foot's rotation turned about the foot's across axis (its right) by `degrees`: toes up when positive.
    static func pitched(_ q: simd_quatd, yaw: Double, degrees: Double) -> simd_quatd {
        guard degrees != 0 else { return q }
        let toes = HumanRetarget.forward(yaw: yaw)
        let across = simd_normalize(simd_cross(toes, SIMD3<Double>(0, 1, 0)))
        return simd_quatd(angle: degrees * .pi / 180, axis: across) * q
    }

    /// Local transforms and skeleton space positions with each driven bone turned by its delta from rest.
    /// A `bend` turns a joint against its parent instead: a rotation given in the bind pose's skeleton
    /// space, carried round with whatever the parent does.
    private func forwardKinematics(delta: [Int: simd_quatf], bend: [Int: simd_quatf] = [:],
                                   pelvis pelvisAt: SIMD3<Float>)
        -> (local: [Transform], position: [SIMD3<Float>], rotation: [simd_quatf]) {
        var local = rest
        var rotation = restRotation, position = restPosition
        let pelvis = index["pelvis"]
        for i in order {
            let pr = parent[i].map { rotation[$0] } ?? simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
            let pp = parent[i].map { position[$0] } ?? .zero
            if let d = delta[i] {
                rotation[i] = d * restRotation[i]
                local[i].rotation = pr.inverse * rotation[i]
            } else if let b = bend[i] {
                local[i].rotation = rest[i].rotation * (restRotation[i].inverse * b * restRotation[i])
                rotation[i] = pr * local[i].rotation
            } else {
                rotation[i] = pr * rest[i].rotation
            }
            if i == pelvis { local[i].translation = pr.inverse.act(pelvisAt - pp) }
            position[i] = pp + pr.act(local[i].translation)
        }
        return (local, position, rotation)
    }

    private func place(_ entity: ModelEntity, from a: SIMD3<Float>, to b: SIMD3<Float>) {
        let bone = FigureGeometry.bone(from: a, to: b)
        entity.transform = Transform(scale: SIMD3(1, max(bone.length, 0.001), 1), rotation: bone.orientation,
                                     translation: bone.position)
    }
}
