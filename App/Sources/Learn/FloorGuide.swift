import DanceGuruKit
import Foundation
import simd

/// Places one role's footprints life size on a real floor and says which to light as the step plays.
/// Floor plan: x right, y forward, metres, angles in degrees counterclockwise. RealityKit: x right, y up, -z forward.
enum FloorGuide {
    enum State: Equatable { case done, now, next, later }

    /// Prints sit this far above the detected floor so they never flicker into it.
    static let lift: Float = 0.003

    /// The print for the movement playing now is lit; the one after it is shown as next.
    static func states(_ prints: [FootprintLayout.Print], movementIndex: Int?) -> [State] {
        let now = movementIndex.map { $0 + 1 } ?? 0
        return prints.map { p in
            if p.number == now { .now }
            else if p.number < now { .done }
            else if p.number == now + 1 { .next }
            else { .later }
        }
    }

    static func world(_ p: SIMD2<Double>) -> SIMD3<Float> {
        SIMD3(Float(p.x), lift, -Float(p.y))
    }

    /// A plan angle as a turn about the floor's up axis.
    static func yaw(degrees: Double) -> simd_quatf {
        simd_quatf(angle: Float(degrees * .pi / 180), axis: SIMD3(0, 1, 0))
    }

    /// The turn that makes forward on the plan point the way the camera looks, flattened onto the floor.
    /// A camera looking straight down has no direction, so it gives no turn.
    static func anchorYaw(cameraForward f: SIMD3<Float>) -> Float {
        let flat = SIMD2(f.x, f.z)
        guard simd_length(flat) > 1e-3 else { return 0 }
        let n = simd_normalize(flat)
        return atan2(-n.x, -n.y)
    }
}
