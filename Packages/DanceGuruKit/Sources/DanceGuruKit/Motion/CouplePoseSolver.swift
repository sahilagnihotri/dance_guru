import Foundation
import Synchronization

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
    /// How far beside the standing foot the moving foot passes when it collects, centreline to centreline. Sourced
    /// as about one ankle breadth (DG-138, round 13 ruling R1, agent-notes/research-r13.md): every tango source has
    /// the feet collect touching or close ("Collection is the bringing together of the two feet, side by side",
    /// https://www.argentinetangosoutheast.co.uk/tango-lexicon.html; "Pivots should be made with the ankles close
    /// together", https://fredosaurus.com/tango/giro/), and feet side by side with their inner ankles touching have
    /// centrelines about one ankle breadth apart. ANSUR II bimalleolar breadth (https://www.openlab.psu.edu/ansur2/):
    /// women 67.0 mm, men 74.8 mm; scaled to the rig as agent-notes/distance-research.md scales the hold (follower
    /// x1.118, leader x1.082): 0.075 m and 0.081 m. The default 0.08 is within 5 mm of both, so one value serves
    /// both roles.
    public var collectGap: Double
    /// How much lower one hip joint may sit than the other. When a wide stance means a leg cannot reach
    /// from a level pelvis, that leg's hip drops first, up to this much, so the standing leg stays nearly
    /// straight instead of the whole body sinking onto a bent knee (DG-42: bent standing knees met the
    /// partner's knees in the walks). The solver rounds this limit (`softLevelled`, DG-41), so the higher hip
    /// starts to follow the lower one about 1 cm before it, as 0.04 m did when it was a hard limit; at 0.04 the
    /// rounding dipped the higher hip enough to bend its knee into the partner (tango.basic8 legs 0.068 m, under
    /// ClearanceMarginTests' 0.072 m), at 0.05 it does not. Unsourced tuning.
    public var hipDrop: Double

    public init(thigh: Double = 0.45, shin: Double = 0.43, pelvisHeight: Double = 0.95, footLift: Double = 0.04,
                ankleHeight: Double = 0.08, hipHalfWidth: Double = 0.09, collectGap: Double = 0.08,
                hipDrop: Double = 0.05) {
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
    /// How high the moving ankle rises at the middle of its travel, metres; nil keeps
    /// `BodyDimensions.footLift`.
    public var footLift: Double?
    /// The movement fraction by which the standing foot has done its pivot, turning from t 0 while it
    /// carries all the weight; nil turns it with the weight shift instead.
    public var pivotEnds: Double?
    /// The movement fraction at which that pivot starts: 0 unless the free foot is still coming in to the standing
    /// ankle when it would start (`CouplePoseSolver.collectedPivot`).
    public var pivotStarts = 0.0

    public init(footStarts: Double = 0, footArrives: Double = 1, footLift: Double? = nil, pivotEnds: Double? = nil) {
        self.footStarts = footStarts
        self.footArrives = footArrives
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
    /// (agent-notes/feet.md). Inside the window the foot brushes through the collect point without
    /// stopping (`FootPath`), as in every style.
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
        case .ballroomTango: StyleAction(footStarts: 0.2, footArrives: 0.75, footLift: 0.025)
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
        posed(sequence: sequence, atBeat: beat, role: role).pose
    }

    /// `pose(sequence:atBeat:role:)` with the floor plan move the free foot takes aside to pass its standing
    /// foot (`besidePlan`), zero when it takes none, so a test can measure that move on its own, and whether the
    /// free foot takes a `BesideRoute` instead (DG-164).
    func posed(sequence: PracticeSequence, atBeat beat: Double, role: Role) -> (pose: BodyPose, aside: SIMD2<Double>, routed: Bool) {
        guard let (from, to, t, offset, route) = locate(sequence, beat: beat) else {
            let p = Self.neutral.pose(for: role)
            return solved(from: p, to: p, t: 0, offset: .zero, style: sequence.style)
        }
        let body = bodyPath(sequence, beat: beat, role: role)
        // The embrace's lean, as far as the space between the partners' bodies allows (DG-44).
        var lean = sequence.torsoLean(atBeat: beat)
        if lean != 0, let me = body, let partner = bodyPath(sequence, beat: beat, role: role == .leader ? .follower : .leader) {
            lean *= Embrace.leanRoom(apart: StepValidator.distance(me.floor, partner.floor))
        }
        return solved(from: from.pose(for: role), to: to.pose(for: role), t: t, offset: offset, body: body, lean: lean,
                      via: route?.via?.value(for: role) ?? [], collect: route?.collect?.value(for: role) ?? true,
                      freeLeg: route?.freeLeg?.value(for: role), style: sequence.style,
                      chestFromPelvis: chestCap(sequence, beat: beat))
    }

    /// The chest to pelvis cap of the step under `beat` (`Step.chestFromPelvis`).
    func chestCap(_ seq: PracticeSequence, beat: Double) -> Double {
        let b = min(max(beat, 0), seq.durationBeats)
        let placed = seq.placed.last { $0.startBeat <= b } ?? seq.placed.first
        return placed?.step.chestFromPelvis ?? Dissociation.chestFromPelvis
    }

    /// The movement under `beat`: the pose it starts from, the pose it ends in (both turned by the step's
    /// rotation), how far through it is, the step's offset, and the movement's via points (turned the
    /// same way) and collect flags, nil for a step without movements. Beats outside the sequence are
    /// clamped to its ends.
    func locate(_ seq: PracticeSequence, beat: Double)
        -> (from: CouplePose, to: CouplePose, t: Double, offset: SIMD2<Double>,
            route: (via: PerRole<[SIMD2<Double>]>?, collect: PerRole<Bool>?, freeLeg: PerRole<FreeLeg>?)?)? {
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
        return (from.rotated(by: turn), m.end.rotated(by: turn), t, placed.offset, (via, m.collect, m.freeLeg))
    }

    /// `body` is the floor position and torso yaw from `bodyPath`. Without it the body moves across
    /// this one movement on its own, from rest to rest. `lean` is the chest's forward lean in degrees; the
    /// pelvis moves back by `Embrace.hipsBack(lean:)` to balance it. `via` and `collect` shape the moving
    /// foot's path (`Movement.via`, `Movement.collect`), in the same frame as the poses. `style` picks the
    /// style's action (`StyleAction.of`); nil is the neutral action.
    func solve(from: DancerPose, to: DancerPose, t: Double, offset: SIMD2<Double>,
               body: (floor: SIMD2<Double>, torso: Double)? = nil, lean: Double = 0,
               via: [SIMD2<Double>] = [], collect: Bool = true, freeLeg: FreeLeg? = nil, style: Style? = nil) -> BodyPose {
        solved(from: from, to: to, t: t, offset: offset, body: body, lean: lean, via: via, collect: collect,
               freeLeg: freeLeg, style: style).pose
    }

    /// `solve` with the free foot's move aside (`posed`).
    func solved(from: DancerPose, to: DancerPose, t: Double, offset: SIMD2<Double>,
                body: (floor: SIMD2<Double>, torso: Double)? = nil, lean: Double = 0,
                via: [SIMD2<Double>] = [], collect: Bool = true, freeLeg: FreeLeg? = nil, style: Style? = nil,
                chestFromPelvis: Double = Dissociation.chestFromPelvis, collectedPivot: Bool = true)
        -> (pose: BodyPose, aside: SIMD2<Double>, routed: Bool) {
        let d = dimensions
        var action = StyleAction.of(style)
        // The moving foot's own clock: a staccato style holds it before and after its quick travel.
        let footT = action.footProgress(t)
        let standing = from.weight
        let moving = standing.other
        let shift = Self.smoothstep((t - Self.weightStarts) / (Self.weightArrives - Self.weightStarts))

        // Standing foot: stays put, but may pivot.
        let standFrom = from.placement(standing), standTo = to.placement(standing)
        // DG-138: a pivot that the free foot can only pass collected beside if it is still turning when the foot
        // arrives lasts until it arrives (`latePivot`).
        if via.isEmpty, collect, let late = Self.latePivot(moveFrom: from.placement(moving), moveTo: to.placement(moving),
                                                           standFrom: standFrom, standTo: standTo,
                                                           collectGap: d.collectGap, action: action,
                                                           natural: moving == .right ? 1 : -1) {
            action.pivotEnds = late
        }
        // DG-181: a pivot the free foot rides collected beside the standing ankle turns only once that foot is in
        // (`collectedPivot`).
        if collectedPivot, via.isEmpty, collect, action.pivotEnds != nil,
           let window = self.collectedPivot(from: from, to: to, freeLeg: freeLeg, style: style, action: action) {
            action.pivotStarts = window.starts
            action.pivotEnds = window.ends
        }
        let standPos = Self.lerp(standFrom.pos, standTo.pos, shift)
        // The pivot is done while this foot still carries the weight, before the shift starts (DG-108 rank 8).
        let turned = action.pivotEnds.map { Self.smoothstep((t - action.pivotStarts) / ($0 - action.pivotStarts)) } ?? shift
        let standYaw = Self.lerp(standFrom.angle, standTo.angle, turned)

        // Moving foot: past the standing foot and through any via points to its mark, lifting on the way.
        let moveFrom = from.placement(moving), moveTo = to.placement(moving)
        var movePos = moveTo.pos
        var lift = 0.0
        // How far into its free leg shape (`FreeLeg`) the moving leg is: 0 on the floor, 1 at the middle.
        var legShape = 0.0
        var asideMove = SIMD2<Double>.zero
        var routeYaw: Double?
        var routeOnFloor = false
        if StepValidator.distance(moveFrom.pos, moveTo.pos) > Self.stillMetres || !via.isEmpty {
            let side: Double = moving == .right ? 1 : -1
            let collectPoint = standFrom.pos + Self.right(standFrom.angle) * (side * d.collectGap)
            let path = FootPath(start: moveFrom.pos, collect: collect ? collectPoint : nil, via: via, end: moveTo.pos)
            let sideWay = Self.right(standYaw) * side
            let (passing, usesSide) = Self.aroundUsingSide(standPos, side: sideWay, path: path.position)
            // The standing foot and the free foot over this whole movement, by the foot's own clock, so the
            // move aside is one fixed profile per movement and never jumps from frame to frame.
            let standAt = { (u: Double) -> (pos: SIMD2<Double>, yaw: Double) in
                let s = action.footArrives > action.footStarts
                    ? action.footStarts + u * (action.footArrives - action.footStarts) : action.footArrives
                let sh = Self.smoothstep((s - Self.weightStarts) / (Self.weightArrives - Self.weightStarts))
                let tu = action.pivotEnds.map { Self.smoothstep((s - action.pivotStarts) / ($0 - action.pivotStarts)) } ?? sh
                return (Self.lerp(standFrom.pos, standTo.pos, sh), Self.lerp(standFrom.angle, standTo.angle, tu))
            }
            let freeAt = { (u: Double) -> (pos: SIMD2<Double>, yaw: Double) in
                (passing(u), Self.lerp(moveFrom.angle, moveTo.angle, Self.smoothstep(u)))
            }
            // The plan depends only on the movement and on where `around` sends the foot, so it is worked out
            // once and kept (DG-146): working it out for every pose made the solver several times slower. The
            // key is everything `standAt` and `freeAt` read.
            //
            // DG-156: a foot that goes round the standing ankle the way `sideWay` chooses (`usesSide`) takes no
            // move aside, so the key never needs the standing foot's turn at this moment. That way round crosses
            // the ankleGap ring nearly through its middle (more than 0.9 of a half turn), so its arc comes within
            // 0.05 of a half turn (9 degrees) of the standing foot's own line, 0.06 m ahead of its ankle or behind
            // it. There the free ankle, which lies on the free foot's centreline, is at most 0.06 sin 9 degrees,
            // about 0.01 m, from the standing foot's centreline (0.014 m behind, past the 0.05 m heel), so passing
            // beside at `footGap` 0.046 m would need a move aside of more than 0.03 m, over `besideMost` plus the
            // centimetre `besideNeeded` searches, and `besidePlan` returns none. That is an argument for a still
            // standing foot, not a proof: the plan samples the path, and the standing foot may slide and turn while
            // the free one passes. So the plan is skipped outright here, and the claim is measured: on 2026-12-04
            // (agent-notes/solver-r9.md): 3601 such solves in the bundled steps and 99710 in 20000 random
            // movements, none with a plan. CouplePoseSolverTests.goingRoundTheAnkleTakesNoMoveAside holds the claim, and
            // SolverRoundTheAnkleTests.solverSkipsTheMoveAsideGoingRoundTheAnkle the skip itself (DG-159).
            let plan: Beside
            if usesSide {
                plan = .none
            } else {
                let key = Self.besideKey(side: side, collectGap: d.collectGap, collect: collect, action: action,
                                         moveFrom: moveFrom, moveTo: moveTo, standFrom: standFrom, standTo: standTo,
                                         standPos: standPos, via: via)
                plan = Self.besidePlans.withLock { $0[key] } ?? {
                    let made = Self.besidePlan(natural: side, stand: standAt, free: freeAt)
                    Self.besidePlans.withLock { plans in
                        if plans.count >= Self.besidePlansKept { plans.removeAll(keepingCapacity: true) }
                        plans[key] = made
                    }
                    return made
                }()
            }
            asideMove = Self.right(standAt(footT).yaw) * plan.at(footT, free: freeAt(footT).pos)
            movePos = passing(footT) + asideMove
            // DG-138: where that way still runs the free foot through the standing foot, it collects beside the
            // standing ankle, turns with it while it pivots, and steps out from beside it (`BesideRoute`), if that
            // keeps it clear. Worked out once per movement and kept, like the plan. Only for a standing foot that
            // does not slide, so the way it is chosen by cannot change from one moment to the next.
            if via.isEmpty, collect, StepValidator.distance(standFrom.pos, standTo.pos) <= Self.stillMetres {
                let key = Self.besideKey(side: side, collectGap: d.collectGap, collect: collect, action: action,
                                         moveFrom: moveFrom, moveTo: moveTo, standFrom: standFrom, standTo: standTo,
                                         standPos: standPos, via: via)
                let route = Self.besideRoutes.withLock { $0[key] } ?? {
                    let made = Self.besideRoute(moveFrom: moveFrom, moveTo: moveTo, collectGap: d.collectGap,
                                                action: action, natural: side, stand: standAt, today: { u in
                        let p = passing(u)
                        return (p + Self.right(standAt(u).yaw) * plan.at(u, free: p), freeAt(u).yaw)
                    })
                    Self.besideRoutes.withLock { routes in
                        if routes.count >= Self.besidePlansKept { routes.removeAll(keepingCapacity: true) }
                        routes[key] = .some(made)
                    }
                    return made
                }()
                if let route {
                    let r = route.at(footT, stand: standAt)
                    movePos = r.pos
                    routeYaw = r.yaw
                    asideMove = .zero
                    routeOnFloor = route.onFloor
                }
            }
            // sin squared, not sin: the foot leaves and meets the floor with no upward speed, so the leg's reach
            // and with it the hip height do not change rate at a stroke when the foot sets out (DG-41).
            let rise = sin(.pi * footT)
            legShape = rise * rise
            let peak = freeLeg?.ankleHeight.map { max(0, $0 - d.ankleHeight) } ?? action.footLift ?? d.footLift
            lift = routeOnFloor ? 0 : peak * legShape
        } else {
            movePos = Self.lerp(moveFrom.pos, moveTo.pos, footT)
        }
        let moveYaw = routeYaw ?? Self.lerp(moveFrom.angle, moveTo.angle, Self.smoothstep(footT))

        let weightFrom = from.placement(from.weight).pos, weightTo = to.placement(to.weight).pos
        let overFeet = (body?.floor ?? Self.lerp(weightFrom, weightTo, shift)) + offset
        let stepTorso = body?.torso ?? Self.lerp(from.torso, to.torso, shift)

        let standAnkle = Self.world(standPos + offset, height: d.ankleHeight)
        let moveAnkle = Self.world(movePos + offset, height: d.ankleHeight + lift)
        var (leftAnkle, rightAnkle) = moving == .left ? (moveAnkle, standAnkle) : (standAnkle, moveAnkle)
        let (leftYaw, rightYaw) = moving == .left ? (moveYaw, standYaw) : (standYaw, moveYaw)

        // Hips sit across the direction the feet face on average, with the standing foot's share turning
        // with the weight shift: an early pivot (`pivotEnds`) turns the foot and its knee, not the hips,
        // which kept tango.sanguchito's thighs 0.060 m apart instead of 0.073 m (agent-notes/feet.md).
        // That the hips follow the weight is a solver choice for clearance, not from a source.
        let standHipYaw = Self.lerp(standFrom.angle, standTo.angle, shift)
        let feetHipYaw = (moving == .left ? Self.meanAngle(moveYaw, standHipYaw)
                                          : Self.meanAngle(standHipYaw, moveYaw)) ?? stepTorso
        // Past a 60 deg twist the pelvis turns toward the chest and the chest gives way (DG-138, T4, `Dissociation`).
        // A pose may ask its pelvis toward the chest whatever the twist (`DancerPose.pelvisTowardChest`, U1).
        let toward = Self.lerp(from.pelvisTowardChest ?? 0, to.pelvisTowardChest ?? 0, shift)
        let (hipYaw, torso) = Dissociation.limited(hips: feetHipYaw, chest: stepTorso,
                                                     chestFromPelvis: chestFromPelvis, toward: toward)
        // Hips back under a leaning chest: the floor plan's forward for a yaw is (-sin, cos).
        let facing = SIMD2(-sin(torso * .pi / 180), cos(torso * .pi / 180))
        let pelvisFloor = overFeet - facing * Embrace.hipsBack(lean: lean)
        let across = Self.right(hipYaw) * d.hipHalfWidth
        let leftHipFloor = pelvisFloor - across, rightHipFloor = pelvisFloor + across

        // Each hip as tall as its leg allows, never lower than a deep bend, and never more than `hipDrop`
        // below the other: a leg that cannot reach lowers its own hip first, then the whole pelvis. Both limits are
        // rounded (`softMin`, DG-41), so the height's rate never jumps where one takes over from another.
        let reach = 0.999 * (d.thigh + d.shin)
        func tallest(_ hip: SIMD2<Double>, _ ankle: SIMD3<Double>) -> Double {
            let flat = StepValidator.distance(hip, SIMD2(ankle.x, -ankle.z))
            return max(d.pelvisHeight - 0.3,
                       Self.softMin(d.pelvisHeight, ankle.y + max(0, reach * reach - flat * flat).squareRoot(),
                                    width: Self.heightEase))
        }
        let (leftHeight, rightHeight) = Self.softLevelled(tallest(leftHipFloor, leftAnkle),
                                                      tallest(rightHipFloor, rightAnkle), drop: d.hipDrop)
        let height = (leftHeight + rightHeight) / 2

        let leftHip = Self.world(leftHipFloor, height: leftHeight)
        let rightHip = Self.world(rightHipFloor, height: rightHeight)
        // DG-70: a free leg that bends its knee (`FreeLeg.kneeBend`) brings its ankle in toward the hip, and up as
        // far as it must, eased in and out with the lift.
        if let bend = freeLeg?.kneeBend, legShape > 0 {
            let hip = moving == .left ? leftHip : rightHip
            let ankle = moving == .left ? leftAnkle : rightAnkle
            let bent = Self.ankleFor(kneeBend: bend, hip: hip, ankle: ankle, thigh: d.thigh, shin: d.shin)
            let shaped = ankle + (bent - ankle) * legShape
            if moving == .left { leftAnkle = shaped } else { rightAnkle = shaped }
        }
        // A knee points halfway between its foot and the hips, so a foot turned out in a pivot does not
        // swing the knee sideways into the partner (DG-42).
        let (leftKnee, leftFoot) = knee(hip: leftHip, ankle: leftAnkle,
                                        yaw: Self.meanAngle(leftYaw, hipYaw) ?? hipYaw, reach: reach)
        let (rightKnee, rightFoot) = knee(hip: rightHip, ankle: rightAnkle,
                                          yaw: Self.meanAngle(rightYaw, hipYaw) ?? hipYaw, reach: reach)

        let pose = BodyPose(pelvis: Self.world(pelvisFloor, height: height), torsoYaw: Self.wrap(torso),
                            leftHip: leftHip, rightHip: rightHip, leftKnee: leftKnee, rightKnee: rightKnee,
                            leftFoot: leftFoot, rightFoot: rightFoot,
                            leftFootYaw: Self.wrap(leftYaw), rightFootYaw: Self.wrap(rightYaw), torsoLean: lean)
        return (pose, asideMove, routeYaw != nil)
    }

    /// Two hip heights brought within `drop` of each other by lowering the higher one. HumanRetarget.refit and
    /// PoseDetail level the model's hips with it.
    static func levelled(_ a: Double, _ b: Double, drop: Double) -> (Double, Double) {
        (min(a, b + drop), min(b, a + drop))
    }

    /// `levelled` with the limit rounded by `softMin` (DG-41), so the higher hip eases onto the lower one where
    /// it starts to follow it instead of changing rate at a stroke. The solver's own hips use it.
    static func softLevelled(_ a: Double, _ b: Double, drop: Double) -> (Double, Double) {
        (softMin(a, b + drop, width: heightEase), softMin(b, a + drop, width: heightEase))
    }

    /// The lesser of `a` and `b`, rounded off where they come within `width` of each other (a quadratic smooth
    /// minimum): never more than `min(a, b)`, at most `width / 4` under it where they meet, and equal to it
    /// once they are `width` apart. Its slope moves from one argument's to the other's over that band instead
    /// of at a corner, so a hip that comes up against its standing height, or against the other hip, eases into
    /// it rather than stopping dead (DG-41). Being never more than the hard minimum keeps every leg within reach,
    /// so the ankles still land exactly on their marks. Applied to `pelvisHeight` and a leg's reach it lowers a
    /// dancer whose leg reaches just over `pelvisHeight` by at most `width / 4`.
    static func softMin(_ a: Double, _ b: Double, width: Double) -> Double {
        let h = max(width - abs(a - b), 0) / width
        return min(a, b) - h * h * width / 4
    }

    /// The band over which `softMin` rounds the hip heights, metres (DG-41). Unsourced tuning, measured on
    /// 2026-12-05 (agent-notes/solver-r10.md): at 0.02 the worst change of rate in one 0.01 beat over
    /// generated ballroom sequences falls from 0.268 to 0.106 m per beat (with the eased lift). Wider smooths
    /// more but lowers a dancer standing over one foot, whose legs reach only 4 to 9 mm over `pelvisHeight`, by
    /// up to `heightEase / 4`.
    static let heightEase = 0.02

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

    /// Where an ankle must be for a knee between `hip` and it to bend `kneeBend` degrees from straight (DG-70):
    /// at the hip to ankle distance the law of cosines gives for the bone lengths, kept no lower than `ankle`
    /// and in the same direction from the hip on the floor plan, raised only when that distance is too short to
    /// reach down to `ankle`'s height.
    static func ankleFor(kneeBend: Double, hip: SIMD3<Double>, ankle: SIMD3<Double>, thigh: Double, shin: Double) -> SIMD3<Double> {
        let k = min(max(kneeBend, 0), 170) * .pi / 180
        let reach = (thigh * thigh + shin * shin + 2 * thigh * shin * cos(k)).squareRoot()
        let drop = min(hip.y - ankle.y, reach)
        let flat = max(0, reach * reach - drop * drop).squareRoot()
        var way = SIMD2(ankle.x - hip.x, ankle.z - hip.z)
        let wayLength = (way * way).sum().squareRoot()
        // Straight under the hip there is no way to come in along: the ankle rises instead.
        guard wayLength > 1e-9 else { return SIMD3(hip.x, hip.y - reach, hip.z) }
        way /= wayLength
        return SIMD3(hip.x + way.x * flat, hip.y - drop, hip.z + way.y * flat)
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
                       path: @escaping (Double) -> SIMD2<Double>) -> SIMD2<Double> {
        around(centre, side: side, path: path)(u)
    }

    /// `around(_:side:at:path:)` for every progress at once: the crossings are found once.
    static func around(_ centre: SIMD2<Double>, side: SIMD2<Double>,
                       path: @escaping (Double) -> SIMD2<Double>) -> (Double) -> SIMD2<Double> {
        aroundUsingSide(centre, side: side, path: path).path
    }

    /// `around(_:side:path:)`, and whether `side` chose the way round: when it did not, the path is the same
    /// whatever `side` is.
    static func aroundUsingSide(_ centre: SIMD2<Double>, side: SIMD2<Double>,
                                path: @escaping (Double) -> SIMD2<Double>)
        -> (path: (Double) -> SIMD2<Double>, usesSide: Bool) {
        let r = ankleGap
        func inside(_ u: Double) -> Bool { StepValidator.distance(path(u), centre) < r }
        if inside(0) || inside(1) { return (path, false) }
        let n = 48
        var first: Int?, last: Int?
        for k in 1..<n where inside(Double(k) / Double(n)) {
            if first == nil { first = k }
            last = k
        }
        guard let first, let last else { return (path, false) }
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
        guard leave > enter else { return (path, false) }
        let a = path(enter) - centre, b = path(leave) - centre
        let from = atan2(a.y, a.x)
        var turn = atan2(b.y, b.x) - from
        turn = atan2(sin(turn), cos(turn))
        let usesSide = abs(turn) > 0.9 * .pi
        if usesSide {
            let mid = from + turn / 2
            if cos(mid) * side.x + sin(mid) * side.y < 0 { turn -= (turn > 0 ? 2 : -2) * .pi }
        }
        // Round the arc at the pace the path itself keeps between the two crossings, so a style's timing
        // (a staccato foot's quick travel) carries through the detour.
        let pIn = path(enter), chord = path(leave) - pIn
        let chord2 = max((chord * chord).sum(), 1e-12)
        func arcAngle(_ u: Double) -> Double { from + turn * ((path(u) - pIn) * chord).sum() / chord2 }
        // DG-157: joined at the crossings outright, the arc met the path at an angle and at another pace, so the
        // foot's speed stepped there. Between the crossings the foot keeps the path's own distance from the ankle
        // at the arc's angle (`round`); everywhere its distance is rounded up onto the ring (`softMax` over
        // `aroundBand`, `ringed`), so it never comes inside and has no corner where it meets the ring. Over a short
        // stretch before the crossing (and after the other one) the foot takes on the arc's velocity gradually:
        // path + velocity gap * (u - enter) * g, g a smoothstep from 0 to 1 over the stretch, so both the place and
        // the velocity meet the arc's at the crossing and the path's at the stretch's far end. The stretch is
        // `aroundEase` of the detour's progress, as far as the marks allow; at the marks nothing changes.
        let span = leave - enter
        let ease = aroundEase * max(span, aroundSpanLeast)
        let before = min(enter, ease), after = min(1 - leave, ease)
        let du = 1e-6
        // The way round before its distance is rounded onto the ring: the arc's angle at the path's own distance.
        func round(_ u: Double) -> SIMD2<Double> {
            let p = path(u) - centre, d = (p * p).sum().squareRoot(), a = arcAngle(u)
            return centre + SIMD2(cos(a), sin(a)) * d
        }
        func velocity(_ f: (Double) -> SIMD2<Double>, _ u: Double) -> SIMD2<Double> { (f(u + du) - f(u - du)) / (2 * du) }
        // DG-41: outside the crossings the foot takes on the arc's velocity on the floor plan, not its angular rate.
        // Eased in angle, the gap in angular rate swung the foot sideways by the gap times its distance from the
        // ankle, which grows fast as it leaves, so it hooked out and back (tango.media.luna follower 4). In the floor
        // plan the correction is the velocity gap times the time to the crossing, bounded whatever the distance.
        let gapIn = velocity(round, enter + du) - velocity(path, enter)
        let gapOut = velocity(round, leave - du) - velocity(path, leave)
        func ringed(_ q: SIMD2<Double>) -> SIMD2<Double> {
            let p = q - centre, d = (p * p).sum().squareRoot()
            guard d > 1e-12 else { return q }
            return centre + p / d * softMax(d, r, width: aroundBand)
        }
        return ({ u in
            if u >= enter, u <= leave { return ringed(round(u)) }
            if u < enter, before > 0, u > enter - before {
                return ringed(path(u) + gapIn * ((u - enter) * smoothstep((u - (enter - before)) / before)))
            }
            if u > leave, after > 0, u < leave + after {
                return ringed(path(u) + gapOut * ((u - leave) * smoothstep(((leave + after) - u) / after)))
            }
            let p = path(u) - centre
            guard (p * p).sum().squareRoot() < r + aroundBand else { return path(u) }
            return ringed(path(u))
        }, usesSide)
    }

    /// The greater of `a` and `b`, rounded off where they come within `width` (a quadratic smooth maximum, the
    /// mirror of `softMin`): never less than `max(a, b)`.
    static func softMax(_ a: Double, _ b: Double, width: Double) -> Double {
        let h = max(width - abs(a - b), 0) / width
        return max(a, b) + h * h * width / 4
    }

    /// How far before and after the stretch inside the ankle ring the free foot eases onto the arc's velocity, as a
    /// share of that stretch's progress (counted as at least `aroundSpanLeast`, so a foot that
    /// is inside only briefly still turns over a usable stretch), and the band over which its distance from the ankle
    /// is rounded up onto the ring (DG-157). Unsourced tuning, measured on 2026-12-05 (agent-notes/solver-r10.md). DG-41,
    /// round 12 (agent-notes/solver-r12.md): the worst tango pelvis rate jump, the foot hooking out of the arc in
    /// tango.media.luna follower movement 4, reads 0.2398 m per beat at ease 0.25, 0.2092 at 0.35, 0.2121 at 0.5; with
    /// the least span at 0.25 instead it falls to 0.2036 but the move aside fixtures fail (CouplePoseSolverTests,
    /// narrowest 0.009 m). 0.35 kept every suite green. With the ease in the floor plan instead of in the angle (the
    /// hook was the angular rate gap times a distance that grows as the foot leaves): 0.1247 at 0.35, 0.0974 at 0.5,
    /// 0.0843 at 0.6, but at 0.6 four of CouplePoseSolverTests' kept plan pairs give the same move aside. 0.5.
    static let aroundEase = 0.5, aroundSpanLeast = 0.15, aroundBand = 0.01

    /// A foot on the floor plan, for keeping the free foot off the standing one (DG-138): its centreline from
    /// the heel, 0.05 m behind the ankle (`FootShape.heelBack`), to the toe, 0.20 m ahead, as
    /// OwnFeetClearanceTests measures it. The free foot's centreline keeps `footGap` from the standing
    /// foot's: half the mannequin's 0.09 m foot box (App/Sources/Figures/Mannequin.swift), so the two at most
    /// brush side by side, plus 1 mm so the edge still clears when sampled (the 1 mm is unsourced tuning).
    static let footBack = 0.05, footAhead = 0.20, footGap = 0.046
    /// The furthest the free foot is moved aside to pass beside the standing foot, searched in whole
    /// centimetres, so a pass needing up to 1 cm over it is still taken. Unsourced tuning: at 6 cm the
    /// ballroom tango side step moved the follower's free left 2.5 cm nearer his legs and her grounding fell
    /// back for one frame (FeetMotionTests, ballroomGroundingNeverJumps, 8.5 degrees); at 2 cm it holds. A
    /// pass that needs more is left as it is: a cross the marks chart through the standing foot, or a pivot
    /// turning across it.
    static let besideMost = 0.02
    /// The longest the free foot takes to ease aside before the pass, and back after it, as a share of its
    /// travel. Unsourced tuning: long enough that the ease adds little to the foot's own acceleration, short
    /// enough that a step which passes late does not bow aside from its first mark.
    static let besideEase = 0.25
    /// The slowest the moved foot may go through the middle of its travel, as a share of its fastest, so it
    /// keeps its speed through the collect point (FeetMotionTests). Unsourced: at 0.3 six movements still
    /// slowed below that test's bound, at 0.4 none do.
    static let besideSlowest = 0.4
    /// DG-161: the moved foot need be no faster through the middle than this share of the free foot's own slowest
    /// there without the move aside, where that is the lower bound: a foot that already slows round a sharp bend
    /// (down to `FootPath.restFloor`) or into a turn back (`FootPath.turnBackFloor`) keeps its move aside. Unsourced: with `restFloor` 0.35 and `besideSlowest` alone,
    /// ballroom.tango.side.step follower 2 and tango.sanguchito leader 8 lose their plans and their own feet gap
    /// (0.029 m each, OwnFeetClearanceTests); at this share both keep it and FeetMotionTests still finds every
    /// brushing foot at speed (agent-notes/path-r10.md).
    static let besideSlowestShare = 0.4
    /// How close a step that already came in near the standing foot must still come with the move aside:
    /// under the 0.15 m CouplePoseSolverTests holds long steps to, with 1 cm to spare. Unsourced.
    static let besideComesIn = 0.14

    /// The closest distance between two feet's centrelines, ankles `a` and `b` on the floor plan, yaws in
    /// degrees.
    static func footGapBetween(_ a: SIMD2<Double>, _ aYaw: Double, _ b: SIMD2<Double>, _ bYaw: Double) -> Double {
        func line(_ p: SIMD2<Double>, _ yaw: Double) -> (SIMD3<Double>, SIMD3<Double>) {
            let r = yaw * .pi / 180, f = SIMD3(-sin(r), 0, -cos(r)), w = SIMD3(p.x, 0, -p.y)
            return (w - f * footBack, w + f * footAhead)
        }
        let x = line(a, aYaw), y = line(b, bYaw)
        return PoseDetail.segmentDistance(x.0, x.1, y.0, y.1)
    }

    /// The least move along the standing foot's right, times `sign`, that puts the free foot at `point`
    /// (turned `freeYaw`) `footGap` clear of the standing foot at `centre` (turned `standYaw`), or nil when
    /// it needs more than `besideMost` (to the next whole centimetre).
    static func besideNeeded(_ centre: SIMD2<Double>, yaw standYaw: Double, toward sign: Double,
                             point: SIMD2<Double>, freeYaw: Double) -> Double? {
        let r = right(standYaw) * sign
        func clear(_ m: Double) -> Bool { footGapBetween(point + r * m, freeYaw, centre, standYaw) >= footGap }
        if clear(0) { return 0 }
        var lo = 0.0, hi = 0.0
        while true {
            hi += 0.01
            if hi > besideMost + 0.01 { return nil }
            if clear(hi) { break }
            lo = hi
        }
        for _ in 0..<20 {
            let m = (lo + hi) / 2
            if clear(m) { hi = m } else { lo = m }
        }
        return hi
    }

    /// How far the free foot is moved aside, along the standing foot's right times `sign`, over its progress
    /// (DG-138, DG-144): nothing up to `start`, then easing out with a quintic smootherstep, so position,
    /// speed and acceleration are all continuous, to `height` by `full`, held to `back`, and easing in again
    /// to nothing by `end`. `start` is never before 0 and `end` never after 1, so the ankles stay on their
    /// marks and leave and land with the speed the path alone gives them.
    struct Beside: Equatable, Sendable {
        var sign = 0.0, height = 0.0, start = 0.0, full = 0.0, back = 1.0, end = 1.0
        /// The free foot's start mark, and its travel to the end mark divided by that travel's squared length,
        /// so the foot's progress along its travel is `((pos - origin) * along).sum()`: 0 on the start mark,
        /// 1 on the end mark. Zero when the foot travels too little to measure progress by, and then its
        /// own clock stands in.
        var origin = SIMD2<Double>.zero, along = SIMD2<Double>.zero
        static let none = Beside()

        func progress(_ t: Double, _ pos: SIMD2<Double>) -> Double {
            along == .zero ? t : ((pos - origin) * along).sum()
        }

        /// The move aside where the free foot, by its own clock `t`, is at `pos` on its way without it. None on
        /// either mark, where rounding could put the progress a hair inside the ease.
        func at(_ t: Double, free pos: SIMD2<Double>) -> Double { t <= 0 || t >= 1 ? 0 : at(progress(t, pos)) }

        /// The move aside at a progress `u` along the foot's travel.
        func at(_ u: Double) -> Double {
            guard height > 0, u > start, u < end else { return 0 }
            if u < full { return sign * height * CouplePoseSolver.smootherstep((u - start) / (full - start)) }
            if u > back { return sign * height * CouplePoseSolver.smootherstep((end - u) / (end - back)) }
            return sign * height
        }
    }

    /// `besidePlan(natural:stand:free:)` at one progress `t`.
    static func beside(at t: Double, natural: Double, stand: (Double) -> (pos: SIMD2<Double>, yaw: Double),
                       free: (Double) -> (pos: SIMD2<Double>, yaw: Double)) -> Double {
        besidePlan(natural: natural, stand: stand, free: free).at(t, free: free(t).pos)
    }

    /// How far to the standing foot's side (along its right, metres, signed) the free foot moves over its
    /// progress so that it passes beside the standing foot instead of through it (DG-138): a straight swing
    /// on one track, or a foot turned across the other, would run its toe or heel through the standing foot.
    ///
    /// The foot moves straight sideways, toward the side it starts on (or ends on, when it starts in line).
    /// Over the stretch of its travel where it needs any move to keep its centreline `footGap` from the
    /// standing foot's (`besideNeeded`, sampled `besideSamples` times), it is held aside by the most it needs
    /// there, and it eases out before that stretch and back after it over at most `besideEase` of its travel
    /// (DG-144: a profile that followed the need at a capped rate, with the need itself as a floor, stepped
    /// the foot's speed at both ends). The ease is quintic, so the move's speed and acceleration are
    /// continuous, and it runs on the foot's progress along its travel, so the foot moves aside only while it
    /// travels. `stand` and `free` give both feet's place and turn over the foot's progress. It
    /// moves only when both its marks are clear of the standing foot, and is back to nothing at both ends, so
    /// no mark moves, and only when the move stays within `besideMost`. A cross charted through the standing
    /// foot (the foot ending on the far side within a foot's length) cannot pass beside it by moving
    /// sideways, and is left as it is.
    static func besidePlan(natural: Double, stand: (Double) -> (pos: SIMD2<Double>, yaw: Double),
                           free: (Double) -> (pos: SIMD2<Double>, yaw: Double)) -> Beside {
        func gapAt(_ s: Double) -> Double {
            let a = stand(s), b = free(s)
            return footGapBetween(b.pos, b.yaw, a.pos, a.yaw)
        }
        guard gapAt(0) >= footGap, gapAt(1) >= footGap else { return .none }
        func sideAt(_ s: Double) -> Double { let a = stand(s); return ((free(s).pos - a.pos) * right(a.yaw)).sum() }
        let side0 = sideAt(0), side1 = sideAt(1)
        let sign: Double = abs(side0) > 0.02 ? (side0 > 0 ? 1 : -1) : (abs(side1) > 0.02 ? (side1 > 0 ? 1 : -1) : natural)
        // The least move at each sample, and the stretch of samples that need any.
        let n = besideSamples
        var need = [Double](repeating: 0, count: n + 1)
        var height = 0.0, first: Int?, last = 0
        for k in 1..<n {
            let s = Double(k) / Double(n), a = stand(s), b = free(s)
            guard let m = besideNeeded(a.pos, yaw: a.yaw, toward: sign, point: b.pos, freeYaw: b.yaw) else { return .none }
            guard m > 0 else { continue }
            need[k] = m
            if first == nil { first = k }
            last = k
            height = max(height, m)
        }
        guard let first else { return .none }
        let origin = free(0).pos, travel = free(1).pos - origin, length2 = (travel * travel).sum()
        // The free foot's own slowest through the middle of its travel, as a share of its fastest, without a move
        // aside: a foot that slows round a sharp bend on its own (down to `FootPath.restFloor`, or into a turn back,
        // `FootPath.turnBackFloor`) is not held to more.
        let ownSlowest: Double = {
            let g = besideCheckSamples
            let own = (0...g).map { free(Double($0) / Double(g)).pos }
            let speeds = zip(own, own.dropFirst()).map { StepValidator.distance($0, $1) }
            guard let peak = speeds.max(), peak > 0 else { return 1 }
            return (speeds[(g / 5)..<(4 * g / 5)].min() ?? 0) / peak
        }()
        /// The plan eased on the foot's progress along its travel (`clock` false) or on its own clock.
        func shaped(clock: Bool) -> Beside? {
            var plan = Beside(sign: sign, height: height, origin: origin,
                              along: !clock && length2 > besideTravelLeast * besideTravelLeast ? travel / length2 : .zero)
            let u = (0...n).map { k in plan.progress(Double(k) / Double(n), free(Double(k) / Double(n)).pos) }
            // Held over the progress from the last sample before the stretch to the first after it, so the foot is
            // fully aside wherever between samples it might need to be.
            let held = u[(first - 1)...(last + 1)]
            plan.full = held.min()!
            plan.back = held.max()!
            func covers(_ p: Beside) -> Bool { (first...last).allSatisfy { k in abs(p.at(u[k])) >= need[k] - 1e-12 } }
            func eased(full: Double, back: Double) -> Beside {
                var p = plan
                p.full = full; p.back = back
                p.start = max(0, full - besideEase); p.end = min(1, back + besideEase)
                return p
            }
            // Where a mark is too near the stretch to ease out over `besideEase` before it, the ease runs on into
            // the stretch, as long as it still covers what each sample there needs.
            var full = plan.full, back = plan.back
            if full < besideEase {
                var k = Int((min(back, besideEase) * Double(n)).rounded(.down))
                while Double(k) / Double(n) > full, !covers(eased(full: Double(k) / Double(n), back: back)) { k -= 1 }
                full = max(full, Double(k) / Double(n))
            }
            if 1 - back < besideEase {
                var k = Int((max(full, 1 - besideEase) * Double(n)).rounded(.up))
                while Double(k) / Double(n) < back, !covers(eased(full: full, back: Double(k) / Double(n))) { k += 1 }
                back = min(back, Double(k) / Double(n))
            }
            plan = eased(full: full, back: back)
            // A pass that begins or ends at a mark leaves no room to ease.
            guard plan.full > plan.start, plan.end > plan.back, plan.back >= plan.full else { return nil }
            // The move aside never brings the ankles closer than `ankleGap` where they were not already.
            let g = besideCheckSamples
            for k in 1..<g {
                let s = Double(k) / Double(g), a = stand(s), b = free(s).pos
                let moved = b + right(a.yaw) * plan.at(s, free: b)
                if StepValidator.distance(moved, a.pos) < min(ankleGap, StepValidator.distance(b, a.pos)) - 1e-9 { return nil }
            }
            // Nor may it stop the foot where it passes the collect point (FeetMotionTests, at speed), or keep a
            // long step from coming in near the standing foot (CouplePoseSolverTests, comes in beside).
            let moved = (0...g).map { k -> SIMD2<Double> in
                let s = Double(k) / Double(g)
                let b = free(s).pos
                return b + right(stand(s).yaw) * plan.at(s, free: b)
            }
            let speeds = zip(moved, moved.dropFirst()).map { StepValidator.distance($0, $1) }
            if let peak = speeds.max(), peak > 0,
               (speeds[(g / 5)..<(4 * g / 5)].min() ?? 0) / peak < min(besideSlowest, besideSlowestShare * ownSlowest) {
                return nil
            }
            let closestBefore = (0...g).map { StepValidator.distance(free(Double($0) / Double(g)).pos, stand(Double($0) / Double(g)).pos) }.min() ?? 0
            let closestAfter = (0...g).map { StepValidator.distance(moved[$0], stand(Double($0) / Double(g)).pos) }.min() ?? 0
            if closestBefore < besideComesIn, closestAfter >= besideComesIn { return nil }
            return plan
        }
        // The ease runs on the foot's progress along its travel, not on its clock, so the foot moves aside
        // only as fast as it travels: a staccato foot that sets off sharply would otherwise be pushed aside
        // before it moves, and move for longer (FeetMotionTests, staccato).
        // DG-161: where the travel ease cannot be had (its guards above refuse it), the clock ease is tried before
        // the foot goes without a move aside: a foot that slows round a bend reaches the stretch later on its
        // clock than along its travel, and only the clock ease then keeps the own feet gap (tango.sanguchito
        // leader 8 with `FootPath.restFloor` 0.35).
        guard let onTravel = shaped(clock: false) else { return shaped(clock: true) ?? .none }
        // DG-149: where the foot needs its move aside within its first few millimetres of travel, the travel ease
        // has almost no travel to run over and jerks the foot sideways (ballroom.tango.rock.turn leader movement
        // 1: 3.90 mm per (0.01 beat)^2 against 0.94 on the clock). There the clock ease is taken, at the cost of
        // a slightly longer moving share (0.510 against the 0.5 staccato bound), as ruled from research
        // (agent-notes/research-ballroom.md, DG-149: the sources ask only "delay, then move quickly", and the 0.5
        // bound is the movement audit's own). `besideClockGain` keeps every other bundled movement on the travel
        // ease, as the ruling asks.
        guard let onClock = shaped(clock: true),
              besidePeakAcceleration(onTravel, stand: stand, free: free)
                > besideClockGain * besidePeakAcceleration(onClock, stand: stand, free: free) else { return onTravel }
        return onClock
    }
    /// The largest second difference of the moved free foot's floor point over `besideSamples` steps of its
    /// clock, a stand in for its acceleration that both eases are compared by.
    static func besidePeakAcceleration(_ plan: Beside, stand: (Double) -> (pos: SIMD2<Double>, yaw: Double),
                                       free: (Double) -> (pos: SIMD2<Double>, yaw: Double)) -> Double {
        let m = besideSamples
        let points = (0...m).map { k -> SIMD2<Double> in
            let s = Double(k) / Double(m), b = free(s).pos
            return b + right(stand(s).yaw) * plan.at(s, free: b)
        }
        return (1..<m).map { k in
            let a = points[k + 1] - 2 * points[k] + points[k - 1]
            return (a * a).sum().squareRoot()
        }.max() ?? 0
    }
    /// How many times smoother the clock ease must make the moved foot before `besidePlan` takes it over the
    /// travel ease (DG-149). Unsourced: measured on 2026-12-04 (agent-notes/solver-r9.md), the clock ease is
    /// 5.5 times smoother for ballroom.tango.rock.turn leader movement 1 and at most 2.5 times for every other
    /// bundled movement (tango.sanguchito leader 8), so 3 takes it for that movement alone, as ruled.
    static let besideClockGain = 3.0
    /// How finely `besidePlan` looks for the stretch that needs a move aside, and how finely it checks the
    /// moved path against its guards, in samples of the foot's progress. Unsourced: fine enough that the
    /// stretch found matches the 0.01 beat sampling of OwnFeetClearanceTests.
    static let besideSamples = 192, besideCheckSamples = 48
    /// The key a movement's move aside plan is kept under in `besidePlans`: everything `besidePlan` reads.
    static func besideKey(side: Double, collectGap: Double, collect: Bool, action: StyleAction,
                          moveFrom: FootPlacement, moveTo: FootPlacement, standFrom: FootPlacement, standTo: FootPlacement,
                          standPos: SIMD2<Double>, via: [SIMD2<Double>]) -> [Double] {
        var key: [Double] = [side, collectGap, collect ? 1 : 0, action.footStarts, action.footArrives,
                             action.pivotEnds ?? -1, action.pivotEnds == nil ? 1 : 0, action.pivotStarts,
                             moveFrom.pos.x, moveFrom.pos.y, moveFrom.angle, moveTo.pos.x, moveTo.pos.y, moveTo.angle,
                             standFrom.pos.x, standFrom.pos.y, standFrom.angle,
                             standTo.pos.x, standTo.pos.y, standTo.angle, standPos.x, standPos.y]
        for v in via { key += [v.x, v.y] }
        return key
    }
    /// Plans already worked out, keyed by everything `besidePlan` reads (DG-146). Emptied when it holds
    /// `besidePlansKept`, well over the 540 movements of the bundled steps. Unsourced size.
    static let besidePlans = Mutex<[[Double]: Beside]>([:])
    static let besidePlansKept = 4096
    /// The least travel, metres, by which the move aside follows the foot's progress along its travel rather
    /// than its clock. Unsourced: a foot that travels less than this barely passes anything.
    static let besideTravelLeast = 0.02

    /// DG-138: collect, pivot, then step out. The free foot's way in the standing foot's own frame, which turns
    /// and slides with that foot: from its start mark in to the collect point beside the standing ankle and out to
    /// its end mark (`FootPath`), its turn against the standing foot eased from the start mark's to the end mark's.
    /// So it comes in beside the standing foot, turns with it while it pivots, and steps out from beside it, as
    /// ruled from research ("Real feet pass side by side, ankles brushing, then pivot or step",
    /// agent-notes/research-ballroom.md, DG-138; "Followers should keep their feet and legs together as they
    /// pivot", https://fredosaurus.com/tango/front-ocho/). Both marks are read in the standing foot's frame where
    /// the foot is on them (its start at the start of its travel, its end at the end), so both ankles land exactly
    /// on their marks.
    struct BesideRoute: Sendable {
        let path: FootPath
        let startYaw: Double, endYaw: Double
        /// True for a staccato foot: its path runs on a clock eased `besideRouteEase` of the way to `smoothstep`, so
        /// it sets off and lands more sharply and moves for less of the movement (FeetMotionTests, staccato).
        var eased = false
        /// Where the free foot takes up a turn of its own against the standing foot, `turnTo` degrees, on its way:
        /// the progress at which it has it fully, or nil for none.
        var turnAt: Double? = nil
        var turnTo = 0.0
        /// True for a cross round the standing heel or toe (`crossRoute`): the foot slides on the floor, lift 0.
        var onFloor = false
        /// DG-181: for a collected pivot (`restedPivot`), the progress `until` at which the standing foot's pivot is
        /// done and the route clock `knot` at which the path passes its collect knot. The foot comes in to the knot as
        /// the pivot carries it and rests there as the pivot ends, then steps out: each half eased from rest to rest.
        var rest: (until: Double, knot: Double)? = nil

        /// The free foot's floor point and turn at its progress `u`, the standing foot being `stand(u)`.
        func at(_ u: Double, stand: (Double) -> (pos: SIMD2<Double>, yaw: Double)) -> (pos: SIMD2<Double>, yaw: Double) {
            let s = stand(u), eases = CouplePoseSolver.smoothstep(u)
            var clock = eased ? u + CouplePoseSolver.besideRouteEase * (eases - u) : u
            if let r = rest {
                clock = u < r.until ? r.knot * CouplePoseSolver.smoothstep(u / r.until)
                    : r.knot + (1 - r.knot) * CouplePoseSolver.smoothstep((u - r.until) / (1 - r.until))
            }
            var yaw = CouplePoseSolver.lerp(startYaw, endYaw, eases)
            if let c = turnAt, c > 0, c < 1 {
                let w = clock < c ? CouplePoseSolver.smootherstep(clock / c) : CouplePoseSolver.smootherstep((1 - clock) / (1 - c))
                yaw += w * CouplePoseSolver.wrap(turnTo - yaw)
            }
            return (CouplePoseSolver.fromLocal(path.position(clock), s), s.yaw + yaw)
        }
    }

    /// The floor point `p`, given in the frame of a foot at `s` (x to its right, y to its toes), and back.
    static func fromLocal(_ p: SIMD2<Double>, _ s: (pos: SIMD2<Double>, yaw: Double)) -> SIMD2<Double> {
        let a = s.yaw * .pi / 180
        return s.pos + SIMD2(cos(a), sin(a)) * p.x + SIMD2(-sin(a), cos(a)) * p.y
    }

    static func toLocal(_ p: SIMD2<Double>, _ s: (pos: SIMD2<Double>, yaw: Double)) -> SIMD2<Double> {
        let a = s.yaw * .pi / 180, d = p - s.pos
        return SIMD2((d * SIMD2(cos(a), sin(a))).sum(), (d * SIMD2(-sin(a), cos(a))).sum())
    }

    /// The `BesideRoute` for a movement, or nil to keep the foot's way as it is (`today`, with its move aside).
    /// Taken only where all of these hold, each sampled `besideRouteSamples` times over the foot's progress:
    /// - today's way brings the free foot's centreline under `footGap` of the standing foot's;
    /// - both marks lie on one side of the standing foot, each in its own frame (start and end), so the foot can
    ///   collect on that side and never cross the standing foot's line; a mark across the line is a cross, which
    ///   needs the foot round the standing heel or toe, and is left as it is. Where that fails, a mark in line with
    ///   the standing foot beyond its toe or heel (`besideRouteInLine`) counts as on the moving foot's own side,
    ///   `natural` (DG-138, round 14 ruling T6: a foot in line beyond the toe or heel is not across the standing
    ///   foot and collects on its own anatomical side, "brought next to the working leg",
    ///   https://fredosaurus.com/tango/front-ocho/; agent-notes/research-r14.md). Nil `natural` leaves the rule out.
    ///   Marks still on two sides are a cross: a legato back cross with no pivot goes round the standing heel on the
    ///   floor (`crossRoute`, T7), any other is left as it is;
    /// - the route keeps `footGap` everywhere, the ankles `ankleGap` apart (FeetMotionTests, round the foot);
    /// - the foot keeps moving through the middle of its travel, its slowest over the middle 60 percent at least
    ///   `besideRouteSlowest` of its fastest (FeetMotionTests, at speed), unless it stays collected beside the
    ///   standing foot through its pivot (`collectedThroughPivot`), where it is meant to rest;
    /// - a staccato (ballroom) foot, whose route runs on a partly eased clock (`besideRouteEase`), moves for at most
    ///   `besideRouteMovingMost` of the movement (FeetMotionTests, staccato).
    /// The ways tried, first to last, until one holds (`besideRouteKnots`), each as the marks turn it and then, for a
    /// foot turned more than 5 degrees against the standing foot on either mark, squared up to it at the collect
    /// point (DG-138, round 12: tango.sanguchito leader 7 kept its 48 degree turn in while collected and its toe swept
    /// past the standing toe at 0.0455 m; squared up it passes at 0.075 m, agent-notes/solver-r12.md).
    static func besideRoute(moveFrom: FootPlacement, moveTo: FootPlacement, collectGap: Double,
                            action: StyleAction, natural: Double? = nil, stand: (Double) -> (pos: SIMD2<Double>, yaw: Double),
                            today: (Double) -> (pos: SIMD2<Double>, yaw: Double)) -> BesideRoute? {
        let n = besideRouteSamples
        let us = (0...n).map { Double($0) / Double(n) }
        func gap(_ f: (Double) -> (pos: SIMD2<Double>, yaw: Double), _ u: Double) -> Double {
            let a = stand(u), b = f(u)
            return footGapBetween(b.pos, b.yaw, a.pos, a.yaw)
        }
        guard us.dropFirst().dropLast().contains(where: { gap(today, $0) < footGap }) else { return nil }
        let s0 = stand(0), s1 = stand(1)
        let start = toLocal(moveFrom.pos, s0), end = toLocal(moveTo.pos, s1)
        let span = action.footArrives - action.footStarts
        let startYaw = wrap(moveFrom.angle - s0.yaw), endYaw = wrap(moveTo.angle - s1.yaw)
        let side: Double
        if start.x * end.x > 0 {
            side = start.x > 0 ? 1 : -1
        } else if let natural, besideRouteSide(start, natural: natural, collectGap: collectGap) == natural,
                  besideRouteSide(end, natural: natural, collectGap: collectGap) == natural {
            side = natural
        } else {
            guard let natural, span >= 1 else { return nil }
            return crossRoute(start: start, end: end, natural: natural, collectGap: collectGap, span: span,
                              startYaw: startYaw, endYaw: endYaw, stand: stand)
        }
        for knots in besideRouteKnots(start: start, end: end, side: side, collectGap: collectGap) {
            for parallel in [false, true] {
                var route = BesideRoute(path: FootPath(start: start, collect: nil, via: knots, end: end),
                                        startYaw: startYaw, endYaw: endYaw, eased: span < 1)
                if parallel {
                    // Collected parallel to the standing foot: a foot turned in or out against it on both marks turns
                    // square to it while it passes, so its toe or heel does not sweep across the standing foot.
                    guard abs(startYaw) > 5 || abs(endYaw) > 5 else { continue }
                    route.turnAt = clockNearest(route.path, to: knots.first { $0.y == 0 } ?? SIMD2(side * collectGap, 0))
                    route.turnTo = 0
                }
                route.rest = restedPivot(route, start: start, knot: knots.first { $0.y == 0 } ?? SIMD2(side * collectGap, 0),
                                         action: action, stand: stand)
                if checked(route, span: span, stand: stand) { return route }
            }
        }
        return nil
    }

    /// DG-181: where a route is a collected pivot, its free foot rests at the collect knot as the pivot ends
    /// (`BesideRoute.rest`), or nil. The research ruling is "collect, pivot, then step out" (R1, main's ruling of
    /// 2026-12-05, agent-notes/research-ballroom.md), and FeetMotionTests holds a collected pivot to it: the foot must
    /// rest beside the standing ankle, its slowest through the middle under 0.25 of its peak. Run on one clock from
    /// start to mark, the foot rode the pivot without stopping and stepped out at once: the media luna's first back
    /// step (+124.7 deg from the hold, R1 and T3) read 0.254 (agent-notes/luna-r15.md). Only for a free foot that starts
    /// within `collectedWithin` of the standing ankle (so it is collected while the pivot turns) and a pivot that
    /// starts at once; a pivot that waits for the foot (`collectedPivot`) keeps its own timing. Changes the leader's
    /// collected pivots in the giros, the media luna and the vals turn, and her first back step in the media luna and
    /// the vals turn (measured 2026-12-08).
    static func restedPivot(_ route: BesideRoute, start: SIMD2<Double>, knot: SIMD2<Double>, action: StyleAction,
                            stand: (Double) -> (pos: SIMD2<Double>, yaw: Double)) -> (until: Double, knot: Double)? {
        guard action.pivotStarts == 0, (start * start).sum().squareRoot() <= collectedWithin else { return nil }
        let us = (0...besideRouteSamples).map { Double($0) / Double(besideRouteSamples) }
        let points = us.map { route.at($0, stand: stand) }, standing = us.map(stand)
        guard collectedThroughPivot(moving: points.map(\.pos), standing: standing.map(\.pos),
                                    standingYaw: standing.map(\.yaw)),
              let done = us.first(where: { abs(wrap(stand($0).yaw - stand(1).yaw)) < 0.01 }),
              done > 0.02, done < 0.98 else { return nil }
        return (done, clockNearest(route.path, to: knot))
    }

    /// The ways the foot is tried by, in the standing foot's frame: in to the collect point beside the standing ankle,
    /// wider by up to 2 cm, and, where a mark lies nearly in line ahead of the standing toe or behind its heel, by a
    /// point beside that toe or heel first, so the free foot's heel clears the standing toe (or its toe the standing
    /// heel) before it comes into line. That point beside the toe or heel is tried level with it and then
    /// `besideRouteBeyond` further out.
    static func besideRouteKnots(start: SIMD2<Double>, end: SIMD2<Double>, side: Double, collectGap: Double) -> [[SIMD2<Double>]] {
        var all: [[SIMD2<Double>]] = []
        let clearAhead = footAhead + footBack, clearBehind = -(footBack + footAhead)
        func inLine(_ p: SIMD2<Double>) -> Bool { besideRouteInLine(p, collectGap: collectGap) }
        for beyond in besideRouteBeyond {
            for wider in besideRouteWider {
                let x = side * (collectGap + wider)
                var knots = [SIMD2(x, 0.0)]
                if beyond == 0 { all.append(knots) }
                if inLine(start) { knots.insert(SIMD2(x, start.y > 0 ? clearAhead + beyond : clearBehind - beyond), at: 0) }
                if inLine(end) { knots.append(SIMD2(x, end.y > 0 ? clearAhead + beyond : clearBehind - beyond)) }
                if knots.count > 1 { all.append(knots) }
            }
        }
        return all
    }

    /// How much further out than the standing toe or heel the point beside it may be (DG-184). The ballroom walks
    /// lengthened by round 14's ruling T8 (at least 0.297 m ankle to ankle in line, agent-notes/research-r14.md) put
    /// the free foot in line past the standing toe or heel, and with the point level with it no row of theirs
    /// clears (agent-notes/solver-r14.md); 0.03 m further clears six OwnFeetClearanceTests rows on the open reverse
    /// turn's and the closed promenade's first two steps (with [0] they pass 0.017 to 0.032 m into the standing foot). A 0.06 m step also cleared side.step leader 3 but moved his pelvis
    /// 0.071 m (FeetMotionTests pins 0.037) and brought the figure under its margin (0.073 m, ClearanceMarginTests),
    /// so it is not tried (agent-notes/ballroom-r15.md).
    static let besideRouteBeyond: [Double] = [0, 0.03]

    /// Whether a mark, in the standing foot's frame, lies nearly in line with it (under `collectGap` off its line,
    /// T6's 0.08 m band) and beyond its toe or heel by a whole foot, so a foot there overlaps no part of it.
    static func besideRouteInLine(_ p: SIMD2<Double>, collectGap: Double) -> Bool {
        abs(p.x) < collectGap && (p.y > footAhead + footBack || p.y < -(footBack + footAhead))
    }

    /// The side of the standing foot a mark is on for `besideRoute`: its own side, or `natural` in line (T6).
    static func besideRouteSide(_ p: SIMD2<Double>, natural: Double, collectGap: Double) -> Double {
        besideRouteInLine(p, collectGap: collectGap) ? natural : (p.x > 0 ? 1 : p.x < 0 ? -1 : 0)
    }

    /// DG-138, round 14 ruling T7 (agent-notes/research-r14.md): a back cross with no pivot, taken round the standing
    /// heel on the floor. Crosses in the dancer's own frame are sourced for close embrace ("side steps that cross
    /// behind or in front of the standing leg", "less pivoting and more crossing over", FWF p.172,
    /// https://e-book.fwf.ac.at/api/object/o:2020/download), and a back cross passes "behind the heel of your
    /// standing/pivoting foot" with the foot on the floor (Marcelo Solis, technique 13,
    /// https://escuelatangoba.com/marcelosolis/tag/classes/page/123/). So where `besideRoute`'s marks lie on two sides
    /// of the standing foot, one of them behind its heel, and the standing foot does not turn, the free foot comes in
    /// to the collect point beside the standing ankle on its start side (R1), passes behind the standing heel far
    /// enough that its toe keeps `footGap` from that heel (`crossBehind`), and goes on to its mark, sliding on the
    /// floor (`BesideRoute.onFloor`, lift 0). The route's checks (`checked`) all still apply. Only legato feet (the
    /// Argentine styles); a staccato ballroom cross is T9's. A front cross is not taken this way: into the cruzada the
    /// foot crosses in front, which no floor route clears (agent-notes/solver-r14.md). DEFER(DG-182): the cruzada
    /// entry (cruzada follower 2, salida.cruzada follower 5, basic8 follower 4) stays held.
    static func crossRoute(start: SIMD2<Double>, end: SIMD2<Double>, natural: Double, collectGap: Double, span: Double,
                           startYaw: Double, endYaw: Double, stand: (Double) -> (pos: SIMD2<Double>, yaw: Double)) -> BesideRoute? {
        func side(_ p: SIMD2<Double>) -> Double { besideRouteSide(p, natural: natural, collectGap: collectGap) }
        let ss = side(start), se = side(end)
        guard ss != 0, se != 0, ss != se, min(start.y, end.y) < -footBack,
              abs(wrap(stand(1).yaw - stand(0).yaw)) < crossStill else { return nil }
        let xs = ss * collectGap, xe = se * collectGap
        for extra in crossBehind {
            let y = -(footBack + footGap + footAhead + extra)
            for knots in [[SIMD2(xs, 0), SIMD2(xs, y), SIMD2(xe, y)], [SIMD2(xs, y), SIMD2(xe, y)]] {
                var route = BesideRoute(path: FootPath(start: start, collect: nil, via: knots, end: end),
                                        startYaw: startYaw, endYaw: endYaw, eased: span < 1)
                route.onFloor = true
                if checked(route, span: span, stand: stand) { return route }
            }
        }
        return nil
    }
    /// How much further behind the standing heel than `footGap` (toe to heel) the free ankle passes in `crossRoute`,
    /// tried in order: the first is exactly `footGap`, the others leave room for the curve's rounding. Unsourced
    /// tuning, as `besideRouteWider`.
    static let crossBehind: [Double] = [0, 0.03, 0.06]
    /// The most the standing foot may turn, degrees, for a cross to count as having no pivot in `crossRoute`.
    static let crossStill = 1.0

    /// The clock at which `path` comes nearest `point`.
    static func clockNearest(_ path: FootPath, to point: SIMD2<Double>) -> Double {
        let n = besideRouteSamples
        return (0...n).map { Double($0) / Double(n) }.min {
            StepValidator.distance(path.position($0), point) < StepValidator.distance(path.position($1), point)
        } ?? 0.5
    }

    /// Whether a route keeps the free foot clear of the standing foot and moving, as `besideRoute` lists.
    static func checked(_ route: BesideRoute, span: Double, stand: (Double) -> (pos: SIMD2<Double>, yaw: Double)) -> Bool {
        let n = besideRouteSamples
        let us = (0...n).map { Double($0) / Double(n) }
        let points = us.map { route.at($0, stand: stand) }
        for (k, u) in us.enumerated() {
            let a = stand(u)
            if footGapBetween(points[k].pos, points[k].yaw, a.pos, a.yaw) < footGap { return false }
            if StepValidator.distance(points[k].pos, a.pos) < ankleGap { return false }
        }
        let speeds = zip(points, points.dropFirst()).map { StepValidator.distance($0.pos, $1.pos) }
        let standing = us.map(stand)
        let collected = collectedThroughPivot(moving: points.map(\.pos), standing: standing.map(\.pos),
                                              standingYaw: standing.map(\.yaw))
        guard let peak = speeds.max(), peak > 0,
              collected || (speeds[(n / 5)..<(4 * n / 5)].min() ?? 0) / peak >= besideRouteSlowest else { return false }
        // A staccato foot moves faster than a fifth of its peak for at most `besideRouteMovingMost` of the movement.
        let moving = Double(speeds.filter { $0 > 0.2 * peak }.count) / Double(speeds.count) * span
        if span < 1, moving > besideRouteMovingMost { return false }
        return true
    }

    /// DG-138, the ochos: the movement fraction by which an Argentine standing foot finishes its pivot when the
    /// free foot can pass it collected only if the pivot lasts until that foot comes in beside it, or nil to keep
    /// `StyleAction.pivotEnds`. Only for a standing foot that turns more than 30 degrees in place, whose free foot's
    /// route (`besideRoute`) is refused with the pivot done by `pivotEnds` (in the five ochos rows it slowed to 0.21 to
    /// 0.23 of its peak through the middle, under `besideRouteSlowest`) and taken with a later end, never later than
    /// `latePivotMost`: the earliest such end, to 1/256 of the window. `pivotEnds` 0.3 is the movement audit's window,
    /// not a sourced figure (`StyleAction.of`); the sources ask that the pivot is done while the foot carries the
    /// weight and that the feet stay together while it pivots ("Followers should keep their feet and legs together as
    /// they pivot", https://fredosaurus.com/tango/front-ocho/), which a pivot that lasts until the free foot is beside
    /// keeps. Measured on 2026-12-05 (agent-notes/solver-r12.md): tango.ochos.back follower 1's marks end at 0.353.
    static func latePivot(moveFrom: FootPlacement, moveTo: FootPlacement, standFrom: FootPlacement, standTo: FootPlacement,
                          collectGap: Double, action: StyleAction, natural: Double? = nil) -> Double? {
        guard let ends = action.pivotEnds, action.footArrives - action.footStarts >= 1,
              abs(wrap(standTo.angle - standFrom.angle)) > 30,
              StepValidator.distance(standFrom.pos, standTo.pos) <= stillMetres,
              StepValidator.distance(moveFrom.pos, moveTo.pos) > stillMetres else { return nil }
        let key = [ends, collectGap, moveFrom.pos.x, moveFrom.pos.y, moveFrom.angle, moveTo.pos.x, moveTo.pos.y, moveTo.angle,
                   standFrom.pos.x, standFrom.pos.y, standFrom.angle, standTo.angle, natural ?? 0]
        if let kept = latePivots.withLock({ $0[key] }) { return kept }
        func route(_ pivotEnds: Double) -> BesideRoute? {
            let stand = { (u: Double) -> (pos: SIMD2<Double>, yaw: Double) in
                (standFrom.pos, lerp(standFrom.angle, standTo.angle, smoothstep(u / pivotEnds)))
            }
            // Today's way is taken as passing through, so the route's own checks decide.
            return besideRoute(moveFrom: moveFrom, moveTo: moveTo, collectGap: collectGap, action: action,
                               natural: natural, stand: stand, today: stand)
        }
        var late: Double?
        if route(ends) == nil, route(latePivotMost) != nil {
            var lo = ends, hi = latePivotMost
            for _ in 0..<8 {
                let m = (lo + hi) / 2
                if route(m) != nil { hi = m } else { lo = m }
            }
            late = hi
        }
        latePivots.withLock { kept in
            if kept.count >= besidePlansKept { kept.removeAll(keepingCapacity: true) }
            kept[key] = .some(late)
        }
        return late
    }
    /// DG-181, round 14 (R1: collect, then pivot; "Followers should keep their feet and legs together as they pivot",
    /// https://fredosaurus.com/tango/front-ocho/): the movement fractions between which the standing foot pivots when
    /// its free foot rides the pivot collected beside it (`collectedThroughPivot`, as FeetMotionTests judges it) but
    /// with today's timing is still coming in when the turn starts, or nil to keep the timing. The pivot then starts
    /// at the first sample where the free ankle is inside `collectedWithin` less `collectedPivotMargin`, and ends while
    /// it is still inside and in time for FeetMotionTests.pivotsWhileTheFootCarriesTheWeight (90 percent of the turn
    /// before a tenth of the weight has left, by `collectedPivotDoneBy`). The foot is not first brought fully to the
    /// collect point: solver-r14 measured that a full collect before any turn put her collect point against his legs
    /// (agent-notes/solver-r14.md). Read off `collectedPivotSamples` + 1 poses of the movement solved with today's
    /// timing; kept per movement, like `latePivots`. Measured on 2026-12-08: vals.turn follower m3 and m7 (her +173.5
    /// pivot) only (agent-notes/giro2-r14.md).
    func collectedPivot(from: DancerPose, to: DancerPose, freeLeg: FreeLeg?, style: Style?, action: StyleAction)
        -> (starts: Double, ends: Double)? {
        let moving = from.weight.other
        let standFrom = from.placement(from.weight), standTo = to.placement(from.weight)
        guard let ends = action.pivotEnds, abs(Self.wrap(standTo.angle - standFrom.angle)) > Self.collectedTurn,
              StepValidator.distance(standFrom.pos, standTo.pos) <= Self.stillMetres else { return nil }
        let a = from.placement(moving), b = to.placement(moving)
        let key = [ends, dimensions.collectGap, action.footStarts, action.footArrives, action.footLift ?? -1,
                   moving == .left ? 0 : 1, a.pos.x, a.pos.y, a.angle, b.pos.x, b.pos.y, b.angle,
                   standFrom.pos.x, standFrom.pos.y, standFrom.angle, standTo.pos.x, standTo.pos.y, standTo.angle]
        if let kept = Self.collectedPivots.withLock({ $0[key] }) { return kept }
        let n = Self.collectedPivotSamples
        var free: [SIMD2<Double>] = [], stand: [SIMD2<Double>] = [], yaw: [Double] = []
        for k in 0...n {
            let p = solved(from: from, to: to, t: Double(k) / Double(n), offset: .zero, freeLeg: freeLeg, style: style,
                           collectedPivot: false).pose
            let (f, s, y) = moving == .left ? (p.leftFoot, p.rightFoot, p.rightFootYaw)
                                            : (p.rightFoot, p.leftFoot, p.leftFootYaw)
            free.append(SIMD2(f.x, -f.z))
            stand.append(SIMD2(s.x, -s.z))
            yaw.append(y)
        }
        let gap = (0...n).map { StepValidator.distance(free[$0], stand[$0]) }
        var window: (starts: Double, ends: Double)?
        let turning = (1...n).filter { abs(Self.wrap(yaw[$0] - yaw[$0 - 1])) > 0.01 }
        let inside = Self.collectedWithin - Self.collectedPivotMargin
        if Self.collectedThroughPivot(moving: free, standing: stand, standingYaw: yaw),
           turning.contains(where: { max(gap[$0 - 1], gap[$0]) > Self.collectedWithin }),
           let first = gap.firstIndex(where: { $0 <= inside }) {
            var last = first
            while last < n, gap[last + 1] <= inside { last += 1 }
            let starts = Double(first) / Double(n)
            let latest = starts + (Self.collectedPivotDoneBy - starts) / Self.collectedPivotShare
            let end = min(Double(last) / Double(n), latest)
            if end - starts >= Self.collectedPivotShortest { window = (starts, end) }
        }
        Self.collectedPivots.withLock { kept in
            if kept.count >= Self.besidePlansKept { kept.removeAll(keepingCapacity: true) }
            kept[key] = .some(window)
        }
        return window
    }
    /// The bounds of `collectedPivot`. Unsourced. 100 samples match FeetMotionTests' tracks. The margin keeps the
    /// foot clearly inside `collectedWithin` while it turns. 0.42 is the first of those samples at which a tenth of
    /// the weight has left (weightStarts 0.3, weightArrives 0.9), and a smoothstep has 90 percent of its turn at 0.804
    /// of its window, so 0.82 leaves room. A window under 0.1 of the movement would turn faster than any pivot today.
    static let collectedPivotSamples = 100, collectedPivotMargin = 0.005, collectedPivotDoneBy = 0.42,
               collectedPivotShare = 0.82, collectedPivotShortest = 0.1
    static let collectedPivots = Mutex<[[Double]: (starts: Double, ends: Double)?]>([:])

    /// The latest a pivot may end (`latePivot`): FeetMotionTests.pivotsWhileTheFootCarriesTheWeight asks for 90
    /// percent of the turn before a tenth of the weight has left, at t 0.42; a smoothstep ending at 0.5 has 94
    /// percent by then.
    static let latePivotMost = 0.5
    static let latePivots = Mutex<[[Double]: Double?]>([:])

    /// How finely `besideRoute` checks a route, in samples of the foot's progress. Unsourced: as fine as the
    /// 0.01 beat sampling of OwnFeetClearanceTests over a one beat movement.
    static let besideRouteSamples = 100
    /// How much wider than `collectGap` the route's collect point may sit, tried in turn. Unsourced: up to 2 cm
    /// keeps the free ankle within 0.10 m of the standing ankle, well inside the 0.15 m a long step must come in to
    /// (CouplePoseSolverTests).
    static let besideRouteWider: [Double] = [0, 0.01, 0.02]
    /// The slowest a rerouted foot may go through the middle of its travel, as a share of its fastest: the 0.25
    /// FeetMotionTests holds every brushing foot to, with a little room, since the poses it measures pass the leg's
    /// reach as well. Unsourced: at 0.3 tango.ochos.forward follower 1 (0.279) kept today's way.
    static let besideRouteSlowest = 0.27

    /// Whether a free foot stays collected beside its standing foot while that foot pivots, so it is meant to rest
    /// there rather than brush through (main session's ruling, 2026-12-05, from the research ruling "collect, pivot,
    /// then step out", agent-notes/research-ballroom.md, DG-138): the standing foot turns at least `collectedTurn`
    /// degrees while the free ankle is within `collectedWithin` of the standing ankle, and the free foot travels
    /// less than `collectedShare` as far against the standing foot as it does over the floor, so most of its travel
    /// is the pivot carrying it. Read off sampled tracks: the free ankle, the standing ankle and the standing foot's
    /// yaw at the same moments. FeetMotionTests exempts such a movement from passing its collect point at speed and
    /// checks that it rests instead; `besideRoute` lets its route through without the speed guard.
    static func collectedThroughPivot(moving: [SIMD2<Double>], standing: [SIMD2<Double>], standingYaw: [Double]) -> Bool {
        guard moving.count > 1, moving.count == standing.count, standing.count == standingYaw.count else { return false }
        func local(_ k: Int) -> SIMD2<Double> { toLocal(moving[k], (standing[k], standingYaw[k])) }
        var turnNear = 0.0, against = 0.0, over = 0.0
        for k in 1..<moving.count {
            if StepValidator.distance(moving[k], standing[k]) <= collectedWithin {
                turnNear += abs(wrap(standingYaw[k] - standingYaw[k - 1]))
            }
            against += StepValidator.distance(local(k), local(k - 1))
            over += StepValidator.distance(moving[k], moving[k - 1])
        }
        return turnNear >= collectedTurn && over > 0 && against < collectedShare * over
    }
    /// The bounds of `collectedThroughPivot`. Unsourced, measured on 2026-12-05 over the bundled steps
    /// (agent-notes/solver-r11.md): 0.125 m is the collect gap (0.08) and half the 0.09 m foot box. The movements it
    /// takes (tango.giro.right and tango.media.luna leader pivots) turn 45 and 60 degrees within it and travel 0.43
    /// to 0.52 as far against the standing foot as over the floor; every other movement that turns 30 degrees or
    /// more within it travels 0.86 or more as far.
    static let collectedWithin = 0.125, collectedTurn = 30.0, collectedShare = 0.7
    /// The most of its movement a rerouted staccato (ballroom) foot may move for, faster than a fifth of its peak:
    /// FeetMotionTests' 0.5 with a little room. Unsourced, like that bound.
    static let besideRouteMovingMost = 0.48
    /// How far a staccato foot's route clock is eased toward `smoothstep`. Unsourced, measured on 2026-12-05 on the
    /// five step's leader movement 1 (agent-notes/solver-r11.md): moving share 0.517 at 0, 0.479 at 0.5, 0.468 at
    /// 0.6, 0.446 at 1; its slowest through the middle 0.457, 0.401, 0.368, 0.251; own feet gap 0.049, 0.047,
    /// 0.047, 0.045. 0.6 keeps all three inside their bounds with the most room.
    static let besideRouteEase = 0.6
    /// Routes already worked out, nil where the movement keeps today's way, under the plan's key (`besideKey`).
    static let besideRoutes = Mutex<[[Double]: BesideRoute?]>([:])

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

    /// Quintic ease from 0 to 1 with zero speed and zero acceleration at both ends.
    static func smootherstep(_ x: Double) -> Double {
        let c = min(max(x, 0), 1)
        return c * c * c * (c * (6 * c - 15) + 10)
    }

    static func smoothstep(_ x: Double) -> Double {
        let c = min(max(x, 0), 1)
        return c * c * (3 - 2 * c)
    }

    static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
    static func lerp(_ a: SIMD2<Double>, _ b: SIMD2<Double>, _ t: Double) -> SIMD2<Double> { a + (b - a) * t }
    static func length(_ v: SIMD3<Double>) -> Double { (v * v).sum().squareRoot() }
}
