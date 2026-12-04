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

/// How a style moves the feet inside a movement (DG-108). The solver reads it from the sequence's style;
/// `.neutral` is the motion without a style, as it was before styles had their own action.
public struct StyleAction: Equatable, Sendable {
    /// The movement fraction at which the moving foot sets out, and the one by which it is on its mark.
    /// Before the first it waits beside where it was; after the second it holds on its mark while the
    /// body arrives over it.
    public var footStarts: Double
    public var footArrives: Double
    /// How far through its own travel the foot is beside the standing foot (`FootPath.collectAt`).
    public var footCollects: Double
    /// How high the moving ankle rises at the middle of its travel, metres; nil keeps
    /// `BodyDimensions.footLift`.
    public var footLift: Double?
    /// The movement fraction by which the standing foot has done its pivot, turning from t 0 while it
    /// carries all the weight; nil turns it with the weight shift instead.
    public var pivotEnds: Double?

    public init(footStarts: Double = 0, footArrives: Double = 1, footCollects: Double = 0.4,
                footLift: Double? = nil, pivotEnds: Double? = nil) {
        self.footStarts = footStarts
        self.footArrives = footArrives
        self.footCollects = footCollects
        self.footLift = footLift
        self.pivotEnds = pivotEnds
    }

    public static let neutral = StyleAction()

    /// Ballroom tango is staccato: "Take the step sharply and hold it", "step, delay the movement of the
    /// non-supporting foot, and then quickly take that second step"
    /// (https://www.rounddancing.net/dance/articles/tangogostop.html), "alternating rests and actions"
    /// (same page). The foot waits for the first fifth of the movement, travels in the next 0.55 and
    /// holds its mark for the last quarter while the body arrives. The numbers are not from a source: a
    /// narrower window swings the knee more than 5 cm in a hundredth of a beat in a one beat quick
    /// (agent-notes/feet.md), and half of the window goes to the draw in, as the knee moves fastest when
    /// the foot passes under the hip.
    /// The Argentine styles walk continuously ("Brush through on every step",
    /// https://web.mit.edu/al24406/www/dance/7june.html) and keep the whole movement.
    ///
    /// Lift (DG-108 rank 7): Argentine feet brush the floor (same page), so the ankle rises only 1 cm,
    /// about what lets the sole skim. Ballroom tango feet "pick up and place onto the floor"
    /// (https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA), so they leave it, but stay low:
    /// 2.5 cm. Both heights are not from a source; only that Argentine brushes and ballroom picks up is.
    ///
    /// Pivot (DG-108 rank 8): in the Argentine styles the standing foot turns while it carries all the
    /// weight, then the dancer steps: ochos are "Pivot Forward on the first foot", then "Step Forward with
    /// the 2nd foot" (https://sites.google.com/a/malevos-tango.com/home/tangobasics/lesson-3-pivot-ocho),
    /// with the weight kept on the pivoting foot (https://web.mit.edu/al24406/www/dance/7june.html). So the
    /// pivot is done by t 0.3, when the weight starts to leave (`CouplePoseSolver.weightStarts`); 0.3 is the
    /// audit's window, not a sourced figure. Ballroom tango keeps turning with the weight shift: no source
    /// here covers it, and turning its feet early brings the partners' legs to 0.032 m in the walks and the
    /// promenade (agent-notes/feet.md).
    public static func of(_ style: Style?) -> StyleAction {
        switch style {
        case .ballroomTango: StyleAction(footStarts: 0.2, footArrives: 0.75, footCollects: 0.5, footLift: 0.025)
        case .tango, .milonga, .vals: StyleAction(footLift: 0.01, pivotEnds: 0.3)
        case nil: .neutral
        }
    }

    /// The moving foot's own progress, 0 to 1, at movement fraction `t`.
    func footProgress(_ t: Double) -> Double {
        guard footArrives > footStarts else { return t >= footArrives ? 1 : 0 }
        return min(max((t - footStarts) / (footArrives - footStarts), 0), 1)
    }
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
            return solve(from: p, to: p, t: 0, offset: .zero, style: sequence.style)
        }
        let body = bodyPath(sequence, beat: beat, role: role)
        // The embrace's lean, as far as the space between the partners' bodies allows (DG-44).
        var lean = sequence.torsoLean(atBeat: beat)
        if lean != 0, let me = body, let partner = bodyPath(sequence, beat: beat, role: role == .leader ? .follower : .leader) {
            lean *= Embrace.leanRoom(apart: StepValidator.distance(me.floor, partner.floor))
        }
        return solve(from: from.pose(for: role), to: to.pose(for: role), t: t, offset: offset, body: body, lean: lean,
                     via: route?.via?.value(for: role) ?? [], collect: route?.collect?.value(for: role) ?? true,
                     style: sequence.style)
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
    /// foot's path (`Movement.via`, `Movement.collect`), in the same frame as the poses. `style` picks the
    /// style's action (`StyleAction.of`); nil is the neutral action.
    func solve(from: DancerPose, to: DancerPose, t: Double, offset: SIMD2<Double>,
               body: (floor: SIMD2<Double>, torso: Double)? = nil, lean: Double = 0,
               via: [SIMD2<Double>] = [], collect: Bool = true, style: Style? = nil) -> BodyPose {
        let d = dimensions
        let action = StyleAction.of(style)
        // The moving foot's own clock: a staccato style holds it before and after its quick travel.
        let footT = action.footProgress(t)
        let standing = from.weight
        let moving = standing.other
        let shift = Self.smoothstep((t - Self.weightStarts) / (Self.weightArrives - Self.weightStarts))

        // Standing foot: stays put, but may pivot.
        let standFrom = from.placement(standing), standTo = to.placement(standing)
        let standPos = Self.lerp(standFrom.pos, standTo.pos, shift)
        // The pivot is done while this foot still carries the weight, before the shift starts (DG-108 rank 8).
        let turned = action.pivotEnds.map { Self.smoothstep(t / $0) } ?? shift
        let standYaw = Self.lerp(standFrom.angle, standTo.angle, turned)

        // Moving foot: past the standing foot and through any via points to its mark, lifting on the way.
        let moveFrom = from.placement(moving), moveTo = to.placement(moving)
        var movePos = moveTo.pos
        var lift = 0.0
        if StepValidator.distance(moveFrom.pos, moveTo.pos) > Self.stillMetres || !via.isEmpty {
            let side: Double = moving == .right ? 1 : -1
            let collectPoint = standFrom.pos + Self.right(standFrom.angle) * (side * d.collectGap)
            let path = FootPath(start: moveFrom.pos, collect: collect ? collectPoint : nil, via: via, end: moveTo.pos)
            let collectsAt = action.footCollects
            movePos = Self.around(standPos, side: Self.right(standYaw) * side, at: footT) {
                path.position($0, collectAt: collectsAt)
            }
            lift = (action.footLift ?? d.footLift) * sin(.pi * footT)
        } else {
            movePos = Self.lerp(moveFrom.pos, moveTo.pos, footT)
        }
        let moveYaw = Self.lerp(moveFrom.angle, moveTo.angle, Self.smoothstep(footT))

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

        // Hips sit across the direction the feet face on average, with the standing foot's share turning
        // with the weight shift: an early pivot (`pivotEnds`) turns the foot and its knee, not the hips,
        // which kept tango.sanguchito's thighs 0.060 m apart instead of 0.073 m (agent-notes/feet.md).
        // That the hips follow the weight is a solver choice for clearance, not from a source.
        let standHipYaw = Self.lerp(standFrom.angle, standTo.angle, shift)
        let hipYaw = (moving == .left ? Self.meanAngle(moveYaw, standHipYaw)
                                      : Self.meanAngle(standHipYaw, moveYaw)) ?? torso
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

    /// The closest the free ankle comes to the standing ankle while it passes (DG-108 rank 3): the free
    /// foot passes beside the standing foot, never through it. 6 cm between ankle centres lets the ankles
    /// brush as they pass; it is not a sourced figure. The movement audit used 7 cm, but at 7 cm the
    /// follower's detour in tango.sanguchito brings the partners' shins to 0.051 m, under the 0.06 m leg
    /// clearance (agent-notes/feet.md). The collect point sits at 8 cm.
    static let ankleGap = 0.06

    /// The free foot's floor point at its progress `u`, sent around the standing ankle at `centre`: where
    /// `path` would come closer than `ankleGap`, the foot follows the circle of that radius from where
    /// the path enters it to where it leaves, the short way round, or towards `side` when both ways are
    /// about as long. A path that starts or ends inside the circle (a close) is left alone.
    static func around(_ centre: SIMD2<Double>, side: SIMD2<Double>, at u: Double,
                       path: (Double) -> SIMD2<Double>) -> SIMD2<Double> {
        let r = ankleGap
        func inside(_ u: Double) -> Bool { StepValidator.distance(path(u), centre) < r }
        if inside(0) || inside(1) { return path(u) }
        let n = 48
        var first: Int?, last: Int?
        for k in 1..<n where inside(Double(k) / Double(n)) {
            if first == nil { first = k }
            last = k
        }
        guard let first, let last else { return path(u) }
        // The boundary crossings, between the samples either side of them.
        func edge(_ outside: Double, _ within: Double) -> Double {
            var (a, b) = (outside, within)
            for _ in 0..<20 {
                let m = (a + b) / 2
                if inside(m) { b = m } else { a = m }
            }
            return a
        }
        let enter = edge(Double(first - 1) / Double(n), Double(first) / Double(n))
        let leave = edge(Double(last + 1) / Double(n), Double(last) / Double(n))
        guard u > enter, u < leave, leave > enter else { return path(u) }
        let a = path(enter) - centre, b = path(leave) - centre
        let from = atan2(a.y, a.x)
        var turn = atan2(b.y, b.x) - from
        turn = atan2(sin(turn), cos(turn))
        if abs(turn) > 0.9 * .pi {
            let mid = from + turn / 2
            if cos(mid) * side.x + sin(mid) * side.y < 0 { turn -= (turn > 0 ? 2 : -2) * .pi }
        }
        // Round the arc at the pace the path itself keeps between the two crossings, so a style's timing
        // (a staccato foot's quick travel) carries through the detour.
        let pIn = path(enter), chord = path(leave) - pIn
        let along = ((path(u) - pIn) * chord).sum() / max((chord * chord).sum(), 1e-12)
        let angle = from + turn * min(max(along, 0), 1)
        return centre + SIMD2(cos(angle), sin(angle)) * r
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
