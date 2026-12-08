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
    /// The wrist to the middle finger's knuckle: the length of the palm, for placing one hand in another.
    public var palm: Double
    /// The bind pose spine, where the model has been measured: the shoulders then come from the skeleton's
    /// own chain (`HumanRetarget.skeletonShoulders`), as the app poses it.
    public var spine: Spine? = nil

    /// The chest's cross-section, where the model has been measured (DG-177): an ellipse `halfWidth` across
    /// and `halfDepth` front to back, its middle `forward` metres ahead of the hip joints' middle, in the
    /// body's own frame. Hands rest on its back (`HumanRetarget.onBack`) and arms must keep out of it
    /// (`chestDepth`). The default is the round guess both rigs used before.
    public var chest = Chest(halfWidth: 0.17, halfDepth: 0.11, forward: 0)

    public struct Chest: Equatable, Sendable {
        public var halfWidth: Double
        public var halfDepth: Double
        public var forward: Double

        public init(halfWidth: Double, halfDepth: Double, forward: Double) {
            self.halfWidth = halfWidth
            self.halfDepth = halfDepth
            self.forward = forward
        }

        /// From the torso's widest point either side and its furthest points behind and ahead of the hip
        /// joints' middle.
        public init(halfWidth: Double, back: Double, front: Double) {
            self.init(halfWidth: halfWidth, halfDepth: (back + front) / 2, forward: (front - back) / 2)
        }
    }

    /// The skeleton's bind pose offsets up the spine to the shoulders, in metres, facing yaw 0 (forward is
    /// -z): from the middle of the hip joints to the pelvis joint, on up spine_01, spine_02 and spine_03, and
    /// from spine_03 to each upper arm root. `HumanRetarget.solve` turns each by its bone, as HumanFigure's
    /// forward kinematics does.
    public struct Spine: Equatable, Sendable {
        public var pelvis: SIMD3<Double>
        public var lower: SIMD3<Double>
        public var middle: SIMD3<Double>
        public var chest: SIMD3<Double>
        public var leftShoulder: SIMD3<Double>
        public var rightShoulder: SIMD3<Double>

        public init(pelvis: SIMD3<Double>, lower: SIMD3<Double>, middle: SIMD3<Double>, chest: SIMD3<Double>,
                    leftShoulder: SIMD3<Double>, rightShoulder: SIMD3<Double>) {
            self.pelvis = pelvis
            self.lower = lower
            self.middle = middle
            self.chest = chest
            self.leftShoulder = leftShoulder
            self.rightShoulder = rightShoulder
        }

        /// From bind pose joint positions: the hip joints, pelvis, spine_01 to spine_03 and the upper arms.
        public init(hips: (SIMD3<Double>, SIMD3<Double>), pelvis: SIMD3<Double>, spine: (SIMD3<Double>, SIMD3<Double>, SIMD3<Double>),
                    shoulders: (left: SIMD3<Double>, right: SIMD3<Double>)) {
            let mid = (hips.0 + hips.1) / 2
            self.init(pelvis: pelvis - mid, lower: spine.0 - pelvis, middle: spine.1 - spine.0, chest: spine.2 - spine.1,
                      leftShoulder: shoulders.left - spine.2, rightShoulder: shoulders.right - spine.2)
        }
    }

    /// The shoe's heel and sole (DG-69, `FootShape`); 0 for bare or flat feet, as the rigs are measured.
    public var heel: Double = 0
    public var sole: Double = 0

    /// The feet as the grounding stands them: the model's bare ankle height on this rig's shoes.
    public var foot: FootShape { FootShape(ankleHeight: ankleHeight, heel: heel, sole: sole) }
    /// The ankle's height standing in these shoes: where `HumanRetarget.refit` puts the ankles.
    public var standHeight: Double { foot.standHeight }
    /// These legs, in these shoes, as the grounding sees them.
    public var legs: PoseDetail.Legs { PoseDetail.Legs(foot: foot, thigh: thigh, shin: shin) }

    /// This rig in shoes with a `heel` and a `sole`.
    public func wearing(heel: Double, sole: Double = HumanRig.shoeSole) -> HumanRig {
        var out = self
        out.heel = heel
        out.sole = heel > 0 ? sole : 0
        return out
    }

    /// His dance shoe's heel: men's tango shoes have a heel "between 2 and 3 cm" (shop.salsanueva.fr); Regina
    /// and Very Fine list 2.5 cm (agent-notes/research-r13.md, R6).
    public static let leaderHeel = 0.025
    /// Her tango sandal's heel: 7.5 to 8.5 cm was best for stability and "most wear an 8cm heel" (Tango-L,
    /// October 2007, https://mailman.mit.edu/pipermail/tango-l/2007-October/005372.html); 7 to 8 cm
    /// (https://tangonaut.com/en/know-how/how-to-choose-the-right-heel-height-for-tango-shoes).
    public static let sandalHeel = 0.075
    /// Her court shoe's heel: 2.5 inches, the usual ballroom height
    /// (https://www.capezio.com/pages/shop-ballroom-shoe-heel-height-guide).
    public static let courtHeel = 0.064
    /// The sole under the ball of a heeled shoe: "The average pair of dance shoes has a layer of suede about
    /// 2-3mm thick" (https://latindanceshoes.com.au/why-do-dance-shoes-have-suede-soles/) and Very Fine's
    /// "3 mm bottom sole" (R6). Partly sourced: no maker gives the whole sole stack under the ball.
    public static let shoeSole = 0.003

    /// How many degrees more the knees bend in a heel of `heel` metres than barefoot, from Titchenal et al.
    /// 2015 (J Orthop Res 33(3):405-411, unloaded walking, table 2, midstance knee flexion: 8.80 degrees
    /// flat, 9.86 in a 3.8 cm heel, 12.72 in an 8.3 cm heel;
    /// https://braceworks.ca/wp-content/uploads/2015/08/nihms640028.pdf), straight lines between those
    /// heights and held past the last.
    /// Weitkunat et al. 2016 measured +2.4 degrees standing in a 9 cm heel, so standing bends a little less
    /// than midstance; the walking figures are used because the dancers are moving. Opila 1988 found the
    /// body's alignment at the hip does not change in heels, so she really stands taller by nearly the
    /// whole rise of the shoe: this bend takes back only 1 to 3 mm of it and must not be raised to hide it.
    public static func kneeBend(heel: Double) -> Double {
        let table: [(heel: Double, bend: Double)] = [(0, 0), (0.038, 9.86 - 8.80), (0.083, 12.72 - 8.80)]
        guard heel > 0 else { return 0 }
        for i in 1..<table.count where heel <= table[i].heel {
            let a = table[i - 1], b = table[i]
            return a.bend + (b.bend - a.bend) * (heel - a.heel) / (b.heel - a.heel)
        }
        return table.last!.bend
    }

    public init(thigh: Double, shin: Double, hipHalfWidth: Double, ankleHeight: Double, shoulderHeight: Double,
                shoulderHalfWidth: Double, upperArm: Double, forearm: Double, leanPivot: Double, palm: Double = 0.1) {
        self.thigh = thigh
        self.shin = shin
        self.hipHalfWidth = hipHalfWidth
        self.ankleHeight = ankleHeight
        self.shoulderHeight = shoulderHeight
        self.shoulderHalfWidth = shoulderHalfWidth
        self.upperArm = upperArm
        self.forearm = forearm
        self.leanPivot = leanPivot
        self.palm = palm
    }

    /// `HumanLeader.usdz` (Quaternius Superhero_Male_FullBody).
    public static let leader: HumanRig = {
        var rig = HumanRig(thigh: 0.429, shin: 0.459, hipHalfWidth: 0.114, ankleHeight: 0.086,
                           shoulderHeight: 0.484, shoulderHalfWidth: 0.212, upperArm: 0.251,
                           forearm: 0.243, leanPivot: 0.101, palm: 0.116)
        // Bind pose joints measured 2026-12-05 (HumanFigureTests.packageSpineMatchesTheSkeleton).
        rig.spine = Spine(hips: (SIMD3(-0.11431, 0.97120, 0.03600), SIMD3(0.11431, 0.97120, 0.03600)),
                          pelvis: SIMD3(0, 0.94910, 0.04300),
                          spine: (SIMD3(0, 1.07200, 0.00690), SIMD3(0, 1.17780, -0.00390), SIMD3(0, 1.31090, -0.00690)),
                          shoulders: (SIMD3(-0.21201, 1.45550, 0.06540), SIMD3(0.21201, 1.45550, 0.06540)))
        // Measured 2026-12-05 on the bind pose mesh (HumanFigureTests.packageChestMatchesTheMesh).
        rig.chest = Chest(halfWidth: 0.2205, halfDepth: 0.1444, forward: 0.0169)
        return rig
    }()
    /// `HumanFollower.usdz` (Quaternius Superhero_Female_FullBody).
    public static let follower: HumanRig = {
        var rig = HumanRig(thigh: 0.410, shin: 0.466, hipHalfWidth: 0.111, ankleHeight: 0.071,
                           shoulderHeight: 0.474, shoulderHalfWidth: 0.152, upperArm: 0.240,
                           forearm: 0.249, leanPivot: 0.111, palm: 0.087)
        rig.spine = Spine(hips: (SIMD3(-0.11140, 0.94410, 0.05180), SIMD3(0.11140, 0.94410, 0.05180)),
                          pelvis: SIMD3(0, 0.93180, 0.04570),
                          spine: (SIMD3(0, 1.05460, 0.01510), SIMD3(0, 1.16420, 0.00230), SIMD3(0, 1.29060, 0.00170)),
                          shoulders: (SIMD3(-0.15160, 1.41810, 0.05430), SIMD3(0.15160, 1.41810, 0.05430)))
        rig.chest = Chest(halfWidth: 0.1538, halfDepth: 0.1354, forward: 0.0566)
        return rig
    }()

    public static func `for`(_ role: Role) -> HumanRig { role == .leader ? .leader : .follower }
}

/// A figure's two shoulder joints (the upper arm roots) in the couple frame, as the posed model puts them.
/// The app reads them from the loaded skeleton (DG-28); without them the embrace estimates them from the
/// pose and the rig (`HumanRetarget.shoulders`).
public struct Shoulders: Equatable, Sendable {
    public var left: SIMD3<Double>
    public var right: SIMD3<Double>

    public init(left: SIMD3<Double>, right: SIMD3<Double>) {
        self.left = left
        self.right = right
    }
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
        /// How far the four fingers close toward the palm: 0 flat as the model was built, 1 closed round a
        /// partner's hand (DG-64).
        public var curl: Double
        /// How far the thumb closes: 0 standing off the palm as the model was built, 1 laid along the
        /// forefinger.
        public var thumb: Double

        public init(hand: SIMD3<Double>, pole: SIMD3<Double>, fingers: SIMD3<Double>? = nil,
                    palm: SIMD3<Double>? = nil, curl: Double = 0, thumb: Double = 0) {
            self.hand = hand
            self.pole = pole
            self.fingers = fingers
            self.palm = palm
            self.curl = curl
            self.thumb = thumb
        }

        /// Reflected across x. A reflected left arm is a right arm, so swap sides as well (see
        /// `EmbraceTargets.mirrored`).
        public var reflected: Arm {
            func flip(_ v: SIMD3<Double>) -> SIMD3<Double> { SIMD3(-v.x, v.y, v.z) }
            return Arm(hand: flip(hand), pole: flip(pole), fingers: fingers.map(flip), palm: palm.map(flip),
                       curl: curl, thumb: thumb)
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
    /// fingers and palm turn with them and stay unit length; the fingers' curl and the thumb open or close in
    /// step. Where one side has no fingers or palm, the nearer end's value is used.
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
                palm: dir(x.palm, y.palm), curl: x.curl + (y.curl - x.curl) * t,
                thumb: x.thumb + (y.thumb - x.thumb) * t)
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
    /// ankles sit at the solver's ankle marks (at the rig's `standHeight`, in its shoes), each hip's height
    /// above the ankles scales with the model's leg length so its knees bend as much as the solver's, the hips
    /// spread to the model's width, and each knee
    /// is solved again for the model's thigh and shin, bending the way the solver bent it. The feet stay on
    /// the step's marks: where the model's legs are too short to reach, that hip sinks until they do, and the
    /// other comes down with it so the hips stay within `hipDrop` of level. In heels each knee bends
    /// `HumanRig.kneeBend` degrees more (DG-69).
    public static func refit(_ b: BodyPose, to rig: HumanRig, solverAnkleHeight: Double,
                             solverLeg: Double = BodyDimensions.default.thigh + BodyDimensions.default.shin,
                             hipDrop: Double = BodyDimensions.default.hipDrop, kneeBend: Double? = nil) -> BodyPose {
        let lift = SIMD3<Double>(0, rig.standHeight - solverAnkleHeight, 0)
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
        // In heels the knee bends a little more than barefoot (`HumanRig.kneeBend`, DG-69): the hip comes
        // down by what that extra bend takes off the hip to ankle distance, with the ankle where it was.
        // `kneeBend` overrides the degrees, for measuring.
        let bend = (kneeBend ?? HumanRig.kneeBend(heel: rig.heel)) * .pi / 180
        func height(_ hip: SIMD3<Double>, _ ankle: SIMD3<Double>, solved: Double) -> Double {
            let flat = simd_length(SIMD2(hip.x - ankle.x, hip.z - ankle.z))
            let tallest = ankle.y + max(0, reach * reach - flat * flat).squareRoot()
            return min(rig.standHeight + (solved - solverAnkleHeight) * scale, tallest)
        }
        // The hip joints stay their width apart when one sits lower than the other.
        let w = rig.hipHalfWidth
        func spread(_ leftY: Double, _ rightY: Double) -> Double {
            max(0, w * w - (rightY - leftY) * (rightY - leftY) / 4).squareRoot()
        }
        // The hip to ankle distance that bends the knee `bend` more than it bends from `hip` at height `y`.
        func shorter(_ hip: SIMD3<Double>, _ ankle: SIMD3<Double>, _ y: Double) -> Double {
            let t = rig.thigh, s = rig.shin
            let d = min(simd_distance(SIMD3(hip.x, y, hip.z), ankle), t + s)
            let knee = acos(min(max((d * d - t * t - s * s) / (2 * t * s), -1), 1))
            return (t * t + s * s + 2 * t * s * cos(knee + bend)).squareRoot()
        }
        // The height over the floor point of `hip` at which the leg is `length` long to `ankle`.
        func at(_ hip: SIMD3<Double>, _ ankle: SIMD3<Double>, _ length: Double) -> Double {
            let flat = simd_length(SIMD2(hip.x - ankle.x, hip.z - ankle.z))
            return ankle.y + max(0, length * length - flat * flat).squareRoot()
        }
        var (leftY, rightY) = CouplePoseSolver.levelled(
            height(mid - across * w, b.leftFoot + lift, solved: b.leftHip.y),
            height(mid + across * w, b.rightFoot + lift, solved: b.rightHip.y), drop: hipDrop * scale)
        if bend > 0 {
            // Each hip then comes down by its own leg's extra bend, after the levelling, so every knee bends
            // the full amount; a few rounds, as the hips' spread moves a little with their heights.
            let plain = spread(leftY, rightY)
            let legs = (left: shorter(mid - across * plain, b.leftFoot + lift, leftY),
                        right: shorter(mid + across * plain, b.rightFoot + lift, rightY))
            for _ in 0..<4 {
                let h = spread(leftY, rightY)
                (leftY, rightY) = (at(mid - across * h, b.leftFoot + lift, legs.left),
                                   at(mid + across * h, b.rightFoot + lift, legs.right))
            }
        }
        let half = spread(leftY, rightY)
        let leftHip = mid - across * half + SIMD3(0, leftY, 0), rightHip = mid + across * half + SIMD3(0, rightY, 0)
        mid = (leftHip + rightHip) / 2

        func leg(hip: SIMD3<Double>, old: (hip: SIMD3<Double>, knee: SIMD3<Double>, ankle: SIMD3<Double>), yaw: Double)
            -> (knee: SIMD3<Double>, ankle: SIMD3<Double>) {
            let oldHip = old.hip + lift, oldKnee = old.knee + lift, ankle = old.ankle + lift
            // The way the solver's knee bends, square to the solver's own hip to ankle line. Measured against
            // the moved hip's line instead, part of the solver's thigh leaked in as a sideways bend, which a
            // grounded foot on its ball then swung 14 cm across in 0.07 beat (DG-147).
            let axis = simd_normalize(ankle - oldHip)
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

    /// The shoulders where the app's figure puts them: the rig's bind pose spine (`HumanRig.spine`) turned
    /// bone by bone by `solve`, as HumanFigure's forward kinematics does (pinned by the app's
    /// HumanFigureTests.packageSpineMatchesTheSkeleton to 2 mm). Nil for a rig without a measured spine.
    /// `estimatedShoulders` sits up to 8 cm off these (DG-173); `shoulders` uses these wherever it can.
    public static func skeletonShoulders(_ b: BodyPose, rig: HumanRig) -> Shoulders? {
        guard let spine = rig.spine else { return nil }
        let s = solve(b)
        let pelvis = (b.leftHip + b.rightHip) / 2 + s.hips.act(spine.pelvis)
        let chest = pelvis + s.hips.act(spine.lower) + s.spineLower.act(spine.middle) + s.spineMiddle.act(spine.chest)
        return Shoulders(left: chest + s.chest.act(spine.leftShoulder), right: chest + s.chest.act(spine.rightShoulder))
    }

    /// The shoulders for a pose and a rig: the skeleton's own (`skeletonShoulders`) where the rig's spine is
    /// measured, as both bundled rigs' are, so the embrace places its targets from where the app draws the
    /// arms (DG-175). A rig without a spine falls back to `estimatedShoulders`.
    public static func shoulders(_ b: BodyPose, rig: HumanRig) -> Shoulders {
        skeletonShoulders(b, rig: rig) ?? estimatedShoulders(b, rig: rig)
    }

    /// Shoulder positions estimated from a pose and a rig: above the hip line, across the chest's yaw, leaned
    /// forward with the chest. Up to 8 cm off the skeleton's (DG-173).
    public static func estimatedShoulders(_ b: BodyPose, rig: HumanRig) -> Shoulders {
        let r = b.torsoYaw * .pi / 180
        let right = SIMD3<Double>(cos(r), 0, -sin(r)) * rig.shoulderHalfWidth
        let centre = (b.leftHip + b.rightHip) / 2 + SIMD3(0, rig.shoulderHeight, 0)
        return Shoulders(left: leaned(centre - right, b, rig: rig), right: leaned(centre + right, b, rig: rig))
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
    ///
    /// `leaderShoulders` and `followerShoulders` are the posed model's own shoulder joints, where the app has
    /// them (DG-28); nil estimates them from the pose and rig. The arms reach from the real joints, so with
    /// them every wrist target stays within the arm's reach of the shoulder that drives it.
    ///
    /// `style` ballroom tango holds a close or V step in the ballroom frame (`ballroomHold`, DG-72) instead
    /// of the Argentine close embrace; nil or any other style keeps the Argentine hold.
    ///
    /// Each back arm's elbow then goes round the partner (`clearElbow`, DG-163): where the hold's own pole
    /// would take the elbow or forearm into the partner's chest, the pole turns about the arm's line until
    /// it does not. In the open embrace his arm is cleared before her hand is placed on his upper arm
    /// (`openEmbrace`).
    public static func embrace(_ kind: Embrace = .close, leader: BodyPose, follower: BodyPose,
                               leaderRig: HumanRig = .leader, followerRig: HumanRig = .follower,
                               leaderShoulders: Shoulders? = nil, followerShoulders: Shoulders? = nil,
                               style: Style? = nil) -> EmbraceTargets {
        var t = held(kind, leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig,
                     leaderShoulders: leaderShoulders, followerShoulders: followerShoulders, style: style)
        let ls = leaderShoulders ?? shoulders(leader, rig: leaderRig)
        let fs = followerShoulders ?? shoulders(follower, rig: followerRig)
        // In the open embrace her left hand rests on his upper arm, placed from his elbow, so his arm is
        // cleared in `openEmbrace` before her hand is placed, and her arm is not round his back.
        guard kind != .open else { return t }
        t.leaderRight = slideRound(t.leaderRight, from: ls.right, rig: leaderRig, around: follower,
                                   aroundRig: followerRig)
        // In the ballroom hold her left hand sits under his right upper arm, not round his back: it goes
        // where his cleared arm now lies.
        if style == .ballroomTango {
            t.followerLeft = underHisArm(t.leaderRight, from: ls.right, leader: leader, follower: follower,
                                         leaderRig: leaderRig)
        } else {
            t.followerLeft = slideRound(t.followerLeft, from: fs.left, rig: followerRig, around: leader,
                                        aroundRig: leaderRig)
        }
        return t
    }

    /// A back arm that goes round the partner (DG-176): its pole cleared (`clearElbow`); where no pole keeps
    /// the elbow and forearm out of the chest (`backThrough`), the hand slides round the partner's back toward
    /// the arm's own shoulder, 3 degrees at a time about the partner's middle and up to 60, at the same
    /// height and distance from the middle, until one does, never further than the arm reaches.
    static func slideRound(_ arm: EmbraceTargets.Arm, from shoulder: SIMD3<Double>, rig: HumanRig,
                           around body: BodyPose, aroundRig: HumanRig) -> EmbraceTargets.Arm {
        func depth(_ a: EmbraceTargets.Arm) -> Double {
            let r = twoBone(root: shoulder, target: a.hand, upper: rig.upperArm, lower: rig.forearm, pole: a.pole)
            return (0...10).compactMap { chestDepth(r.joint + (r.end - r.joint) * (Double($0) / 10), of: body,
                                                    rig: aroundRig) }.min() ?? .infinity
        }
        var out = arm
        out.pole = clearElbow(arm, from: shoulder, rig: rig, around: body, aroundRig: aroundRig)
        guard depth(out) < backThrough else { return out }
        let centre = (body.leftHip + body.rightHip) / 2 + forward(yaw: body.torsoYaw) * aroundRig.chest.forward
        func flat(_ v: SIMD3<Double>) -> SIMD3<Double> { SIMD3(v.x, 0, v.z) }
        let sign: Double = simd_cross(flat(arm.hand - centre), flat(shoulder - centre)).y >= 0 ? 1 : -1
        let reach = max(0.97 * (rig.upperArm + rig.forearm), simd_distance(arm.hand, shoulder))
        var best = (arm: out, depth: depth(out))
        for step in 1...20 {
            let turn = simd_quatd(angle: sign * Double(step) * 3 * .pi / 180, axis: SIMD3(0, 1, 0))
            var a = arm
            a.hand = centre + turn.act(arm.hand - centre)
            a.fingers = arm.fingers.map { turn.act($0) }
            a.palm = arm.palm.map { turn.act($0) }
            guard simd_distance(a.hand, shoulder) <= reach else { break }
            a.pole = clearElbow(a, from: shoulder, rig: rig, around: body, aroundRig: aroundRig)
            let d = depth(a)
            if d >= backThrough { return a }
            if d > best.depth { best = (a, d) }
        }
        return best.arm
    }

    /// Through the partner: deeper than this fraction of the chest ellipse (backArmsWrapRoundThePartner's
    /// bound). Not from a source.
    static let backThrough = 0.95

    /// How deep `p` lies in `body`'s chest, as a fraction of its rig's chest ellipse (`HumanRig.chest`, in
    /// the body's own frame): under 1 is inside. Nil outside the chest's height band, from 35 cm below the
    /// shoulders to 5 cm above.
    static func chestDepth(_ p: SIMD3<Double>, of body: BodyPose, rig: HumanRig) -> Double? {
        let fwd = forward(yaw: body.torsoYaw), right = simd_cross(fwd, SIMD3(0, 1, 0))
        let centre = (body.leftHip + body.rightHip) / 2
        guard p.y > centre.y + rig.shoulderHeight - 0.35, p.y < centre.y + rig.shoulderHeight + 0.05 else { return nil }
        let d = p - centre
        let x = simd_dot(d, right) / rig.chest.halfWidth, z = (simd_dot(d, fwd) - rig.chest.forward) / rig.chest.halfDepth
        return (x * x + z * z).squareRoot()
    }

    /// A back arm's pole that keeps its elbow and forearm out of the partner's chest (DG-163): the arm's own
    /// pole where they already stay outside `backClear` of it, else the pole turned about the line from the
    /// shoulder to the hand by the least angle, in 10 degree steps either way, that takes them out, or the
    /// one that gets furthest out.
    static func clearElbow(_ arm: EmbraceTargets.Arm, from shoulder: SIMD3<Double>, rig: HumanRig,
                           around body: BodyPose, aroundRig: HumanRig) -> SIMD3<Double> {
        func shallowest(_ pole: SIMD3<Double>) -> Double {
            let r = twoBone(root: shoulder, target: arm.hand, upper: rig.upperArm, lower: rig.forearm, pole: pole)
            return (0...10).compactMap { chestDepth(r.joint + (r.end - r.joint) * (Double($0) / 10), of: body,
                                                    rig: aroundRig) }.min() ?? .infinity
        }
        var best = (pole: arm.pole, depth: shallowest(arm.pole))
        guard best.depth < backClear else { return arm.pole }
        let axis = simd_normalize(arm.hand - shoulder)
        for step in 1...18 {
            for sign in [1.0, -1.0] {
                let pole = simd_quatd(angle: sign * Double(step) * .pi / 18, axis: axis).act(arm.pole)
                let depth = shallowest(pole)
                if depth >= backClear { return pole }
                if depth > best.depth { best = (pole, depth) }
            }
        }
        return best.pole
    }

    /// How far outside the partner's chest ellipse, as a fraction of it, a back arm's elbow and forearm
    /// keep: a little inside 1 so a hand resting on the back still counts as outside. Chosen against
    /// backArmsWrapRoundThePartner's 0.95, not from a source.
    static let backClear = 0.96

    static func held(_ kind: Embrace, leader: BodyPose, follower: BodyPose, leaderRig: HumanRig,
                     followerRig: HumanRig, leaderShoulders: Shoulders?, followerShoulders: Shoulders?,
                     style: Style?) -> EmbraceTargets {
        if style == .ballroomTango && kind != .open {
            return ballroomHold(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig,
                                leaderShoulders: leaderShoulders, followerShoulders: followerShoulders)
        }
        if kind == .open {
            return openEmbrace(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig,
                               leaderShoulders: leaderShoulders, followerShoulders: followerShoulders)
        }
        let up = SIMD3<Double>(0, 1, 0)
        let lf = forward(yaw: leader.torsoYaw), ff = forward(yaw: follower.torsoYaw)
        let lRight = simd_cross(lf, up), fRight = simd_cross(ff, up)
        let joined = joinedHands(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig,
                                 leaderShoulders: leaderShoulders, followerShoulders: followerShoulders)
        let ls = leaderShoulders ?? shoulders(leader, rig: leaderRig)
        let fs = followerShoulders ?? shoulders(follower, rig: followerRig)
        let followerBack = onBack(of: follower, rig: followerRig, below: 0.15, blade: -55,
                                  from: ls.right, reach: leaderRig.upperArm + leaderRig.forearm)
        let leaderBack = onBack(of: leader, rig: leaderRig, below: 0.08, blade: 70,
                                from: fs.left, reach: followerRig.upperArm + followerRig.forearm, roundTheSide: true)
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
    static func openEmbrace(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig, followerRig: HumanRig,
                            leaderShoulders: Shoulders? = nil, followerShoulders: Shoulders? = nil) -> EmbraceTargets {
        let up = SIMD3<Double>(0, 1, 0)
        let lf = forward(yaw: leader.torsoYaw), ff = forward(yaw: follower.torsoYaw)
        let lRight = simd_cross(lf, up), fRight = simd_cross(ff, up)
        let joined = joinedHands(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig,
                                 leaderShoulders: leaderShoulders, followerShoulders: followerShoulders)
        let ls = leaderShoulders ?? shoulders(leader, rig: leaderRig)
        // His hand goes from her shoulder blade at the close distance to the side of her rib cage as the chests
        // open to the open embrace gap (T15).
        let open = openness(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig)
        let followerBack = onBack(of: follower, rig: followerRig,
                                  below: openBladeBelow + (openRibBelow - openBladeBelow) * open,
                                  blade: openBladeAngle + (openRibAngle - openBladeAngle) * open,
                                  from: ls.right, reach: leaderRig.upperArm + leaderRig.forearm)
        // His back arm goes round her (`slideRound`, DG-163, DG-176) before her hand is placed on it, so her
        // hand lies on the arm as drawn (DG-175: from the skeleton's shoulders his forearm passed 0.94 into
        // her chest in tango.sacada).
        let leaderRight = slideRound(
            EmbraceTargets.Arm(hand: followerBack.wrist, pole: lRight * 1.2 - up * 0.6 + lf * 0.1,
                               fingers: followerBack.fingers, palm: followerBack.palm),
            from: ls.right, rig: leaderRig, around: follower, aroundRig: followerRig)
        // Where the leader's right upper arm actually lies, from the same two-bone solve the figure uses.
        let elbow = twoBone(root: ls.right, target: leaderRight.hand, upper: leaderRig.upperArm,
                            lower: leaderRig.forearm, pole: leaderRight.pole).joint
        let along = simd_normalize(elbow - ls.right)
        // Outside of the arm: away from his body (his right) and up, square to the bone.
        var outside = lRight + up * 0.5
        outside -= along * simd_dot(outside, along)
        outside = simd_normalize(outside)
        func onArm(_ fraction: Double) -> SIMD3<Double> {
            ls.right + along * (leaderRig.upperArm * fraction) + outside * (upperArmRadius + handThickness)
        }
        // Where her own arm cannot reach that point, her hand slides along his upper arm, a twentieth at a
        // time either way, to the nearest point on it she can reach; failing that the embrace gives, and the
        // hand comes off his arm toward her shoulder just far enough, as `onBack` does (DG-175: from the
        // skeleton's shoulders her hand fell up to 5 cm short in tango.ochos.back).
        let fs = followerShoulders ?? shoulders(follower, rig: followerRig)
        let herReach = 0.97 * (followerRig.upperArm + followerRig.forearm)
        func miss(_ p: SIMD3<Double>) -> Double { simd_distance(p, fs.left) - herReach }
        let openUpperArmFraction = 1 - openAboveElbow / leaderRig.upperArm
        var wrist = onArm(openUpperArmFraction)
        if miss(wrist) > 0 {
            var tries: [SIMD3<Double>] = []
            for step in 1...20 {
                let d = Double(step) / 20
                for fraction in [openUpperArmFraction + d, openUpperArmFraction - d] where fraction >= 0 && fraction <= 1 {
                    tries.append(onArm(fraction))
                }
            }
            if let near = tries.first(where: { miss($0) <= 0 }) {
                wrist = near
            } else if let least = tries.min(by: { miss($0) < miss($1) }), miss(least) < miss(wrist) {
                wrist = least
            }
            if miss(wrist) > 0 { wrist += simd_normalize(fs.left - wrist) * miss(wrist) }
        }
        // The fingers lie along the outside of the arm toward his back.
        var fingers = -lf - outside * simd_dot(-lf, outside)
        fingers = simd_length(fingers) > 1e-6 ? simd_normalize(fingers) : along
        return EmbraceTargets(
            leaderLeft: joined.leader,
            leaderRight: leaderRight,
            followerLeft: .init(hand: wrist, pole: -fRight * 1.0 - up * 0.6, fingers: fingers, palm: -outside),
            followerRight: joined.follower)
    }

    /// The ballroom closed hold (DG-72), as the round dance articles teach it for the smooth dances and for
    /// tango in particular (read 2026-12-05):
    /// - "your bodies maintain their relative positions slightly to the right of each other", "offset, each
    ///   to the other's right", hips in contact (https://www.rounddancing.net/dance/articles/frame.html,
    ///   https://www.rounddancing.net/dance/articles/position.html). Where the bodies stand is the step
    ///   data's and the solver's; this only places the arms.
    /// - His right arm round her "with his wrist high under her shoulder and his right hand on her left
    ///   shoulder blade, the fingers together and pointed somewhat down" (frame.html). Tango changes that:
    ///   "The hold is more compact, with Lady slightly more to Man's right side. His right hand is lower on
    ///   her back and further toward her spine, with fingers pointing down" (Sandi and Dan Finch,
    ///   https://rounddancing.net/dance/articles/guest/finch/advancedtango.html), the "Tips of his fingers
    ///   reaching slightly beyond Lady's spine" with the "Line of forearm sloping slightly downwards"
    ///   (https://www.dancecentral.info/ballroom/international-style/tango/tango-technique). This draws the
    ///   tango version.
    /// - His left arm "raised and extended out to the side. The upper arm slopes slightly down, and the
    ///   forearm slopes upward"; "The man's elbows are a bit lower than his shoulders"; "His left hand is
    ///   above this plane" of the shoulders; she puts "the palm of her right hand into the palm of his left"
    ///   (frame.html). In tango "He brings his left hand closer, bending the left elbow a bit more"
    ///   (https://www.rounddancing.net/dance/articles/tangogostop.html), "Man's Left arm is bent at 89
    ///   degrees" (Dance Central), and "Lead hands are joined just below his eye level" (Finch, advanced
    ///   tango).
    /// - Her left arm in tango: "She places her left arm on top of his right arm and tucks her left hand
    ///   under his upper arm, even into his armpit, maybe palm down or palm in, fingers together"
    ///   (tangogostop); her "Thumb is placed under the man's right bicep", "the fingertips are just touching
    ///   the man's armpit" (Dance Central). The smooth dances rest it on his upper arm or shoulder instead
    ///   (position.html).
    /// The sizes are drawing values, not from a source: "just below his eye level" is taken as 0.14 m above
    /// his shoulder joint, and how low on her back his hand sits, where on his upper arm her hand tucks and
    /// the finger tilt are chosen from the reach tests.
    static func ballroomHold(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig, followerRig: HumanRig,
                             leaderShoulders: Shoulders? = nil, followerShoulders: Shoulders? = nil) -> EmbraceTargets {
        let up = SIMD3<Double>(0, 1, 0)
        let lf = forward(yaw: leader.torsoYaw), ff = forward(yaw: follower.torsoYaw)
        let lRight = simd_cross(lf, up), fRight = simd_cross(ff, up)
        let ls = leaderShoulders ?? shoulders(leader, rig: leaderRig)
        let fs = followerShoulders ?? shoulders(follower, rig: followerRig)
        // Joined hands above his shoulder line, both elbows raised out to the side: each pole points out from
        // the body and only a little down, so the upper arm slopes slightly down and the forearm up.
        let joined = joinedHands(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig,
                                 leaderShoulders: ls, followerShoulders: fs,
                                 out: ballroomHoldOut, above: ls.left.y + ballroomHandsAbove)
        var leaderLeft = joined.leader, followerRight = joined.follower
        leaderLeft.pole = -lRight - up * 0.25 - lf * 0.1
        followerRight.pole = fRight - up * 0.25 - ff * 0.1
        // His right hand low on her back toward her spine, the fingers tilted down past it, his elbow raised.
        let back = onBack(of: follower, rig: followerRig, below: ballroomBladeBelow, blade: ballroomBladeAngle,
                          from: ls.right, reach: leaderRig.upperArm + leaderRig.forearm)
        let palm = back.palm
        var fingers = back.fingers * cos(ballroomFingersDown * .pi / 180) - up * sin(ballroomFingersDown * .pi / 180)
        fingers -= palm * simd_dot(fingers, palm)
        fingers = simd_length(fingers) > 1e-6 ? simd_normalize(fingers) : back.fingers
        let leaderRight = EmbraceTargets.Arm(hand: back.wrist, pole: lRight * 1.2 - up * 0.15 + lf * 0.1,
                                             fingers: fingers, palm: palm)
        let followerLeft = underHisArm(leaderRight, from: ls.right, leader: leader, follower: follower,
                                       leaderRig: leaderRig)
        return EmbraceTargets(leaderLeft: leaderLeft, leaderRight: leaderRight, followerLeft: followerLeft,
                              followerRight: followerRight)
    }

    /// Her left hand in the ballroom hold, tucked under his right upper arm near the armpit: on the
    /// underside of the bone, palm up against it, fingers toward his back. Where his upper arm lies comes
    /// from the same two-bone solve the figure uses, so it follows his right arm's pole.
    static func underHisArm(_ leaderRight: EmbraceTargets.Arm, from shoulder: SIMD3<Double>, leader: BodyPose,
                            follower: BodyPose, leaderRig: HumanRig) -> EmbraceTargets.Arm {
        let up = SIMD3<Double>(0, 1, 0)
        let lf = forward(yaw: leader.torsoYaw), ff = forward(yaw: follower.torsoYaw), fRight = simd_cross(ff, up)
        let elbow = twoBone(root: shoulder, target: leaderRight.hand, upper: leaderRig.upperArm,
                            lower: leaderRig.forearm, pole: leaderRight.pole).joint
        let along = simd_normalize(elbow - shoulder)
        let point = shoulder + along * (leaderRig.upperArm * ballroomUpperArmFraction)
        var under = -up - along * simd_dot(-up, along)
        under = simd_length(under) > 1e-6 ? simd_normalize(under) : -lf
        let wrist = point + under * (upperArmRadius + handThickness)
        var tuck = -lf - under * simd_dot(-lf, under)
        tuck = simd_length(tuck) > 1e-6 ? simd_normalize(tuck) : along
        // Her elbow lies over his forearm, out to her left and a little down.
        return EmbraceTargets.Arm(hand: wrist, pole: -fRight * 1.0 - up * 0.3 + ff * 0.1, fingers: tuck, palm: -under)
    }

    /// Ballroom hold drawing values (DG-72): the joined palms `ballroomHandsAbove` metres above his left
    /// shoulder and `ballroomHoldOut` out beyond it (closer than the Argentine hold's, as tangogostop asks);
    /// his right hand `ballroomBladeBelow` under her shoulder line, lower than the Argentine hand, at
    /// `ballroomBladeAngle` round her back, so the fingertips pass her spine,
    /// its fingers tilted `ballroomFingersDown` degrees; her hand `ballroomUpperArmFraction` down his upper arm.
    static let ballroomHandsAbove = 0.14, ballroomHoldOut = 0.22
    static let ballroomBladeBelow = 0.17, ballroomBladeAngle = -25.0, ballroomFingersDown = 35.0
    static let ballroomUpperArmFraction = 0.2

    /// Open embrace drawing values: the blade angle and how far below the shoulder line the leader's hand
    /// rests on her shoulder blade at the close distance (Fredosaurus: his hand on her scapula,
    /// https://fredosaurus.com/tango/embrace/; the angle and height are drawing values).
    static let openBladeAngle = -60.0, openBladeBelow = 0.06
    /// At the open embrace gap his hand is at the side of her rib cage, "about 6 inches under their armpit"
    /// (https://tangotopics.com/topics-dictionary/open-embrace/, round 14 ruling T15): her side seam (-90
    /// degrees round her back on his hand's side), 0.152 m below the armpit, and the armpit 0.096 m below the
    /// shoulder line (ANSUR II female means, acromial height 1335.1 mm, axilla height 1239.0 mm,
    /// https://tools.openlab.psu.edu/publicData/ANSUR_II_FEMALE_Public.csv), both scaled by 1.118 to the
    /// follower rig as agent-notes/distance-research.md scales the hold: 0.278 m below her shoulder line. The
    /// rig's shoulder line is taken as the acromion.
    static let openRibAngle = -90.0, openRibBelow = (0.0961 + 0.1524) * 1.118
    /// Her hand on his upper arm "slightly above elbow level" (FWF e-book p.166,
    /// https://e-book.fwf.ac.at/api/object/o:2020/download), "on the leader's right biceps instead of the
    /// shoulder blade" (https://tanguito.co.uk/blog/getting-the-frame-right-3/): T15 reads slightly above as
    /// 0.05 to 0.10 m; the middle, 0.075 m above his elbow. Until round 14 a drawing value, 0.35 of the arm.
    static let openAboveElbow = 0.075
    /// The open embrace gap the arms open to: 5 inches, the middle of "about 4 to 6 inches"
    /// (https://tangotopics.com/topics-dictionary/open-embrace/), content-r14's open figures' target.
    public static let openChestGap = 0.127

    /// How far the couple has opened from the close embrace toward the open one: the flat gap between their
    /// chest ellipses (`chestGap`) as a fraction of `openChestGap`, eased, 0 with the chests touching and 1 at
    /// the open embrace gap or wider.
    static func openness(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig, followerRig: HumanRig) -> Double {
        let t = min(max(chestGap(leader: leader, follower: follower, leaderRig: leaderRig, followerRig: followerRig)
                        / openChestGap, 0), 1)
        return t * t * (3 - 2 * t)
    }

    /// The closest flat distance between the two chest ellipses (`HumanRig.chest`, at the hips, each turned
    /// with its chest), 0 where they touch or overlap: content-r13's and content-r14's chest gap.
    public static func chestGap(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig = .leader,
                                followerRig: HumanRig = .follower) -> Double {
        func ring(_ b: BodyPose, _ rig: HumanRig) -> [SIMD2<Double>] {
            let fwd = forward(yaw: b.torsoYaw), right = simd_cross(fwd, SIMD3(0, 1, 0))
            let c = (b.leftHip + b.rightHip) / 2 + fwd * rig.chest.forward
            return (0..<120).map { i in
                let a = Double(i) * 2 * .pi / 120
                let p = c + right * (rig.chest.halfWidth * cos(a)) + fwd * (rig.chest.halfDepth * sin(a))
                return SIMD2(p.x, p.z)
            }
        }
        let a = ring(leader, leaderRig), b = ring(follower, followerRig)
        // Overlapping rings: a point of one inside the other.
        func inside(_ p: SIMD2<Double>, _ body: BodyPose, _ rig: HumanRig) -> Bool {
            (chestDepth(SIMD3(p.x, (body.leftHip.y + body.rightHip.y) / 2 + rig.shoulderHeight - 0.1, p.y),
                        of: body, rig: rig) ?? 2) < 1
        }
        if a.contains(where: { inside($0, follower, followerRig) }) || b.contains(where: { inside($0, leader, leaderRig) }) {
            return 0
        }
        var m = Double.infinity
        for p in a { for q in b { m = min(m, simd_distance(p, q)) } }
        return m
    }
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

    /// The joined hands, the same for every embrace: the leader's left hand holds the follower's right
    /// (DG-64). The palms lie together across the line between the partners, and the hands cross: his
    /// fingers lean out to his left, past the little finger edge of her hand, and close round it onto the
    /// back of her hand; hers lean in, across the edge of his hand between his thumb and forefinger, and
    /// close over it. Each `hand` is the wrist. The hold sits out to the leader's left at about the
    /// follower's chin, both elbows down. `pulledIn` is how far, in metres, the hold came in from there to
    /// keep both wrists within `holdReach` of their shoulders (DG-116), `keptBetween` how far, in metres, it
    /// moved to stay between his left shoulder and her right (R9), and `pushedOut` how far it moved to keep
    /// out of both chests (DG-178).
    /// `out` and `above` override where the palms meet: metres out beyond his left shoulder, and the height
    /// (the ballroom hold's, DG-72); nil keeps the Argentine hold's.
    static func joinedHands(leader: BodyPose, follower: BodyPose, leaderRig: HumanRig, followerRig: HumanRig,
                            leaderShoulders: Shoulders? = nil, followerShoulders: Shoulders? = nil,
                            out holdOutGiven: Double? = nil, above: Double? = nil)
        -> (leader: EmbraceTargets.Arm, follower: EmbraceTargets.Arm, pulledIn: Double, keptBetween: Double,
            pushedOut: Double) {
        let up = SIMD3<Double>(0, 1, 0)
        let ls = leaderShoulders ?? shoulders(leader, rig: leaderRig)
        let fs = followerShoulders ?? shoulders(follower, rig: followerRig)
        let lf = forward(yaw: leader.torsoYaw), ff = forward(yaw: follower.torsoYaw)
        let lRight = simd_cross(lf, up), fRight = simd_cross(ff, up)

        let between = fs.right - ls.left
        var toward = SIMD3(between.x, 0, between.z)
        toward = simd_length(toward) > 1e-6 ? simd_normalize(toward) : lf
        let ahead = min(max(simd_dot(between, lf) * 0.5, 0.05), 0.25)
        // Where the palms meet.
        var joined = ls.left - lRight * (holdOutGiven ?? holdOut) + lf * ahead
        joined.y = above ?? fs.right.y + holdAboveShoulder
        // Out to the leader's left, square to the line between the partners.
        var out = -lRight - toward * simd_dot(-lRight, toward)
        out = simd_length(out) > 1e-6 ? simd_normalize(out) : simd_cross(up, toward)
        func lean(_ degrees: Double) -> SIMD3<Double> {
            let a = degrees * .pi / 180
            return up * cos(a) + out * sin(a)
        }
        let his = lean(holdLeaderLean), hers = lean(-holdFollowerLean)
        // His knuckles sit just past the little finger edge of her hand, hers just past the forefinger edge
        // of his, so each hand's fingers have the other hand's edge to close round.
        let leaderOffset = -toward * holdGap / 2 + his * (holdPastHerEdge - leaderRig.palm)
        let followerOffset = toward * holdGap / 2 + hers * (holdPastHisEdge - followerRig.palm)
        // When the partners travel apart the hold comes in toward whichever shoulder would otherwise have
        // to straighten its arm, as a real couple's does, so both wrists stay in reach with the elbows bent.
        // Pulled in, the hold must still stay out of both chests (DG-178, R9: the joined hands are "never
        // inside either chest"): where a wrist or a palm's middle would sit inside a partner's chest ellipse
        // (`chestDepth` under 1), the hold moves straight out from that chest's middle onto its edge.
        let points = [leaderOffset, followerOffset, leaderOffset + his * (leaderRig.palm / 2),
                      followerOffset + hers * (followerRig.palm / 2)]
        var pushedOut = 0.0
        func outOfChests() {
            for (body, rig) in [(leader, leaderRig), (follower, followerRig)] {
                let f = forward(yaw: body.torsoYaw)
                var middle = (body.leftHip + body.rightHip) / 2 + f * rig.chest.forward
                for offset in points {
                    let p = joined + offset
                    guard let depth = chestDepth(p, of: body, rig: rig), depth < 1 else { continue }
                    middle.y = p.y
                    let move = (p - middle) * (1 / max(depth, 1e-3) - 1)
                    joined += move
                    pushedOut += simd_length(move)
                }
            }
        }
        // The Argentine hold sits "in the middle between the two bodies", not at a fixed offset (Dance Central,
        // embrace, closed to open; R9 in agent-notes/research-r13.md). Placed `holdOut` beyond his left
        // shoulder, the palms' middle can pass her right shoulder when she stands close at his left, as in the
        // sanguchito sandwich (1.010 of the way from his left shoulder to her right at beat 8.13 with the
        // skeleton's shoulders, DG-175). So the palms' middle is kept on the stretch between those two
        // shoulders, seen from above, moved along it only. The ballroom hold (`out` given) has its own
        // sourced place (DG-72) and is left alone. `edge` only keeps rounding from landing a hair outside.
        let palmsMiddle = (leaderOffset + his * (leaderRig.palm / 2) + followerOffset + hers * (followerRig.palm / 2)) / 2
        let shoulderLine = SIMD3(between.x, 0, between.z)
        var keptBetween = 0.0
        func betweenTheShoulders() {
            let length2 = simd_length_squared(shoulderLine)
            guard holdOutGiven == nil, length2 > 1e-9 else { return }
            let d = joined + palmsMiddle - ls.left
            let t = simd_dot(SIMD3(d.x, 0, d.z), shoulderLine) / length2
            let edge = 1e-6
            let kept = min(max(t, edge), 1 - edge)
            joined += shoulderLine * (kept - t)
            keptBetween += abs(kept - t) * length2.squareRoot()
        }
        let rest = joined
        for _ in 0..<4 {
            for (shoulder, offset, reach) in [(fs.right, followerOffset, followerRig.upperArm + followerRig.forearm),
                                              (ls.left, leaderOffset, leaderRig.upperArm + leaderRig.forearm)] {
                let arm = joined + offset - shoulder
                let over = simd_length(arm) - holdReach * reach
                if over > 0 { joined -= simd_normalize(arm) * over }
            }
            betweenTheShoulders()
            outOfChests()
        }
        let leaderWrist = joined + leaderOffset, followerWrist = joined + followerOffset
        return (.init(hand: leaderWrist, pole: -up - lRight * 0.6 - lf * 0.2, fingers: his, palm: toward,
                      curl: holdCurl, thumb: holdLeaderThumb),
                .init(hand: followerWrist, pole: -up + fRight * 0.6 - ff * 0.2, fingers: hers, palm: -toward,
                      curl: holdCurl, thumb: holdFollowerThumb),
                simd_distance(rest, joined), keptBetween, pushedOut)
    }

    /// The hold's drawing values, chosen from the close up renders and the hand measurements in
    /// agent-notes/hands.md, not taken from a teacher. Where the palms meet: metres out beyond the leader's
    /// left shoulder and above the follower's right shoulder.
    static let holdOut = 0.28, holdAboveShoulder = 0.10
    /// The furthest either wrist sits from its shoulder in the hold, as a fraction of the arm's length.
    static let holdReach = 0.9
    /// The distance between the two hands' bones across the palms.
    static let holdGap = 0.02
    /// How far each hand's fingers lean from upright, in degrees: his out to his left, hers in.
    static let holdLeaderLean = 40.0, holdFollowerLean = 50.0
    /// From the middle of the partner's hand to the knuckles that close round its edge: his round her
    /// little finger edge, hers round his forefinger edge.
    static let holdPastHerEdge = 0.05, holdPastHisEdge = 0.04
    /// How far the holding fingers and thumbs close (`EmbraceTargets.Arm.curl` and `.thumb`).
    static let holdCurl = 0.95, holdLeaderThumb = 0.8, holdFollowerThumb = 1.0

    /// Wrist centre to palm surface.
    static let handThickness = 0.03

    /// Where a hand rests on `b`'s back: starts at `blade` degrees and slides along the back, no further than
    /// 90 degrees either way, until `from` can reach it, as a real embrace gives when the partner travels
    /// round. The fingers point along the back toward the spine and the palm faces the body.
    static func onBack(of b: BodyPose, rig: HumanRig, below: Double, blade: Double, from shoulder: SIMD3<Double>,
                       reach: Double, roundTheSide: Bool = false)
        -> (wrist: SIMD3<Double>, fingers: SIMD3<Double>, palm: SIMD3<Double>) {
        // Sliding round is not always enough when the partner travels far: then the hand rides higher too.
        var best = onBack(of: b, rig: rig, below: below, blade: blade, from: shoulder, reach: reach, slideOnly: ())
        var height = below
        while best.miss > 0 && height > 0 {
            height = max(0, height - 0.03)
            let next = onBack(of: b, rig: rig, below: height, blade: blade, from: shoulder, reach: reach, slideOnly: ())
            if next.miss < best.miss { best = next }
        }
        // Still out of reach: the embrace gives, and the hand comes off the back straight toward the shoulder,
        // just far enough for the arm to reach it, rather than the arm stopping short, straight, beside its
        // target (DG-28: the real shoulders left the leader's right hand up to 3 cm short in tango.ochos.back,
        // vals.ochos.back and tango.sanguchito). Only where she travels round past her side seam.
        if best.miss > 0, roundTheSide,
           let side = onTheSide(of: b, rig: rig, below: below, blade: blade, from: shoulder, reach: reach) {
            return side
        }
        if best.miss > 0 {
            best.wrist += simd_normalize(shoulder - best.wrist) * best.miss
        }
        return (best.wrist, best.fingers, best.palm)
    }

    /// Her back hand when her chest is turned off his and his back is out of her reach (DG-138: the chest
    /// gives way off facing him in the giro, T4, "chest facing the leader as much as possible",
    /// https://fredosaurus.com/tango/giro/): her arm straightens to `sideReach` of its length and the hand stays
    /// on his body, sliding on round his side up to `sideWidest` degrees and up or down by up to `sideDrop`, rather
    /// than coming off it toward her shoulder. The first reachable place nearest round his back wins. Nil when
    /// none is in reach, and the embrace gives as before. Amounts unsourced.
    static func onTheSide(of b: BodyPose, rig: HumanRig, below: Double, blade: Double, from shoulder: SIMD3<Double>,
                          reach: Double) -> (wrist: SIMD3<Double>, fingers: SIMD3<Double>, palm: SIMD3<Double>)? {
        var found: (wrist: SIMD3<Double>, fingers: SIMD3<Double>, palm: SIMD3<Double>, angle: Double, height: Double)?
        for i in 0...Int((below + sideDrop) / 0.01) {
            let height = Double(i) * 0.01
            let p = onBack(of: b, rig: rig, below: height, blade: blade, from: shoulder, reach: reach, slideOnly: (),
                           limit: sideReach, widest: sideWidest)
            guard p.miss <= 0 else { continue }
            let better = found.map { abs(p.angle - blade) < abs($0.angle - blade) - 1e-9
                || (abs(p.angle - blade) < abs($0.angle - blade) + 1e-9 && abs(height - below) < abs($0.height - below)) } ?? true
            if better { found = (p.wrist, p.fingers, p.palm, p.angle, height) }
        }
        return found.map { ($0.wrist, $0.fingers, $0.palm) }
    }

    /// How straight her arm goes, how far round his side and how far up or down her hand goes in `onTheSide`.
    /// Unsourced: 0.995 keeps the arm within the 1 cm reach gate; 120 deg is a third of the way from his side
    /// seam to the middle of his chest.
    static let sideReach = 0.995, sideWidest = 120.0, sideDrop = 0.15

    private static func onBack(of b: BodyPose, rig: HumanRig, below: Double, blade: Double, from shoulder: SIMD3<Double>,
                               reach: Double, slideOnly: Void, limit factor: Double = 0.97, widest: Double = 90)
        -> (wrist: SIMD3<Double>, fingers: SIMD3<Double>, palm: SIMD3<Double>, miss: Double, angle: Double) {
        let f = forward(yaw: b.torsoYaw), right = simd_cross(f, SIMD3(0, 1, 0))
        let centre = (b.leftHip + b.rightHip) / 2 + SIMD3(0, rig.shoulderHeight - below, 0) + f * rig.chest.forward
        let w = rig.chest.halfWidth, d = rig.chest.halfDepth
        func rest(_ degrees: Double) -> (wrist: SIMD3<Double>, fingers: SIMD3<Double>, palm: SIMD3<Double>) {
            let a = degrees * .pi / 180
            let surface = centre - f * (d * cos(a)) + right * (w * sin(a))
            let outward = simd_normalize(-f * (cos(a) / d) + right * (sin(a) / w))
            // Along the surface toward the middle of the back.
            let along = f * (d * sin(a)) + right * (w * cos(a))
            let fingers = simd_normalize(degrees > 0 ? -along : along)
            let lean = leanRotation(b)
            return (leaned(surface + outward * handThickness, b, rig: rig), lean.act(fingers), lean.act(-outward))
        }
        let limit = factor * reach
        var best = rest(blade), bestMiss = simd_distance(shoulder, best.wrist) - limit, bestAngle = blade
        guard bestMiss > 0 else { return (best.wrist, best.fingers, best.palm, bestMiss, blade) }
        for step in 1...120 {
            // Round toward the side seam on the hand's own side, never across the spine to the far one
            // (DG-96: with her outside his right side, square to him, the nearer reachable point lay past
            // her spine, and his knuckles came round up to 17 cm onto her right side).
            for degrees in [blade + Double(step), blade - Double(step)] where abs(degrees) <= widest && degrees * blade >= 0 {
                let p = rest(degrees), miss = simd_distance(shoulder, p.wrist) - limit
                if miss <= 0 { return (p.wrist, p.fingers, p.palm, miss, degrees) }
                if miss < bestMiss { best = p; bestMiss = miss; bestAngle = degrees }
            }
        }
        return (best.wrist, best.fingers, best.palm, bestMiss, bestAngle)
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
