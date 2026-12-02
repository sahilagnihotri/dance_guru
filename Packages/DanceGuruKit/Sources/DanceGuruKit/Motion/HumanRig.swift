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
    /// The base of the spine (the lower spine joint) above the hip joints: where the upper body pivots when
    /// it leans (`BodyPose.torsoLean`).
    public var leanPivot: Double

    public init(thigh: Double, shin: Double, hipHalfWidth: Double, ankleHeight: Double, shoulderHeight: Double,
                shoulderHalfWidth: Double, upperArm: Double, forearm: Double, leanPivot: Double) {
        self.thigh = thigh
        self.shin = shin
        self.hipHalfWidth = hipHalfWidth
        self.ankleHeight = ankleHeight
        self.shoulderHeight = shoulderHeight
        self.shoulderHalfWidth = shoulderHalfWidth
        self.upperArm = upperArm
        self.forearm = forearm
        self.leanPivot = leanPivot
    }

    /// `HumanLeader.usdz` (Quaternius Superhero_Male_FullBody).
    public static let leader = HumanRig(thigh: 0.429, shin: 0.459, hipHalfWidth: 0.114, ankleHeight: 0.086,
                                        shoulderHeight: 0.484, shoulderHalfWidth: 0.212, upperArm: 0.251,
                                        forearm: 0.243, leanPivot: 0.101)
    /// `HumanFollower.usdz` (Quaternius Superhero_Female_FullBody).
    public static let follower = HumanRig(thigh: 0.410, shin: 0.466, hipHalfWidth: 0.111, ankleHeight: 0.071,
                                          shoulderHeight: 0.474, shoulderHalfWidth: 0.152, upperArm: 0.240,
                                          forearm: 0.249, leanPivot: 0.111)

    public static func `for`(_ role: Role) -> HumanRig { role == .leader ? .leader : .follower }
}

/// Where each partner's hands go in the embrace, in the couple frame.
public struct EmbraceTargets: Equatable, Sendable {
    public struct Arm: Equatable, Sendable {
        /// The wrist.
        public var hand: SIMD3<Double>
        /// The way the elbow points, for the two-bone IK.
        public var pole: SIMD3<Double>
        /// Wrist to fingertips, and the way the palm faces. Nil leaves the hand in line with the forearm.
        public var fingers: SIMD3<Double>?
        public var palm: SIMD3<Double>?

        public init(hand: SIMD3<Double>, pole: SIMD3<Double>, fingers: SIMD3<Double>? = nil,
                    palm: SIMD3<Double>? = nil) {
            self.hand = hand
            self.pole = pole
            self.fingers = fingers
            self.palm = palm
        }

        /// Reflected across x. A reflected left arm is a right arm, so swap sides as well (see
        /// `EmbraceTargets.mirrored`).
        public var reflected: Arm {
            func flip(_ v: SIMD3<Double>) -> SIMD3<Double> { SIMD3(-v.x, v.y, v.z) }
            return Arm(hand: flip(hand), pole: flip(pole), fingers: fingers.map(flip), palm: palm.map(flip))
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

    /// A straight blend from `a` (t 0) to `b` (t 1), t clamped to 0...1. Hands and poles move in a line;
    /// fingers and palm turn with them and stay unit length. Where one side has no fingers or palm, the
    /// nearer end's value is used.
    public static func blend(_ a: EmbraceTargets, _ b: EmbraceTargets, _ t: Double) -> EmbraceTargets {
        if t <= 0 { return a }
        if t >= 1 { return b }
        func mix(_ p: SIMD3<Double>, _ q: SIMD3<Double>) -> SIMD3<Double> { p + (q - p) * t }
        func dir(_ p: SIMD3<Double>?, _ q: SIMD3<Double>?) -> SIMD3<Double>? {
            guard let p, let q else { return t < 0.5 ? p : q }
            let m = mix(p, q)
            return simd_length(m) > 1e-6 ? simd_normalize(m) : (t < 0.5 ? p : q)
        }
        func arm(_ x: Arm, _ y: Arm) -> Arm {
            Arm(hand: mix(x.hand, y.hand), pole: mix(x.pole, y.pole), fingers: dir(x.fingers, y.fingers),
                palm: dir(x.palm, y.palm))
        }
        return EmbraceTargets(leaderLeft: arm(a.leaderLeft, b.leaderLeft), leaderRight: arm(a.leaderRight, b.leaderRight),
                              followerLeft: arm(a.followerLeft, b.followerLeft),
                              followerRight: arm(a.followerRight, b.followerRight))
    }

    /// The targets for a mirrored couple (`HumanRetarget.mirrored` poses): each arm reflected, left and
    /// right swapped.
    public var mirrored: EmbraceTargets {
        EmbraceTargets(leaderLeft: leaderRight.reflected, leaderRight: leaderLeft.reflected,
                       followerLeft: followerRight.reflected, followerRight: followerLeft.reflected)
    }
}

extension HumanRetarget {
    /// The solver's pose fitted to a model's own proportions: the body moves up or down so the model's
    /// ankles sit at the solver's ankle marks, each hip's height above the ankles scales with the model's leg
    /// length so its knees bend as much as the solver's, the hips spread to the model's width, and each knee
    /// is solved again for the model's thigh and shin, bending the way the solver bent it. The feet stay on
    /// the step's marks: where the model's legs are too short to reach, that hip sinks until they do, and the
    /// other comes down with it so the hips stay within `hipDrop` of level.
    public static func refit(_ b: BodyPose, to rig: HumanRig, solverAnkleHeight: Double,
                             solverLeg: Double = BodyDimensions.default.thigh + BodyDimensions.default.shin,
                             hipDrop: Double = BodyDimensions.default.hipDrop) -> BodyPose {
        let lift = SIMD3<Double>(0, rig.ankleHeight - solverAnkleHeight, 0)
        let scale = (rig.thigh + rig.shin) / solverLeg
        var mid = (b.leftHip + b.rightHip) / 2
        mid.y = 0
        var across = b.rightHip - b.leftHip
        across.y = 0
        if simd_length(across) < 1e-9 {
            let r = b.torsoYaw * .pi / 180
            across = SIMD3(cos(r), 0, -sin(r))
        }
        across = simd_normalize(across)
        // A model with shorter legs than the solver's sinks just enough for both feet to reach their marks.
        let reach = 0.998 * (rig.thigh + rig.shin)
        func height(_ hip: SIMD3<Double>, _ ankle: SIMD3<Double>, solved: Double) -> Double {
            let flat = simd_length(SIMD2(hip.x - ankle.x, hip.z - ankle.z))
            let tallest = ankle.y + max(0, reach * reach - flat * flat).squareRoot()
            return min(rig.ankleHeight + (solved - solverAnkleHeight) * scale, tallest)
        }
        let w = rig.hipHalfWidth
        let (leftY, rightY) = CouplePoseSolver.levelled(
            height(mid - across * w, b.leftFoot + lift, solved: b.leftHip.y),
            height(mid + across * w, b.rightFoot + lift, solved: b.rightHip.y), drop: hipDrop * scale)
        // The hip joints stay their width apart when one sits lower than the other.
        let half = max(0, w * w - (rightY - leftY) * (rightY - leftY) / 4).squareRoot()
        let leftHip = mid - across * half + SIMD3(0, leftY, 0), rightHip = mid + across * half + SIMD3(0, rightY, 0)
        mid = (leftHip + rightHip) / 2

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
                        leftFootYaw: b.leftFootYaw, rightFootYaw: b.rightFootYaw, torsoLean: b.torsoLean)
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

    /// A point on the upper body, given as it would be standing upright, moved by the pose's lean: turned
    /// about the base of the spine by `leanRotation`.
    static func leaned(_ upright: SIMD3<Double>, _ b: BodyPose, rig: HumanRig) -> SIMD3<Double> {
        guard b.torsoLean != 0 else { return upright }
        let pivot = (b.leftHip + b.rightHip) / 2 + SIMD3(0, rig.leanPivot, 0)
        return pivot + leanRotation(b).act(upright - pivot)
    }

    /// Shoulder positions estimated from a pose and a rig: above the hip line, across the chest's yaw, leaned
    /// forward with the chest.
    public static func shoulders(_ b: BodyPose, rig: HumanRig) -> (left: SIMD3<Double>, right: SIMD3<Double>) {
        let r = b.torsoYaw * .pi / 180
        let right = SIMD3<Double>(cos(r), 0, -sin(r)) * rig.shoulderHalfWidth
        let centre = (b.leftHip + b.rightHip) / 2 + SIMD3(0, rig.shoulderHeight, 0)
        return (leaned(centre - right, b, rig: rig), leaned(centre + right, b, rig: rig))
    }

    /// Close embrace hand targets from both partners' anatomical poses (not mirrored):
    /// - the leader's left hand holds the follower's right, palm to palm, out to the leader's left at about
    ///   shoulder height, both elbows down;
    /// - the leader's right arm wraps round the follower's left side, the hand flat below her left shoulder
    ///   blade with the fingers toward her spine;
    /// - the follower's left arm lies over the leader's right, the hand flat on his right shoulder blade.
    /// Each wrist sits a hand's thickness off the back, so the palm rests on it rather than in it.
    ///
    /// `kind` picks the hold. Close and V share these targets: the V comes from the torso angles and the
    /// follower's offset in the step data, and its close side is the close embrace hold. Open uses
    /// `openEmbrace`.
    public static func embrace(_ kind: Embrace = .close, leader: BodyPose, follower: BodyPose,
                               leaderRig: HumanRig = .leader, followerRig: HumanRig = .follower) -> EmbraceTargets {
        if kind == .open {
            return openEmbrace(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig)
        }
        let up = SIMD3<Double>(0, 1, 0)
        let lf = forward(yaw: leader.torsoYaw), ff = forward(yaw: follower.torsoYaw)
        let lRight = simd_cross(lf, up), fRight = simd_cross(ff, up)
        let joined = joinedHands(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig)
        let ls = shoulders(leader, rig: leaderRig), fs = shoulders(follower, rig: followerRig)
        let followerBack = onBack(of: follower, rig: followerRig, below: 0.15, blade: -55,
                                  from: ls.right, reach: leaderRig.upperArm + leaderRig.forearm)
        let leaderBack = onBack(of: leader, rig: leaderRig, below: 0.08, blade: 70,
                                from: fs.left, reach: followerRig.upperArm + followerRig.forearm)
        return EmbraceTargets(
            leaderLeft: joined.leader,
            leaderRight: .init(hand: followerBack.wrist, pole: lRight * 1.2 - up * 0.5 + lf * 0.2,
                               fingers: followerBack.fingers, palm: followerBack.palm),
            followerLeft: .init(hand: leaderBack.wrist, pole: -fRight * 1.3 + up * 0.25 - ff * 0.1,
                                fingers: leaderBack.fingers, palm: leaderBack.palm),
            followerRight: joined.follower)
    }

    /// Open embrace hand targets: the chests apart, so
    /// - the leader's right hand rests on the follower's left shoulder blade, higher and further round
    ///   toward her side than in close embrace because the arm cannot wrap as far;
    /// - the follower's left hand rests on the outside of the leader's right upper arm, a little below the
    ///   shoulder, palm on the arm and fingers toward his back;
    /// - the joined hands as in close embrace, which places them further forward between the partners as
    ///   the space grows.
    /// The drawing values (blade angle, height, where on the upper arm) are chosen from the reach tests and
    /// renders, not taken from a teacher.
    static func openEmbrace(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig,
                            followerRig: HumanRig) -> EmbraceTargets {
        let up = SIMD3<Double>(0, 1, 0)
        let lf = forward(yaw: leader.torsoYaw), ff = forward(yaw: follower.torsoYaw)
        let lRight = simd_cross(lf, up), fRight = simd_cross(ff, up)
        let joined = joinedHands(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig)
        let ls = shoulders(leader, rig: leaderRig)
        let followerBack = onBack(of: follower, rig: followerRig, below: openBladeBelow, blade: openBladeAngle,
                                  from: ls.right, reach: leaderRig.upperArm + leaderRig.forearm)
        let leaderRight = EmbraceTargets.Arm(hand: followerBack.wrist, pole: lRight * 1.2 - up * 0.6 + lf * 0.1,
                                             fingers: followerBack.fingers, palm: followerBack.palm)
        // Where the leader's right upper arm actually lies, from the same two-bone solve the figure uses.
        let elbow = twoBone(root: ls.right, target: leaderRight.hand, upper: leaderRig.upperArm,
                            lower: leaderRig.forearm, pole: leaderRight.pole).joint
        let along = simd_normalize(elbow - ls.right)
        let point = ls.right + along * (leaderRig.upperArm * openUpperArmFraction)
        // Outside of the arm: away from his body (his right) and up, square to the bone.
        var outside = lRight + up * 0.5
        outside -= along * simd_dot(outside, along)
        outside = simd_normalize(outside)
        let wrist = point + outside * (upperArmRadius + handThickness)
        // The fingers lie along the outside of the arm toward his back.
        var fingers = -lf - outside * simd_dot(-lf, outside)
        fingers = simd_length(fingers) > 1e-6 ? simd_normalize(fingers) : along
        return EmbraceTargets(
            leaderLeft: joined.leader,
            leaderRight: leaderRight,
            followerLeft: .init(hand: wrist, pole: -fRight * 1.0 - up * 0.6, fingers: fingers, palm: -outside),
            followerRight: joined.follower)
    }

    /// Open embrace drawing values: the blade angle and how far below the shoulder line the leader's hand
    /// rests, and how far down the leader's upper arm the follower's hand rests, as a fraction of its length.
    static let openBladeAngle = -60.0, openBladeBelow = 0.06, openUpperArmFraction = 0.35
    /// Upper arm bone to the skin, for resting a hand on it.
    static let upperArmRadius = 0.045

    /// Shoulder to shoulder distances across the couple: the leader's right to the follower's left (the
    /// closed side) and the leader's left to the follower's right (the open side). Measures how far apart
    /// the chests are and how open the V is.
    public static func chestGaps(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig = .leader,
                                 followerRig: HumanRig = .follower) -> (closedSide: Double, openSide: Double) {
        let ls = shoulders(leader, rig: leaderRig), fs = shoulders(follower, rig: followerRig)
        return (simd_distance(ls.right, fs.left), simd_distance(ls.left, fs.right))
    }

    /// The joined hands, the same for every embrace.
    static func joinedHands(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig, followerRig: HumanRig)
        -> (leader: EmbraceTargets.Arm, follower: EmbraceTargets.Arm) {
        let up = SIMD3<Double>(0, 1, 0)
        let ls = shoulders(leader, rig: leaderRig), fs = shoulders(follower, rig: followerRig)
        let lf = forward(yaw: leader.torsoYaw), ff = forward(yaw: follower.torsoYaw)
        let lRight = simd_cross(lf, up), fRight = simd_cross(ff, up)

        // Joined hands: out to the leader's left of his left shoulder and partway toward the follower, the
        // wrists a little below shoulder height, fingers up and leaning out, palms pressed together across the
        // line between the partners.
        let between = fs.right - ls.left
        var toward = SIMD3(between.x, 0, between.z)
        toward = simd_length(toward) > 1e-6 ? simd_normalize(toward) : lf
        let ahead = min(max(simd_dot(between, lf) * 0.5, 0.05), 0.25)
        var joined = ls.left - lRight * 0.15 + lf * ahead
        joined.y = min(ls.left.y, fs.right.y) - 0.1
        let fingersUp = simd_normalize(up - lRight * 0.35)
        return (.init(hand: joined - toward * 0.015, pole: -up - lRight * 0.6 - lf * 0.2, fingers: fingersUp,
                      palm: toward),
                .init(hand: joined + toward * 0.015, pole: -up + fRight * 0.6 - ff * 0.2, fingers: fingersUp,
                      palm: -toward))
    }

    /// The back's surface at chest height, as an ellipse round the spine, measured in degrees from the
    /// middle of the back (positive toward the dancer's right).
    static let backHalfWidth = 0.17, backHalfDepth = 0.11
    /// Wrist centre to palm surface.
    static let handThickness = 0.03

    /// Where a hand rests on `b`'s back: starts at `blade` degrees and slides along the back, no further than
    /// 90 degrees either way, until `from` can reach it, as a real embrace gives when the partner travels
    /// round. The fingers point along the back toward the spine and the palm faces the body.
    static func onBack(of b: BodyPose, rig: HumanRig, below: Double, blade: Double, from shoulder: SIMD3<Double>,
                       reach: Double) -> (wrist: SIMD3<Double>, fingers: SIMD3<Double>, palm: SIMD3<Double>) {
        // Sliding round is not always enough when the partner travels far: then the hand rides higher too.
        var best = onBack(of: b, rig: rig, below: below, blade: blade, from: shoulder, reach: reach, slideOnly: ())
        var height = below
        while best.miss > 0 && height > 0 {
            height = max(0, height - 0.03)
            let next = onBack(of: b, rig: rig, below: height, blade: blade, from: shoulder, reach: reach, slideOnly: ())
            if next.miss < best.miss { best = next }
        }
        return (best.wrist, best.fingers, best.palm)
    }

    private static func onBack(of b: BodyPose, rig: HumanRig, below: Double, blade: Double, from shoulder: SIMD3<Double>,
                               reach: Double, slideOnly: Void)
        -> (wrist: SIMD3<Double>, fingers: SIMD3<Double>, palm: SIMD3<Double>, miss: Double) {
        let f = forward(yaw: b.torsoYaw), right = simd_cross(f, SIMD3(0, 1, 0))
        let centre = (b.leftHip + b.rightHip) / 2 + SIMD3(0, rig.shoulderHeight - below, 0)
        func rest(_ degrees: Double) -> (wrist: SIMD3<Double>, fingers: SIMD3<Double>, palm: SIMD3<Double>) {
            let a = degrees * .pi / 180
            let surface = centre - f * (backHalfDepth * cos(a)) + right * (backHalfWidth * sin(a))
            let outward = simd_normalize(-f * (cos(a) / backHalfDepth) + right * (sin(a) / backHalfWidth))
            // Along the surface toward the middle of the back.
            let along = f * (backHalfDepth * sin(a)) + right * (backHalfWidth * cos(a))
            let fingers = simd_normalize(degrees > 0 ? -along : along)
            let lean = leanRotation(b)
            return (leaned(surface + outward * handThickness, b, rig: rig), lean.act(fingers), lean.act(-outward))
        }
        let limit = 0.97 * reach
        var best = rest(blade), bestMiss = simd_distance(shoulder, best.wrist) - limit
        guard bestMiss > 0 else { return (best.wrist, best.fingers, best.palm, bestMiss) }
        for step in 1...120 {
            for degrees in [blade + Double(step), blade - Double(step)] where abs(degrees) <= 90 {
                let p = rest(degrees), miss = simd_distance(shoulder, p.wrist) - limit
                if miss <= 0 { return (p.wrist, p.fingers, p.palm, miss) }
                if miss < bestMiss { best = p; bestMiss = miss }
            }
        }
        return (best.wrist, best.fingers, best.palm, bestMiss)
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
