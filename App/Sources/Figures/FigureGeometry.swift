import simd
import DanceGuruKit

enum CameraMode: String, CaseIterable, Identifiable {
    case top, side, orbit, myView
    var id: String { rawValue }

    var title: String {
        switch self {
        case .top: "Top"
        case .side: "Side"
        case .orbit: "Orbit"
        case .myView: "My view"
        }
    }
}

/// Where a mannequin's parts go, worked out from a solved `BodyPose`. Scene frame as in the solver:
/// y up, the floor plan's +y is -z. Yaw 0 faces -z and turns counterclockwise seen from above.
enum FigureGeometry {
    struct Bone: Equatable {
        /// Midpoint between the two joints.
        var position: SIMD3<Float>
        /// Rotates the +y axis onto the bone.
        var orientation: simd_quatf
        var length: Float
    }

    struct UpperBody: Equatable {
        var chest: SIMD3<Float>
        var head: SIMD3<Float>
        var leftShoulder: SIMD3<Float>
        var rightShoulder: SIMD3<Float>
    }

    struct Camera: Equatable {
        var position: SIMD3<Float>
        var target: SIMD3<Float>
    }

    static let chestAbovePelvis: Float = 0.45
    static let headAbovePelvis: Float = 0.7
    static let shoulderHalfWidth: Float = 0.19
    static let footLength: Float = 0.22

    static func float(_ v: SIMD3<Double>) -> SIMD3<Float> { SIMD3<Float>(v) }

    static func bone(from a: SIMD3<Float>, to b: SIMD3<Float>) -> Bone {
        let d = b - a
        let length = simd_length(d)
        let up = SIMD3<Float>(0, 1, 0)
        let orientation: simd_quatf
        if length < 1e-6 {
            orientation = simd_quatf(angle: 0, axis: up)
        } else {
            orientation = simd_quatf(from: up, to: d / length)
        }
        return Bone(position: (a + b) / 2, orientation: orientation, length: length)
    }

    /// Unit vector a dancer facing `degrees` looks along.
    static func forward(_ degrees: Double) -> SIMD3<Float> {
        let a = degrees * .pi / 180
        return SIMD3(Float(-sin(a)), 0, Float(-cos(a)))
    }

    /// Unit vector to the dancer's right.
    static func right(_ degrees: Double) -> SIMD3<Float> {
        let a = degrees * .pi / 180
        return SIMD3(Float(cos(a)), 0, Float(-sin(a)))
    }

    /// The tip of the foot: ahead of the ankle along its yaw, at the floor.
    static func toe(ankle: SIMD3<Float>, yaw: Double) -> SIMD3<Float> {
        var tip = ankle + forward(yaw) * footLength
        tip.y = 0.02
        return tip
    }

    static func upperBody(_ pose: BodyPose) -> UpperBody {
        let pelvis = float(pose.pelvis)
        let chest = pelvis + SIMD3(0, chestAbovePelvis, 0)
        let across = right(pose.torsoYaw) * shoulderHalfWidth
        return UpperBody(chest: chest, head: pelvis + SIMD3(0, headAbovePelvis, 0),
                         leftShoulder: chest - across, rightShoulder: chest + across)
    }

    static func camera(_ mode: CameraMode, orbitDegrees: Double, me: Role, leader: BodyPose,
                       follower: BodyPose) -> Camera {
        var centre = (float(leader.pelvis) + float(follower.pelvis)) / 2
        centre.y = 1.0
        switch mode {
        case .top:
            // A tiny offset keeps "up" defined when looking straight down.
            return Camera(position: centre + SIMD3(0, 3.5, 0.01), target: centre)
        case .side:
            return Camera(position: centre + SIMD3(2.6, 0.2, 0), target: centre)
        case .orbit:
            let a = Float(orbitDegrees * .pi / 180)
            return Camera(position: centre + SIMD3(2.6 * sin(a), 0.5, 2.6 * cos(a)), target: centre)
        case .myView:
            let mine = me == .leader ? leader : follower
            let partner = me == .leader ? follower : leader
            let eye = float(mine.pelvis) - forward(mine.torsoYaw) * 1.2 + SIMD3(0, 0.8, 0)
            var look = float(partner.pelvis)
            look.y = 1.0
            return Camera(position: eye, target: look)
        }
    }
}
