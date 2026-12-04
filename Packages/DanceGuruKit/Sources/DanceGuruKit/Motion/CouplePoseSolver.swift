import Foundation

/// Body measurements the solver works with, in metres.
public struct BodyDimensions: Equatable, Sendable {
    public var thigh: Double
    public var shin: Double
    /// Hip joint height when standing tall. The solver lowers it only when a leg could not reach.
    public var pelvisHeight: Double
    /// How high the moving foot rises at the middle of a step.
    public var footLift: Double
    /// Ankle joint height above the floor while the foot is down.
    public var ankleHeight: Double
    /// Half the distance between the hip joints.
    public var hipHalfWidth: Double
    /// How far beside the standing foot the moving foot passes when it collects.
    public var collectGap: Double
    /// How much lower one hip joint may sit than the other. When a wide stance means a leg cannot reach
    /// from a level pelvis, that leg's hip drops first, up to this much, so the standing leg stays nearly
    /// straight instead of the whole body sinking onto a bent knee (DG-42: bent standing knees met the
    /// partner's knees in the walks).
    public var hipDrop: Double

    public init(thigh: Double = 0.45, shin: Double = 0.43, pelvisHeight: Double = 0.95, footLift: Double = 0.04,
                ankleHeight: Double = 0.08, hipHalfWidth: Double = 0.09, collectGap: Double = 0.08,
                hipDrop: Double = 0.04) {
        self.thigh = thigh
        self.shin = shin
        self.pelvisHeight = pelvisHeight
        self.footLift = footLift
        self.ankleHeight = ankleHeight
        self.hipHalfWidth = hipHalfWidth
        self.collectGap = collectGap
        self.hipDrop = hipDrop
    }

    public static let `default` = BodyDimensions()
}

/// One dancer's skeleton at a moment, in the 3D frame RealityKit uses: y is up, and a point (x, y) on
/// the couple's floor plan sits at (x, height, -y). Foot points are ankle joints. Yaws are degrees in
/// the couple frame (0 faces +y on the floor plan, counterclockwise positive), wrapped to -180..<180.
public struct BodyPose: Equatable, Sendable {
    public var pelvis: SIMD3<Double>
    public var torsoYaw: Double
    public var leftHip: SIMD3<Double>
    public var rightHip: SIMD3<Double>
    public var leftKnee: SIMD3<Double>
    public var rightKnee: SIMD3<Double>
    public var leftFoot: SIMD3<Double>
    public var rightFoot: SIMD3<Double>
    public var leftFootYaw: Double
    public var rightFootYaw: Double
    /// Degrees the chest leans forward over the hips, toward where it faces (DG-44). Set from the embrace:
    /// the open embrace's forward poise, zero for close and V. The upper body pivots at the base of the
    /// spine (`HumanRig.leanPivot`) and the pelvis has already moved back to balance it.
    public var torsoLean: Double

    public init(pelvis: SIMD3<Double>, torsoYaw: Double, leftHip: SIMD3<Double>, rightHip: SIMD3<Double>,
                leftKnee: SIMD3<Double>, rightKnee: SIMD3<Double>, leftFoot: SIMD3<Double>, rightFoot: SIMD3<Double>,
                leftFootYaw: Double, rightFootYaw: Double, torsoLean: Double = 0) {
        self.pelvis = pelvis
        self.torsoYaw = torsoYaw
        self.leftHip = leftHip
        self.rightHip = rightHip
        self.leftKnee = leftKnee
        self.rightKnee = rightKnee
        self.leftFoot = leftFoot
        self.rightFoot = rightFoot
        self.leftFootYaw = leftFootYaw
        self.rightFootYaw = rightFootYaw
        self.torsoLean = torsoLean
    }
}

/// Turns the authored foot placements of a practice sequence into a full leg skeleton at any beat.
///
/// Inside a movement the free foot passes beside the standing foot at 40 percent, bends through any
/// authored via points on its way to the mark (`FootPath`), and lifts
/// `footLift` at the middle. The body (pelvis floor position and torso yaw) follows one smooth curve
/// across the whole step: it sits over the weighted foot at the end of every movement but keeps
/// travelling through it, and rests only at the step's first and last moment or where the figure
/// itself reverses or holds. Knees come from two-bone IK and bend between the way the foot points and the way the hips face.
public struct CouplePoseSolver: Sendable {
    public let dimensions: BodyDimensions

    public init(dimensions: BodyDimensions = .default) {
        self.dimensions = dimensions
    }

    /// Below this a foot counts as not moving, so it neither arcs nor detours to collect.
    static let stillMetres = 0.001
    static let weightStarts = 0.3
    static let weightArrives = 0.9

    static let neutral = CouplePose(
        leader: DancerPose(left: FootPlacement(pos: SIMD2(-0.06, 0), angle: 0),
                           right: FootPlacement(pos: SIMD2(0.06, 0), angle: 0), weight: .left, torso: 0, pivot: 0),
        follower: DancerPose(left: FootPlacement(pos: SIMD2(0.06, 0.35), angle: 180),
                             right: FootPlacement(pos: SIMD2(-0.06, 0.35), angle: 180), weight: .right,
                             torso: 180, pivot: 0))

    public func pose(sequence: PracticeSequence, atBeat beat: Double, role: Role) -> BodyPose {
        guard let (from, to, t, offset, route) = locate(sequence, beat: beat) else {
            let p = Self.neutral.pose(for: role)
            return solve(from: p, to: p, t: 0, offset: .zero)
        }
        let body = bodyPath(sequence, beat: beat, role: role)
        // The embrace's lean, as far as the space between the partners' bodies allows (DG-44).
        var lean = sequence.torsoLean(atBeat: beat)
        if lean != 0, let me = body, let partner = bodyPath(sequence, beat: beat, role: role == .leader ? .follower : .leader) {
            lean *= Embrace.leanRoom(apart: StepValidator.distance(me.floor, partner.floor))
        }
        return solve(from: from.pose(for: role), to: to.pose(for: role), t: t, offset: offset, body: body, lean: lean,
                     via: route?.via?.value(for: role) ?? [], collect: route?.collect?.value(for: role) ?? true)
    }

    /// Where the body is over the floor (turned by the step's rotation, before its offset) and which way
    /// the torso faces, at
    /// `beat`. Keys sit at the step's start and at the end of every movement, over the weighted foot,
    /// plus a key at the start of any movement that follows a pause. Between keys a cubic Hermite curve
    /// runs, with tangents chosen per axis the monotone (Fritsch and Carlson) way: velocity is shared at
    /// each key so the body never jerks, and the curve never overshoots a key, so the body never leans
    /// past the foot it is stepping onto. The tangent is zero at the step's ends and wherever the
    /// figure reverses on that axis, which is where a dancer does settle.
    func bodyPath(_ seq: PracticeSequence, beat: Double, role: Role) -> (floor: SIMD2<Double>, torso: Double)? {
        guard let first = seq.placed.first else { return nil }
        let b = min(max(beat, 0), seq.durationBeats)
        let placed = seq.placed.last { $0.startBeat <= b } ?? first
        let local = b - placed.startBeat
        let keys = Self.bodyKeys(placed.step, role: role)
        guard keys.count > 1 else {
            return keys.first.map { (FootPlacement.rotate($0.floor, by: placed.rotation), $0.torso + placed.rotation) }
        }
        let times = keys.map(\.beat)
        let xs = Self.monotoneTangents(times, keys.map(\.floor.x))
        let ys = Self.monotoneTangents(times, keys.map(\.floor.y))
        let ts = Self.monotoneTangents(times, keys.map(\.torso))
        let i = min(times.lastIndex { $0 <= local } ?? 0, keys.count - 2)
        let span = times[i + 1] - times[i]
        let u = min(max((local - times[i]) / span, 0), 1)
        func hermite(_ p0: Double, _ p1: Double, _ m0: Double, _ m1: Double) -> Double {
            let u2 = u * u, u3 = u2 * u
            return (2 * u3 - 3 * u2 + 1) * p0 + (u3 - 2 * u2 + u) * span * m0
                + (-2 * u3 + 3 * u2) * p1 + (u3 - u2) * span * m1
        }
        let k0 = keys[i], k1 = keys[i + 1]
        let floor = SIMD2(hermite(k0.floor.x, k1.floor.x, xs[i], xs[i + 1]),
                          hermite(k0.floor.y, k1.floor.y, ys[i], ys[i + 1]))
        // Curved in the step's own frame, then turned as the step is placed (the offset is added in `solve`).
        return (FootPlacement.rotate(floor, by: placed.rotation),
                hermite(k0.torso, k1.torso, ts[i], ts[i + 1]) + placed.rotation)
    }

    /// The body's keys for one step: beat, weighted foot position and torso yaw, the torso unwrapped so
    /// each key turns the short way from the one before.
    static func bodyKeys(_ step: Step, role: Role) -> [(beat: Double, floor: SIMD2<Double>, torso: Double)] {
        let start = step.start.pose(for: role)
        var keys = [(beat: 0.0, floor: start.placement(start.weight).pos, torso: start.torso)]
        for m in step.movements {
            let last = keys[keys.count - 1]
            if m.startBeat > last.beat + 1e-9 { keys.append((m.startBeat, last.floor, last.torso)) }
            let end = m.end.pose(for: role)
            let torso = last.torso + wrap(end.torso - last.torso)
            let key = (beat: m.endBeat, floor: end.placement(end.weight).pos, torso: torso)
            if m.endBeat > keys[keys.count - 1].beat + 1e-9 { keys.append(key) } else { keys[keys.count - 1] = key }
        }
        return keys
    }

    /// Per key slopes for a monotone piecewise cubic through `(t, v)`: zero at both ends and where the
    /// neighbouring chords disagree in sign, otherwise the weighted harmonic mean of the two chords.
    static func monotoneTangents(_ t: [Double], _ v: [Double]) -> [Double] {
        var m = [Double](repeating: 0, count: v.count)
        guard v.count > 2 else { return m }
        for i in 1..<(v.count - 1) {
            let h0 = t[i] - t[i - 1], h1 = t[i + 1] - t[i]
            let d0 = (v[i] - v[i - 1]) / h0, d1 = (v[i + 1] - v[i]) / h1
            guard d0 * d1 > 0 else { continue }
            let w0 = 2 * h1 + h0, w1 = h1 + 2 * h0
            m[i] = (w0 + w1) / (w0 / d0 + w1 / d1)
        }
        return m
    }

    /// The movement under `beat`: the pose it starts from, the pose it ends in (both turned by the step's
    /// rotation), how far through it is, the step's offset, and the movement's via points (turned the
    /// same way) and collect flags, nil for a step without movements. Beats outside the sequence are
    /// clamped to its ends.
    func locate(_ seq: PracticeSequence, beat: Double)
        -> (from: CouplePose, to: CouplePose, t: Double, offset: SIMD2<Double>,
            route: (via: PerRole<[SIMD2<Double>]>?, collect: PerRole<Bool>?)?)? {
        guard let first = seq.placed.first else { return nil }
        let b = min(max(beat, 0), seq.durationBeats)
        let placed = seq.placed.last { $0.startBeat <= b } ?? first
        let step = placed.step
        let turn = placed.rotation
        guard !step.movements.isEmpty else {
            let start = step.start.rotated(by: turn)
            return (start, start, 0, placed.offset, nil)
        }
        let local = b - placed.startBeat
        let index = step.movements.firstIndex { local < $0.endBeat } ?? step.movements.count - 1
        let m = step.movements[index]
        let from = index == 0 ? step.start : step.movements[index - 1].end
        let t = min(max((local - m.startBeat) / m.beats, 0), 1)
        let via = m.via.map {
            PerRole(leader: $0.leader?.map { FootPlacement.rotate($0, by: turn) },
                    follower: $0.follower?.map { FootPlacement.rotate($0, by: turn) })
        }
        return (from.rotated(by: turn), m.end.rotated(by: turn), t, placed.offset, (via, m.collect))
    }

    /// `body` is the floor position and torso yaw from `bodyPath`. Without it the body moves across
    /// this one movement on its own, from rest to rest. `lean` is the chest's forward lean in degrees; the
    /// pelvis moves back by `Embrace.hipsBack(lean:)` to balance it. `via` and `collect` shape the moving
    /// foot's path (`Movement.via`, `Movement.collect`), in the same frame as the poses.
    func solve(from: DancerPose, to: DancerPose, t: Double, offset: SIMD2<Double>,
               body: (floor: SIMD2<Double>, torso: Double)? = nil, lean: Double = 0,
               via: [SIMD2<Double>] = [], collect: Bool = true) -> BodyPose {
        let d = dimensions
        let standing = from.weight
        let moving = standing.other
        let shift = Self.smoothstep((t - Self.weightStarts) / (Self.weightArrives - Self.weightStarts))

        // Standing foot: stays put, but may pivot.
        let standFrom = from.placement(standing), standTo = to.placement(standing)
        let standPos = Self.lerp(standFrom.pos, standTo.pos, shift)
        let standYaw = Self.lerp(standFrom.angle, standTo.angle, shift)

        // Moving foot: past the standing foot and through any via points to its mark, lifting on the way.
        let moveFrom = from.placement(moving), moveTo = to.placement(moving)
        var movePos = moveTo.pos
        var lift = 0.0
        if StepValidator.distance(moveFrom.pos, moveTo.pos) > Self.stillMetres || !via.isEmpty {
            let side: Double = moving == .right ? 1 : -1
            let collectPoint = standFrom.pos + Self.right(standFrom.angle) * (side * d.collectGap)
            movePos = FootPath(start: moveFrom.pos, collect: collect ? collectPoint : nil, via: via, end: moveTo.pos)
                .position(t)
            lift = d.footLift * sin(.pi * t)
        } else {
            movePos = Self.lerp(moveFrom.pos, moveTo.pos, t)
        }
        let moveYaw = Self.lerp(moveFrom.angle, moveTo.angle, Self.smoothstep(t))

        let weightFrom = from.placement(from.weight).pos, weightTo = to.placement(to.weight).pos
        let overFeet = (body?.floor ?? Self.lerp(weightFrom, weightTo, shift)) + offset
        let torso = body?.torso ?? Self.lerp(from.torso, to.torso, shift)
        // Hips back under a leaning chest: the floor plan's forward for a yaw is (-sin, cos).
        let facing = SIMD2(-sin(torso * .pi / 180), cos(torso * .pi / 180))
        let pelvisFloor = overFeet - facing * Embrace.hipsBack(lean: lean)

        let standAnkle = Self.world(standPos + offset, height: d.ankleHeight)
        let moveAnkle = Self.world(movePos + offset, height: d.ankleHeight + lift)
        let (leftAnkle, rightAnkle) = moving == .left ? (moveAnkle, standAnkle) : (standAnkle, moveAnkle)
        let (leftYaw, rightYaw) = moving == .left ? (moveYaw, standYaw) : (standYaw, moveYaw)

        // Hips sit across the direction the feet face on average.
        let hipYaw = Self.meanAngle(leftYaw, rightYaw) ?? torso
        let across = Self.right(hipYaw) * d.hipHalfWidth
        let leftHipFloor = pelvisFloor - across, rightHipFloor = pelvisFloor + across

        // Each hip as tall as its leg allows, never lower than a deep bend, and never more than `hipDrop`
        // below the other: a leg that cannot reach lowers its own hip first, then the whole pelvis.
        let reach = 0.999 * (d.thigh + d.shin)
        func tallest(_ hip: SIMD2<Double>, _ ankle: SIMD3<Double>) -> Double {
            let flat = StepValidator.distance(hip, SIMD2(ankle.x, -ankle.z))
            return max(d.pelvisHeight - 0.3, min(d.pelvisHeight, ankle.y + max(0, reach * reach - flat * flat).squareRoot()))
        }
        let (leftHeight, rightHeight) = Self.levelled(tallest(leftHipFloor, leftAnkle),
                                                      tallest(rightHipFloor, rightAnkle), drop: d.hipDrop)
        let height = (leftHeight + rightHeight) / 2

        let leftHip = Self.world(leftHipFloor, height: leftHeight)
        let rightHip = Self.world(rightHipFloor, height: rightHeight)
        // A knee points halfway between its foot and the hips, so a foot turned out in a pivot does not
        // swing the knee sideways into the partner (DG-42).
        let (leftKnee, leftFoot) = knee(hip: leftHip, ankle: leftAnkle,
                                        yaw: Self.meanAngle(leftYaw, hipYaw) ?? hipYaw, reach: reach)
        let (rightKnee, rightFoot) = knee(hip: rightHip, ankle: rightAnkle,
                                          yaw: Self.meanAngle(rightYaw, hipYaw) ?? hipYaw, reach: reach)

        return BodyPose(pelvis: Self.world(pelvisFloor, height: height), torsoYaw: Self.wrap(torso),
                        leftHip: leftHip, rightHip: rightHip, leftKnee: leftKnee, rightKnee: rightKnee,
                        leftFoot: leftFoot, rightFoot: rightFoot,
                        leftFootYaw: Self.wrap(leftYaw), rightFootYaw: Self.wrap(rightYaw), torsoLean: lean)
    }

    /// Two hip heights brought within `drop` of each other by lowering the higher one.
    static func levelled(_ a: Double, _ b: Double, drop: Double) -> (Double, Double) {
        (min(a, b + drop), min(b, a + drop))
    }

    /// Two-bone IK. Returns the knee and the ankle, which is pulled toward the hip if out of reach.
    func knee(hip: SIMD3<Double>, ankle: SIMD3<Double>, yaw: Double, reach: Double)
        -> (SIMD3<Double>, SIMD3<Double>) {
        let thigh = dimensions.thigh, shin = dimensions.shin
        var leg = ankle - hip
        var length = Self.length(leg)
        var ankle = ankle
        if length > reach {
            leg *= reach / length
            length = reach
            ankle = hip + leg
        }
        let axis = leg / length
        let along = (thigh * thigh - shin * shin + length * length) / (2 * length)
        let out = max(0, thigh * thigh - along * along).squareRoot()
        let toes = SIMD3(-sin(yaw * .pi / 180), 0, -cos(yaw * .pi / 180))
        var bend = toes - axis * (toes * axis).sum()
        if Self.length(bend) < 1e-6 { bend = SIMD3(0, 0, -1) - axis * (-axis.z) }
        return (hip + axis * along + bend / Self.length(bend) * out, ankle)
    }

    static func world(_ p: SIMD2<Double>, height: Double) -> SIMD3<Double> {
        SIMD3(p.x, height, -p.y)
    }

    /// Floor plan unit vector to the right of a dancer facing `degrees`.
    static func right(_ degrees: Double) -> SIMD2<Double> {
        let a = degrees * .pi / 180
        return SIMD2(cos(a), sin(a))
    }

    static func meanAngle(_ a: Double, _ b: Double) -> Double? {
        let ra = a * .pi / 180, rb = b * .pi / 180
        let s = sin(ra) + sin(rb), c = cos(ra) + cos(rb)
        guard s * s + c * c > 1e-12 else { return nil }
        return atan2(s, c) * 180 / .pi
    }

    static func wrap(_ degrees: Double) -> Double {
        let r = (degrees + 180).truncatingRemainder(dividingBy: 360)
        return (r < 0 ? r + 360 : r) - 180
    }

    static func smoothstep(_ x: Double) -> Double {
        let c = min(max(x, 0), 1)
        return c * c * (3 - 2 * c)
    }

    static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
    static func lerp(_ a: SIMD2<Double>, _ b: SIMD2<Double>, _ t: Double) -> SIMD2<Double> { a + (b - a) * t }
    static func length(_ v: SIMD3<Double>) -> Double { (v * v).sum().squareRoot() }
}
