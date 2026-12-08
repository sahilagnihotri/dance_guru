import simd

/// World space orientations for a human skeleton, solved from a `BodyPose`.
///
/// The orientations are relative to a canonical rest pose: the figure stands facing -z (yaw 0 in the
/// couple frame), every leg bone hangs straight down (-y), and each foot lies flat pointing forward.
/// A model whose rest pose differs composes its own rest rotation on top, so this stays independent of
/// any particular model file.
public struct HumanSkeletonPose: Equatable, Sendable {
    public var hipsPosition: SIMD3<Double>
    /// The pelvis turns with the hip line, which may differ from the chest during dissociation.
    public var hips: simd_quatd
    /// The lower and middle spine: a third and two thirds of the turn from the hips to the chest, each also
    /// leaning by the full `BodyPose.torsoLean`, so the upper body pivots forward as one at the base of the
    /// spine.
    public var spineLower: simd_quatd
    public var spineMiddle: simd_quatd
    public var chest: simd_quatd
    public var leftThigh: simd_quatd
    public var leftShin: simd_quatd
    public var leftFoot: simd_quatd
    public var rightThigh: simd_quatd
    public var rightShin: simd_quatd
    public var rightFoot: simd_quatd
}

public enum HumanRetarget {
    /// The canonical rest directions: down along a bone, and the way the figure faces.
    public static let restDown = SIMD3<Double>(0, -1, 0)
    public static let restForward = SIMD3<Double>(0, 0, -1)

    /// Where toes point for a yaw in degrees, matching `BodyPose`'s convention.
    public static func forward(yaw: Double) -> SIMD3<Double> {
        let r = yaw * .pi / 180
        return SIMD3(-sin(r), 0, -cos(r))
    }

    /// A true mirror image for a human figure: x flips, every yaw turns the other way, and left and right
    /// swap, so the left leg still hangs from the left side of the pelvis. The mannequin's mirror keeps the
    /// names instead, which a rigged body cannot do without crossing its legs.
    public static func mirrored(_ b: BodyPose) -> BodyPose {
        func flip(_ p: SIMD3<Double>) -> SIMD3<Double> { SIMD3(-p.x, p.y, p.z) }
        func turn(_ yaw: Double) -> Double {
            let y = -yaw
            return y >= 180 ? y - 360 : y
        }
        return BodyPose(pelvis: flip(b.pelvis), torsoYaw: turn(b.torsoYaw),
                        leftHip: flip(b.rightHip), rightHip: flip(b.leftHip),
                        leftKnee: flip(b.rightKnee), rightKnee: flip(b.leftKnee),
                        leftFoot: flip(b.rightFoot), rightFoot: flip(b.leftFoot),
                        leftFootYaw: turn(b.rightFootYaw), rightFootYaw: turn(b.leftFootYaw), torsoLean: b.torsoLean)
    }

    /// The ballroom outside partner frame (DG-96, R5 in agent-notes/research-r13.md): the upper bodies stay in
    /// closed position while only the lower bodies turn, "Maintain upper body in Closed Position with slight
    /// left face lower body turn just enough to allow feet to step outside of partner's right side"
    /// (Armstrong, rounddancing.net/dance/articles/guest/armstrong/banjo&sidecar.html); "your upper body,
    /// still in hold, is facing your partner" (Kim Sheard); and in the open reverse turn with the lady
    /// outside she "will rotate upper body to R", "Left hand position should stay the same, do not slide hand
    /// pass Man's armpit" (dancecentral.info, open reverse turn). So where her chest is turned to her left of
    /// facing his, it turns to her right until it faces his squarely, as in closed position; her hips and legs
    /// stay as the solver placed them. Turned the other way, or in any other style or the open embrace,
    /// nothing changes. His chest is left as the step gives it: on his step 3 "The shoulders stop rotating"
    /// (Dance Central), which is the step data's.
    public static func closedPositionUpperBody(leader: BodyPose, follower: BodyPose, style: Style?,
                                               embrace: Embrace) -> BodyPose {
        guard style == .ballroomTango, embrace != .open else { return follower }
        // Facing his chest squarely is his yaw plus a half turn; yaw grows to the left (`forward(yaw:)`).
        var left = (follower.torsoYaw - (leader.torsoYaw + 180)).truncatingRemainder(dividingBy: 360)
        if left > 180 { left -= 360 } else if left < -180 { left += 360 }
        guard left > 0 else { return follower }
        var out = follower
        out.torsoYaw -= left
        return out
    }

    /// Expects an anatomical pose, with the left hip on the figure's left. Mirror with `mirrored(_:)`.
    public static func solve(_ b: BodyPose) -> HumanSkeletonPose {
        // The figure's right is the rest x axis, so the pelvis faces perpendicular to left hip to right hip.
        let across = b.rightHip - b.leftHip
        let hipsFacing = simd_normalize(SIMD3(across.z, 0, -across.x))
        // The pelvis tilts when one hip sits lower than the other: its right side points along the hip line
        // itself, so the model's hip joints land on both hips.
        let side = simd_normalize(across)
        let up = simd_cross(-hipsFacing, side)
        let hips = aim(down: -up, forward: hipsFacing), upright = aim(down: restDown, forward: forward(yaw: b.torsoYaw))
        let lean = leanRotation(b)
        return HumanSkeletonPose(
            hipsPosition: b.pelvis,
            hips: hips,
            spineLower: lean * simd_slerp(hips, upright, 1.0 / 3),
            spineMiddle: lean * simd_slerp(hips, upright, 2.0 / 3),
            chest: lean * upright,
            leftThigh: limb(from: b.leftHip, to: b.leftKnee, hip: b.leftHip, knee: b.leftKnee, ankle: b.leftFoot, toes: b.leftFootYaw),
            leftShin: limb(from: b.leftKnee, to: b.leftFoot, hip: b.leftHip, knee: b.leftKnee, ankle: b.leftFoot, toes: b.leftFootYaw),
            leftFoot: aim(down: restDown, forward: forward(yaw: b.leftFootYaw)),
            rightThigh: limb(from: b.rightHip, to: b.rightKnee, hip: b.rightHip, knee: b.rightKnee, ankle: b.rightFoot, toes: b.rightFootYaw),
            rightShin: limb(from: b.rightKnee, to: b.rightFoot, hip: b.rightHip, knee: b.rightKnee, ankle: b.rightFoot, toes: b.rightFootYaw),
            rightFoot: aim(down: restDown, forward: forward(yaw: b.rightFootYaw)))
    }

    /// The world rotation that leans the upper body forward by `b.torsoLean` degrees: about the axis across
    /// the chest, so the chest's up turns toward where it faces.
    public static func leanRotation(_ b: BodyPose) -> simd_quatd {
        let f = forward(yaw: b.torsoYaw)
        return simd_quatd(angle: b.torsoLean * .pi / 180, axis: simd_normalize(simd_cross(SIMD3(0, 1, 0), f)))
    }

    /// A leg bone hangs from `from` to `to`, and its front faces the way the knee bends. A straight leg
    /// has no bend, so it faces the way the toes point.
    static func limb(from: SIMD3<Double>, to: SIMD3<Double>, hip: SIMD3<Double>, knee: SIMD3<Double>,
                     ankle: SIMD3<Double>, toes yaw: Double) -> simd_quatd {
        let axis = simd_normalize(ankle - hip)
        // The knee's offset from the hip to ankle line is the way the leg bends.
        let bend = (knee - hip) - axis * simd_dot(knee - hip, axis)
        let front = simd_length(bend) > 0.002 ? simd_normalize(bend) : forward(yaw: yaw)
        return aim(down: to - from, forward: front)
    }

    /// The rotation taking `restDown` onto `down` and `restForward` onto `forward` made perpendicular to
    /// `down`. When the two are nearly parallel, falls back to the shortest arc.
    public static func aim(down: SIMD3<Double>, forward: SIMD3<Double>) -> simd_quatd {
        let d = simd_normalize(down)
        let f0 = forward - d * simd_dot(forward, d)
        guard simd_length(f0) > 1e-6 else { return simd_quatd(from: restDown, to: d) }
        let f = simd_normalize(f0)
        // Columns are where the rest x, y and z axes go. Rest y is up (-down), rest z is back (-forward).
        let y = -d, z = -f
        let x = simd_cross(y, z)
        return simd_quatd(simd_double3x3(columns: (x, y, z)))
    }
}
