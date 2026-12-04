import RealityKit
import simd
import DanceGuruKit

#if canImport(UIKit)
import UIKit
typealias PlatformColor = UIColor
#else
import AppKit
typealias PlatformColor = NSColor
#endif

/// A stylised dancer built from spheres, cylinders and boxes, posed from a solved `BodyPose`.
@MainActor
final class Mannequin {
    let root = Entity()
    private(set) var limbs: [Limb: ModelEntity] = [:]
    private(set) var joints: [Joint: ModelEntity] = [:]

    enum Limb: CaseIterable {
        case leftThigh, rightThigh, leftShin, rightShin, spine, neck, shoulders, leftFoot, rightFoot
        /// A short nose from the head the way the face looks.
        case face
        /// Teaching marks: where the chest faces, and the plumb line of the dancer's axis.
        case torsoArrow, axis
    }
    enum Joint: CaseIterable { case head, pelvis, leftKnee, rightKnee, leftAnkle, rightAnkle }

    /// Warm for the viewer's own role, grey for the partner.
    static let mineColour = PlatformColor(red: 0.93, green: 0.45, blue: 0.22, alpha: 1)
    static let partnerColour = PlatformColor(white: 0.62, alpha: 1)

    static let axisColour = PlatformColor(red: 0.35, green: 0.75, blue: 0.95, alpha: 1)

    private(set) var highlighted: Bool

    init(highlighted: Bool) {
        self.highlighted = highlighted
        let material = Self.bodyMaterial(highlighted)
        for limb in Limb.allCases {
            let mesh: MeshResource
            switch limb {
            case .leftFoot, .rightFoot:
                mesh = .generateBox(size: SIMD3(0.09, 1, 0.05), cornerRadius: 0.02)
            case .spine:
                mesh = .generateCylinder(height: 1, radius: 0.11)
            case .shoulders:
                mesh = .generateCylinder(height: 1, radius: 0.05)
            case .face:
                mesh = .generateCylinder(height: 1, radius: 0.03)
            case .torsoArrow:
                mesh = .generateCylinder(height: 1, radius: 0.02)
            case .axis:
                mesh = .generateCylinder(height: 1, radius: 0.008)
            default:
                mesh = .generateCylinder(height: 1, radius: 0.045)
            }
            let entity = ModelEntity(mesh: mesh, materials: [limb == .axis ? Self.axisMaterial : material])
            root.addChild(entity)
            limbs[limb] = entity
        }
        for joint in Joint.allCases {
            let radius: Float = joint == .head ? 0.11 : joint == .pelvis ? 0.12 : 0.05
            let entity = ModelEntity(mesh: .generateSphere(radius: radius), materials: [material])
            root.addChild(entity)
            joints[joint] = entity
        }
    }

    private static func bodyMaterial(_ highlighted: Bool) -> SimpleMaterial {
        SimpleMaterial(color: highlighted ? mineColour : partnerColour, isMetallic: false)
    }

    private static let axisMaterial = SimpleMaterial(color: axisColour, isMetallic: false)

    /// Recolour when the viewer switches role, without rebuilding the figure.
    func setHighlighted(_ on: Bool) {
        guard on != highlighted else { return }
        highlighted = on
        let material = Self.bodyMaterial(on)
        for (limb, entity) in limbs where limb != .axis { entity.model?.materials = [material] }
        for entity in joints.values { entity.model?.materials = [material] }
    }

    /// Show or hide the torso arrow and axis line.
    func showMarks(_ on: Bool) {
        limbs[.torsoArrow]?.isEnabled = on
        limbs[.axis]?.isEnabled = on
    }

    /// Poses the figure. `detail` pitches each foot and turns the face from the chest (mirror it with
    /// `mirroredKeepingNames` alongside `FigureGeometry.mirrored`).
    func apply(_ pose: BodyPose, detail: PoseDetail = .neutral) {
        let f = FigureGeometry.float
        let upper = FigureGeometry.upperBody(pose)
        place(.leftThigh, from: f(pose.leftHip), to: f(pose.leftKnee))
        place(.rightThigh, from: f(pose.rightHip), to: f(pose.rightKnee))
        place(.leftShin, from: f(pose.leftKnee), to: f(pose.leftFoot))
        place(.rightShin, from: f(pose.rightKnee), to: f(pose.rightFoot))
        place(.spine, from: f(pose.pelvis), to: upper.chest)
        place(.neck, from: upper.chest, to: upper.head)
        place(.shoulders, from: upper.leftShoulder, to: upper.rightShoulder)
        place(.leftFoot, from: f(pose.leftFoot), to: FigureGeometry.toe(ankle: f(pose.leftFoot), yaw: pose.leftFootYaw,
                                                                         pitch: detail.leftFootPitch))
        place(.rightFoot, from: f(pose.rightFoot), to: FigureGeometry.toe(ankle: f(pose.rightFoot), yaw: pose.rightFootYaw,
                                                                           pitch: detail.rightFootPitch))
        let arrow = FigureGeometry.torsoArrow(pose), axis = FigureGeometry.axis(pose)
        place(.torsoArrow, from: arrow.from, to: arrow.to)
        place(.axis, from: axis.from, to: axis.to)
        joints[.head]?.position = upper.head
        place(.face, from: upper.head, to: FigureGeometry.face(head: upper.head, torsoYaw: pose.torsoYaw,
                                                               headYaw: detail.headYaw))
        joints[.pelvis]?.position = f(pose.pelvis)
        joints[.leftKnee]?.position = f(pose.leftKnee)
        joints[.rightKnee]?.position = f(pose.rightKnee)
        joints[.leftAnkle]?.position = f(pose.leftFoot)
        joints[.rightAnkle]?.position = f(pose.rightFoot)
    }

    /// Unit-height meshes stretched along y to span the two points.
    private func place(_ limb: Limb, from a: SIMD3<Float>, to b: SIMD3<Float>) {
        guard let entity = limbs[limb] else { return }
        let bone = FigureGeometry.bone(from: a, to: b)
        entity.transform = Transform(scale: SIMD3(1, max(bone.length, 0.001), 1), rotation: bone.orientation,
                                     translation: bone.position)
    }
}
