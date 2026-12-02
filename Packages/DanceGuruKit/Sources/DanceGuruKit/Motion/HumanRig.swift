import simd

/// The measurements of a rigged human model that the retarget needs, in metres. The app reads them from
/// the loaded skeleton; the defaults are the bundled Quaternius models, so the package tests use real
/// proportions and the app can check that the files it loads still match.
public struct HumanRig: Equatable, Sendable {
    public var thigh: Double
    public var shin: Double
    /// Half the distance between the hip joints.
    public var hipHalfWidth: Double
    /// Ankle joint height above the floor when standing in the rest pose.
    public var ankleHeight: Double
    /// Shoulder joints (upper arm roots) above the hip joints, and half the distance between them.
    public var shoulderHeight: Double
    public var shoulderHalfWidth: Double
    public var upperArm: Double
    public var forearm: Double

    public init(thigh: Double, shin: Double, hipHalfWidth: Double, ankleHeight: Double, shoulderHeight: Double,
                shoulderHalfWidth: Double, upperArm: Double, forearm: Double) {
        self.thigh = thigh
        self.shin = shin
        self.hipHalfWidth = hipHalfWidth
        self.ankleHeight = ankleHeight
        self.shoulderHeight = shoulderHeight
        self.shoulderHalfWidth = shoulderHalfWidth
        self.upperArm = upperArm
        self.forearm = forearm
    }

    /// `HumanLeader.usdz` (Quaternius Superhero_Male_FullBody).
    public static let leader = HumanRig(thigh: 0.429, shin: 0.459, hipHalfWidth: 0.114, ankleHeight: 0.086,
                                        shoulderHeight: 0.484, shoulderHalfWidth: 0.212, upperArm: 0.251,
                                        forearm: 0.243)
    /// `HumanFollower.usdz` (Quaternius Superhero_Female_FullBody).
    public static let follower = HumanRig(thigh: 0.410, shin: 0.466, hipHalfWidth: 0.111, ankleHeight: 0.071,
                                          shoulderHeight: 0.474, shoulderHalfWidth: 0.152, upperArm: 0.240,
                                          forearm: 0.249)

    public static func `for`(_ role: Role) -> HumanRig { role == .leader ? .leader : .follower }
}

/// Where each partner's hands go in a close embrace, in the couple frame.
public struct EmbraceTargets: Equatable, Sendable {
    public struct Arm: Equatable, Sendable {
        public var hand: SIMD3<Double>
        /// The way the elbow points, for the two-bone IK.
        public var pole: SIMD3<Double>

        public init(hand: SIMD3<Double>, pole: SIMD3<Double>) {
            self.hand = hand
            self.pole = pole
        }
    }

    public var leaderLeft: Arm
    public var leaderRight: Arm
    public var followerLeft: Arm
    public var followerRight: Arm

    public init(leaderLeft: Arm, leaderRight: Arm, followerLeft: Arm, followerRight: Arm) {
        self.leaderLeft = leaderLeft
        self.leaderRight = leaderRight
        self.followerLeft = followerLeft
        self.followerRight = followerRight
    }
}

extension HumanRetarget {
    /// The solver's pose fitted to a model's own proportions: the body moves up or down so the model's
    /// ankles sit at the solver's ankle marks, the hips spread to the model's width, and each knee is
    /// solved again for the model's thigh and shin, bending the way the solver bent it. The feet stay on
    /// the step's marks: where the model's legs are too short to reach, the body sinks until they do.
    public static func refit(_ b: BodyPose, to rig: HumanRig, solverAnkleHeight: Double) -> BodyPose {
        let lift = SIMD3<Double>(0, rig.ankleHeight - solverAnkleHeight, 0)
        var mid = (b.leftHip + b.rightHip) / 2 + lift
        var across = b.rightHip - b.leftHip
        across.y = 0
        if simd_length(across) < 1e-9 {
            let r = b.torsoYaw * .pi / 180
            across = SIMD3(cos(r), 0, -sin(r))
        }
        across = simd_normalize(across) * rig.hipHalfWidth
        // A model with shorter legs than the solver's sinks just enough for both feet to reach their marks.
        let reach = 0.998 * (rig.thigh + rig.shin)
        for (hip, ankle) in [(mid - across, b.leftFoot + lift), (mid + across, b.rightFoot + lift)] {
            let flat = simd_length(SIMD2(hip.x - ankle.x, hip.z - ankle.z))
            mid.y = min(mid.y, ankle.y + max(0, reach * reach - flat * flat).squareRoot())
        }
        let leftHip = mid - across, rightHip = mid + across

        func leg(hip: SIMD3<Double>, old: (hip: SIMD3<Double>, knee: SIMD3<Double>, ankle: SIMD3<Double>), yaw: Double)
            -> (knee: SIMD3<Double>, ankle: SIMD3<Double>) {
            let oldHip = old.hip + lift, oldKnee = old.knee + lift, ankle = old.ankle + lift
            let axis = simd_normalize(ankle - hip)
            var bend = (oldKnee - oldHip) - axis * simd_dot(oldKnee - oldHip, axis)
            if simd_length(bend) < 1e-4 { bend = forward(yaw: yaw) }
            let r = twoBone(root: hip, target: ankle, upper: rig.thigh, lower: rig.shin, pole: bend)
            return (r.joint, r.end)
        }
        let l = leg(hip: leftHip, old: (b.leftHip, b.leftKnee, b.leftFoot), yaw: b.leftFootYaw)
        let r = leg(hip: rightHip, old: (b.rightHip, b.rightKnee, b.rightFoot), yaw: b.rightFootYaw)
        return BodyPose(pelvis: mid, torsoYaw: b.torsoYaw, leftHip: leftHip, rightHip: rightHip,
                        leftKnee: l.knee, rightKnee: r.knee, leftFoot: l.ankle, rightFoot: r.ankle,
                        leftFootYaw: b.leftFootYaw, rightFootYaw: b.rightFootYaw)
    }

    /// Two-bone IK: the middle joint and the end, with the middle joint pushed toward `pole`. A target out
    /// of reach is pulled toward the root along the same line, leaving the chain just short of straight.
    public static func twoBone(root: SIMD3<Double>, target: SIMD3<Double>, upper: Double, lower: Double,
                               pole: SIMD3<Double>) -> (joint: SIMD3<Double>, end: SIMD3<Double>) {
        var leg = target - root
        var length = simd_length(leg)
        let reach = 0.999 * (upper + lower)
        let shortest = abs(upper - lower) + 1e-3
        if length < 1e-9 { leg = SIMD3(0, -1, 0); length = shortest }
        let axis = simd_normalize(leg)
        length = min(max(length, shortest), reach)
        let end = root + axis * length
        let along = (upper * upper - lower * lower + length * length) / (2 * length)
        let out = max(0, upper * upper - along * along).squareRoot()
        var side = pole - axis * simd_dot(pole, axis)
        if simd_length(side) < 1e-9 {
            // Any direction square to the bone will do when the pole runs along it.
            let helper: SIMD3<Double> = abs(axis.y) < 0.9 ? SIMD3(0, 1, 0) : SIMD3(0, 0, -1)
            side = simd_cross(axis, helper)
        }
        return (root + axis * along + simd_normalize(side) * out, end)
    }

    /// Shoulder positions estimated from a pose and a rig: above the hip line, across the chest's yaw.
    public static func shoulders(_ b: BodyPose, rig: HumanRig) -> (left: SIMD3<Double>, right: SIMD3<Double>) {
        let r = b.torsoYaw * .pi / 180
        let right = SIMD3<Double>(cos(r), 0, -sin(r)) * rig.shoulderHalfWidth
        let centre = (b.leftHip + b.rightHip) / 2 + SIMD3(0, rig.shoulderHeight, 0)
        return (centre - right, centre + right)
    }

    /// Close embrace hand targets from both partners' anatomical poses (not mirrored):
    /// - the leader's left hand holds the follower's right, out beside the leader's left shoulder;
    /// - the leader's right hand rests on the follower's left shoulder blade;
    /// - the follower's left hand rests on the leader's right shoulder blade, the arm over the leader's.
    public static func embrace(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig = .leader,
                               followerRig: HumanRig = .follower) -> EmbraceTargets {
        let up = SIMD3<Double>(0, 1, 0)
        let ls = shoulders(leader, rig: leaderRig), fs = shoulders(follower, rig: followerRig)
        let lf = forward(yaw: leader.torsoYaw), ff = forward(yaw: follower.torsoYaw)
        let lRight = simd_cross(lf, up), fRight = simd_cross(ff, up)

        // Joined hands: between the two held shoulders, out to the leader's left, a little below them.
        var joined = (ls.left + fs.right) / 2 - lRight * 0.12
        joined.y = min(ls.left.y, fs.right.y) - 0.02
        // Each hand rests on a shoulder blade, and slides across the partner's back toward the middle when
        // the partner travels round and the blade goes out of reach, as a real embrace gives in ochos.
        let followerBack = onBack(of: follower, rig: followerRig, below: 0.08, blade: -35,
                                  from: ls.right, reach: leaderRig.upperArm + leaderRig.forearm)
        let leaderBack = onBack(of: leader, rig: leaderRig, below: 0.04, blade: 35,
                                from: fs.left, reach: followerRig.upperArm + followerRig.forearm)
        return EmbraceTargets(
            leaderLeft: .init(hand: joined, pole: -up - lRight * 0.5 - lf * 0.3),
            leaderRight: .init(hand: followerBack, pole: lRight - up * 0.6),
            followerLeft: .init(hand: leaderBack, pole: -fRight + up * 0.2),
            followerRight: .init(hand: joined, pole: -up + fRight * 0.5 - ff * 0.3))
    }

    /// The back's surface at chest height, as an ellipse round the spine, measured in degrees from the
    /// middle of the back (positive toward the dancer's right). Starts at `blade` and slides toward the
    /// middle and on round to the side, no further than 90 degrees, until `from` can reach it.
    static let backHalfWidth = 0.17, backHalfDepth = 0.11

    static func onBack(of b: BodyPose, rig: HumanRig, below: Double, blade: Double, from shoulder: SIMD3<Double>,
                       reach: Double) -> SIMD3<Double> {
        let f = forward(yaw: b.torsoYaw), right = simd_cross(f, SIMD3(0, 1, 0))
        let centre = (b.leftHip + b.rightHip) / 2 + SIMD3(0, rig.shoulderHeight - below, 0)
        func point(_ degrees: Double) -> SIMD3<Double> {
            let a = degrees * .pi / 180
            return centre - f * (backHalfDepth * cos(a)) + right * (backHalfWidth * sin(a))
        }
        let limit = 0.97 * reach
        // Nearest angle to the blade that is in reach, trying both directions a degree at a time.
        var best = point(blade), bestMiss = simd_distance(shoulder, best) - limit
        guard bestMiss > 0 else { return best }
        for step in 1...120 {
            for degrees in [blade + Double(step), blade - Double(step)] where abs(degrees) <= 90 {
                let p = point(degrees), miss = simd_distance(shoulder, p) - limit
                if miss <= 0 { return p }
                if miss < bestMiss { best = p; bestMiss = miss }
            }
        }
        return best
    }

    /// An arm bone's world orientation: it hangs from `from` to `to`, and its front faces the way the hand
    /// swings when the elbow bends, which is away from where the elbow points. A straight arm keeps the
    /// chest's forward.
    public static func armBone(from: SIMD3<Double>, to: SIMD3<Double>, shoulder: SIMD3<Double>,
                               elbow: SIMD3<Double>, hand: SIMD3<Double>, chestYaw: Double) -> simd_quatd {
        let axis = simd_normalize(hand - shoulder)
        let bend = (elbow - shoulder) - axis * simd_dot(elbow - shoulder, axis)
        let front = simd_length(bend) > 0.002 ? -simd_normalize(bend) : forward(yaw: chestYaw)
        return aim(down: to - from, forward: front)
    }
}
