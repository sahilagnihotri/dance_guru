import Foundation
import Testing
@testable import DanceGuruKit

/// A dancer's free foot must pass beside their own standing foot, not through it (DG-127 look fix).
///
/// LegClearanceTests and ClearanceMarginTests only look at one partner's legs against the other's. Nothing looked
/// at a dancer's own two feet, so a via point that swung the leader's free left round behind his standing right
/// heel on the rock turn's step 6 (5985ff7, the progressive side step) went unnoticed: the left instep passed
/// 0.001 m from the right heel with the sole 2.5 cm up (agent-notes/verify-r4.md, section 5).
///
/// The measure is the verify-r4 probe's: each foot is its centreline on the floor plan from the heel (0.05 m
/// behind the ankle, FootShape.heelBack) to the toe (0.20 m ahead), and the gap is the closest distance between
/// the two centrelines. It is taken from the solver pose, whose ankles sit exactly on their marks, while one foot
/// is in the air and low (under 0.05 m, the mannequin foot box's depth, so it is level with the standing foot) and
/// the other is down.
///
/// The bound is half the mannequin's 0.09 m foot box (App/Sources/Figures/Mannequin.swift). At or above it the free
/// foot's middle line stays outside the standing foot, so the two at most brush side by side, as the solver's
/// collect does (Argentine walks pass at 0.073 m). Below it the free foot's middle passes inside the standing foot,
/// which reads on screen as one foot going through the other.
///
/// DG-166 (round 12): the per movement check is now taken in 3D, on the figure as drawn: the solver pose refitted to
/// the human rig and grounded with its foot pitches (`PoseDetail.grounded`, as CoupleView does). Each foot is a
/// volume (`Volume`): heel to toe as above, a foot's half width either side of its centreline (half the
/// mannequin's 0.09 m foot box), from the sole up to the top of the foot, pitched with the foot. The free foot's
/// centreline, from its sole to its top, must stay outside the standing foot's volume: where both feet are flat
/// and low that is the floor plan bound above, and a free foot lifted or rolled onto its ball clear of the
/// standing foot's top now passes. The crossed feet of a cruzada lock with the front heel lifted
/// (https://fredosaurus.com/?p=83, "the right foot locked behind"; Tango-L, "the left heel lifted",
/// https://mailman.mit.edu/pipermail/tango-l/2007-August/004789.html; both read through search summaries only).
///
/// The check is per movement, so one bad step cannot hide behind another in the same figure. Movements that already
/// pass through the standing foot from their marks and the solver's straight swing are held as known issues
/// (`throughToday`), each with the gap measured on 2026-12-04 after the solver's move aside (DG-138,
/// agent-notes/solver-r6.md; the list was made at da02c23, agent-notes/content-r5.md). A held
/// movement that comes clear fails as an unrecorded known issue, so the list has to shrink with the fixes.
@Suite("Own feet clearance")
struct OwnFeetClearanceTests {
    let solver = CouplePoseSolver()

    /// Behind and ahead of the ankle along the foot's centreline.
    static let heel = 0.05, toe = 0.20
    /// A foot counts as down at or below this lift, as free above it.
    static let onFloor = 0.002
    /// A free foot under this lift is level with the standing foot.
    static let low = 0.05
    /// The closest a low free foot's centreline may come to the standing foot's centreline.
    static let minimumGap = 0.045

    static func centreline(_ ankle: SIMD3<Double>, _ yaw: Double) -> (SIMD3<Double>, SIMD3<Double>) {
        let f = PoseDetail.toes(yaw), a = SIMD3(ankle.x, 0, ankle.z)
        return (a - f * heel, a + f * toe)
    }

    struct Worst {
        var gap = Double.infinity, beat = 0.0, lift = 0.0, free: Foot = .left
    }

    /// A foot as a volume, in its own frame from the ankle: `along` the foot (heel negative), `up`, and across.
    /// The top of the foot runs through the heel's top 0.05 m off the floor, the ankle joint, the ball's top
    /// 0.035 m and the toe's 0.02 m (the mannequin's toe tip, FigureGeometry.toe), straight between; only the toe's
    /// is drawn from the figure, the others are unsourced, chosen so a flat foot reads as the mannequin's 0.05 m
    /// box from the ball forward and rises to the ankle behind it.
    struct Volume {
        var ankle: SIMD3<Double>, yaw: Double, pitch: Double, ankleHeight: Double
        static let half = 0.045, ballForward = 0.14

        var forward: SIMD3<Double> { PoseDetail.toes(yaw) }
        var across: SIMD3<Double> { SIMD3(forward.z, 0, -forward.x) }

        /// The top of the foot at `along`, as height above the ankle.
        func top(_ along: Double) -> Double {
            let h = ankleHeight
            let knots = [(-OwnFeetClearanceTests.heel, 0.05 - h), (0, 0), (Self.ballForward, 0.035 - h),
                         (OwnFeetClearanceTests.toe, 0.02 - h)]
            for k in 0..<(knots.count - 1) where along <= knots[k + 1].0 {
                let (a0, u0) = knots[k], (a1, u1) = knots[k + 1]
                return u0 + (u1 - u0) * (along - a0) / (a1 - a0)
            }
            return knots.last!.1
        }

        /// A point of the foot's own frame in the scene, the foot pitched about its ankle (positive toes up).
        func scene(along: Double, up: Double) -> SIMD3<Double> {
            let r = pitch * .pi / 180
            return ankle + forward * (along * cos(r) - up * sin(r)) + SIMD3(0, along * sin(r) + up * cos(r), 0)
        }

        /// How deep `p` lies inside this foot: the distance to its nearest face, zero or less outside.
        func depth(_ p: SIMD3<Double>) -> Double {
            let d = p - ankle, r = pitch * .pi / 180
            let a = (d * forward).sum(), u = d.y
            let along = a * cos(r) + u * sin(r), up = -a * sin(r) + u * cos(r)
            return min(along + OwnFeetClearanceTests.heel, OwnFeetClearanceTests.toe - along,
                       Self.half - abs((d * across).sum()), up + ankleHeight, top(along) - up)
        }

        /// The deepest `free`'s centreline, at its sole, halfway up and at its top, goes into this foot.
        func deepest(_ free: Volume) -> Double {
            var best = -Double.infinity
            for k in 0...40 {
                let along = -OwnFeetClearanceTests.heel + (OwnFeetClearanceTests.heel + OwnFeetClearanceTests.toe) * Double(k) / 40
                for share in [0.0, 0.5, 1.0] {
                    let up = -free.ankleHeight + (free.top(along) + free.ankleHeight) * share
                    best = max(best, depth(free.scene(along: along, up: up)))
                }
            }
            return best
        }
    }

    /// The figure as drawn at `beat`: both partners refitted to their rigs and grounded with their foot pitches.
    func drawn(_ seq: PracticeSequence, _ beat: Double, _ role: Role) -> (pose: BodyPose, detail: PoseDetail) {
        let d = solver.dimensions
        func posed(_ r: Role) -> BodyPose {
            HumanRetarget.refit(solver.pose(sequence: seq, atBeat: beat, role: r), to: .for(r), solverAnkleHeight: d.ankleHeight)
        }
        // The rig's own legs, so a shod rig is measured with its shod foot (DG-69, e6280df).
        func legs(_ r: Role) -> PoseDetail.Legs { HumanRig.for(r).legs }
        let g = PoseDetail.grounded(leader: posed(.leader), PoseDetail.at(sequence: seq, atBeat: beat, role: .leader),
                                    legs: legs(.leader), follower: posed(.follower),
                                    PoseDetail.at(sequence: seq, atBeat: beat, role: .follower), legs: legs(.follower))
        return role == .leader ? g.leader : g.follower
    }

    /// The deepest a free foot's centreline goes into the standing foot during one movement, in 3D on the figure
    /// as drawn (`gap` holds minus the depth, so at or above zero is clear), sampled every `every` beat. Which
    /// foot is free and its lift come from the solver pose, as `worst` takes them. Where both feet are on the floor
    /// (a floor slide, or the ends of a low step), the movement's moving foot (the one its first pose does not stand
    /// on) is measured into the other: round 14 found 18 movements 0.002 to 0.032 m deep only at floor level, all
    /// held today, but a route that clears the lifted samples would have let them go unseen (DG-138, T7,
    /// agent-notes/solver-r14.md).
    func worstDrawn(_ step: Step, _ role: Role, movement: Int, every: Double = 0.01) -> Worst {
        let seq = CouplePoseSolverTests.single(step)
        let m = step.movements[movement]
        let ankle = solver.dimensions.ankleHeight, h = HumanRig.for(role).ankleHeight
        let moving = solver.locate(seq, beat: m.startBeat + m.beats / 2)?.from.pose(for: role).weight.other
        var w = Worst(), beat = m.startBeat
        while beat <= m.startBeat + m.beats + 1e-9 {
            let p = solver.pose(sequence: seq, atBeat: beat, role: role)
            let liftL = p.leftFoot.y - ankle, liftR = p.rightFoot.y - ankle
            for free in Foot.allCases {
                let (lf, ls) = free == .left ? (liftL, liftR) : (liftR, liftL)
                let slides = lf <= Self.onFloor && free == moving
                guard lf > Self.onFloor || slides, ls <= Self.onFloor else { continue }
                let g = drawn(seq, beat, role)
                let left = Volume(ankle: g.pose.leftFoot, yaw: g.pose.leftFootYaw, pitch: g.detail.leftFootPitch, ankleHeight: h)
                let right = Volume(ankle: g.pose.rightFoot, yaw: g.pose.rightFootYaw, pitch: g.detail.rightFootPitch, ankleHeight: h)
                let gap = -(free == .left ? right.deepest(left) : left.deepest(right))
                if gap < w.gap { w = Worst(gap: gap, beat: beat, lift: lf, free: free) }
            }
            beat += every
        }
        return w
    }

    /// The closest a low free foot comes to the standing foot during one movement of a bundled step on its own,
    /// for one role, sampled every `every` beat.
    func worst(_ step: Step, _ role: Role, movement: Int, every: Double = 0.01) -> Worst {
        let seq = CouplePoseSolverTests.single(step)
        let m = step.movements[movement]
        let ankle = solver.dimensions.ankleHeight
        var w = Worst(), beat = m.startBeat
        while beat <= m.startBeat + m.beats + 1e-9 {
            let p = solver.pose(sequence: seq, atBeat: beat, role: role)
            let liftL = p.leftFoot.y - ankle, liftR = p.rightFoot.y - ankle
            for free in Foot.allCases {
                let (lf, ls) = free == .left ? (liftL, liftR) : (liftR, liftL)
                guard lf > Self.onFloor, lf < Self.low, ls <= Self.onFloor else { continue }
                let a = Self.centreline(p.leftFoot, p.leftFootYaw), b = Self.centreline(p.rightFoot, p.rightFootYaw)
                let gap = PoseDetail.segmentDistance(a.0, a.1, b.0, b.1)
                if gap < w.gap { w = Worst(gap: gap, beat: beat, lift: lf, free: free) }
            }
            beat += every
        }
        return w
    }

    static func f(_ x: Double, _ n: Int = 3) -> String { String(format: "%.\(n)f", x) }

    static func key(_ id: String, _ role: Role, _ movement: Int) -> String { "\(id) \(role) \(movement)" }

    /// Movements whose free foot passes through the standing foot today, by figure, role and movement index, with
    /// how deep, in metres, the free foot's centreline goes into the standing foot in 3D (DG-166, round 12; the
    /// floor plan gaps before it were measured after the solver's move aside, DG-138, 2026-12-04). Every one of the
    /// 77 rows the floor plan held is still inside the standing foot in 3D, 0.010 to 0.042 m, and no other movement
    /// is. They come from the solver's swing
    /// path and from charted crosses, pivots and closes, not from an authored via: see agent-notes/content-r5.md.
    /// Round 11 took out the 11 whose marks lie on one side of the standing foot and that the solver now routes
    /// in beside the standing ankle and out again (`CouplePoseSolver.BesideRoute`, agent-notes/solver-r11.md), then
    /// the 11 leader pivots whose free foot stays collected beside the standing ankle while it turns. Round 12 took out
    /// 4 more that the route now takes by a point beside the standing toe or squared up to the standing foot
    /// (agent-notes/solver-r12.md), and the 5 ochos rows, whose pivot now lasts until the free foot comes in beside
    /// the standing ankle (`CouplePoseSolver.latePivot`). When the giros went to four steps a turn (DG-60, 4e7b63c)
    /// their rows 5 to 8 went with the movements, and tango.giro.left follower 4 now passes. Uncrossing the leader's
    /// feet on count 3 of the basic eight and the baldosas (DG-62, 3fc53b0) cleared their leader 2 rows.
    static let throughToday: [String: Double] = [
        "ballroom.tango.back.corte leader 2": 0.037, // beat 3.54 sole 0.022 up, free foot pitched 4.9, deepest -0.044 along it
        "ballroom.tango.back.corte leader 3": 0.033, // beat 4.86 sole 0.023 up, free foot pitched 0.0, deepest -0.050 along it
        "ballroom.tango.back.corte follower 1": 0.022, // beat 2.52 sole 0.023 up, free foot pitched -9.5, deepest -0.050 along it
        "ballroom.tango.back.corte follower 2": 0.033, // beat 3.45 sole 0.024 up, free foot pitched -10.8, deepest 0.081 along it
        "ballroom.tango.five.step follower 7": 0.028, // beat 9.47 sole 0.025 up, free foot pitched -5.7, deepest 0.069 along it
        "ballroom.tango.open.reverse.turn leader 0": 0.018, // beat 0.56 sole 0.020 up, free foot pitched 10.9, deepest -0.050 along it
        "ballroom.tango.open.reverse.turn leader 1": 0.038, // beat 1.41 sole 0.022 up, free foot pitched -16.8, deepest 0.119 along it
        "ballroom.tango.open.reverse.turn leader 2": 0.042, // beat 3.09 sole 0.021 up, free foot pitched -10.3, deepest 0.069 along it
        "ballroom.tango.open.reverse.turn leader 3": 0.036, // beat 4.39 sole 0.020 up, free foot pitched 6.7, deepest -0.050 along it
        "ballroom.tango.open.reverse.turn leader 4": 0.037, // beat 5.51 sole 0.024 up, free foot pitched 6.1, deepest -0.038 along it
        "ballroom.tango.open.reverse.turn leader 5": 0.030, // beat 6.89 sole 0.024 up, free foot pitched -6.3, deepest -0.050 along it
        "ballroom.tango.open.reverse.turn follower 0": 0.021, // beat 0.56 sole 0.020 up, free foot pitched -10.9, deepest 0.169 along it
        "ballroom.tango.open.reverse.turn follower 1": 0.034, // beat 1.47 sole 0.025 up, free foot pitched 7.7, deepest -0.050 along it
        "ballroom.tango.open.reverse.turn follower 3": 0.030, // beat 4.54 sole 0.022 up, free foot pitched 4.9, deepest -0.050 along it
        "ballroom.tango.open.reverse.turn follower 4": 0.033, // beat 5.37 sole 0.017 up, free foot pitched -9.8, deepest 0.081 along it
        "ballroom.tango.promenade leader 0": 0.021, // beat 0.58 sole 0.017 up, free foot pitched 11.6, deepest -0.050 along it
        "ballroom.tango.promenade leader 1": 0.029, // beat 1.33 sole 0.011 up, free foot pitched -21.5, deepest 0.138 along it
        "ballroom.tango.promenade leader 4": 0.030, // beat 5.46 sole 0.025 up, free foot pitched -1.1, deepest 0.062 along it
        "ballroom.tango.promenade follower 0": 0.031, // beat 0.63 sole 0.010 up, free foot pitched -13.2, deepest 0.144 along it
        "ballroom.tango.promenade follower 1": 0.024, // beat 1.48 sole 0.025 up, free foot pitched -0.4, deepest 0.138 along it
        "ballroom.tango.promenade follower 3": 0.028, // beat 4.52 sole 0.023 up, free foot pitched 9.3, deepest -0.025 along it
        "ballroom.tango.promenade follower 4": 0.033, // beat 5.46 sole 0.025 up, free foot pitched -15.1, deepest 0.088 along it
        "ballroom.tango.side.step leader 2": 0.019, // beat 3.11 sole 0.020 up, free foot pitched 0.0, deepest -0.031 along it
        "ballroom.tango.side.step leader 3": 0.027, // beat 4.70 sole 0.014 up, free foot pitched -7.3, deepest 0.162 along it
        "ballroom.tango.walks leader 3": 0.036, // beat 5.26 sole 0.003 up, free foot pitched -24.2, deepest 0.094 along it
        "ballroom.tango.walks leader 6": 0.030, // beat 9.46 sole 0.025 up, free foot pitched -1.1, deepest 0.062 along it
        "ballroom.tango.walks follower 3": 0.026, // beat 5.42 sole 0.023 up, free foot pitched 4.4, deepest 0.088 along it
        "ballroom.tango.walks follower 5": 0.028, // beat 8.52 sole 0.023 up, free foot pitched 9.3, deepest -0.025 along it
        "ballroom.tango.walks follower 6": 0.033, // beat 9.46 sole 0.025 up, free foot pitched -15.1, deepest 0.088 along it
        "tango.basic8 follower 4": 0.028, // beat 9.45 sole 0.006 up, free foot pitched -14.9, deepest 0.000 along it
        "tango.basic8 follower 6": 0.031, // beat 13.02 sole 0.010 up, free foot pitched 2.4, deepest -0.050 along it
        "tango.cruzada follower 2": 0.034, // beat 5.48 sole 0.005 up, free foot pitched -11.7, deepest -0.050 along it
        "tango.cruzada follower 3": 0.027, // beat 6.90 sole 0.010 up, free foot pitched 3.5, deepest 0.056 along it
        "tango.giro.left follower 0": 0.024, // beat 0.71 sole 0.008 up, free foot pitched -6.9, deepest -0.050 along it
        "tango.giro.left follower 1": 0.027, // beat 2.80 sole 0.009 up, free foot pitched -3.7, deepest -0.050 along it
        "tango.giro.left follower 2": 0.035, // beat 5.11 sole 0.010 up, free foot pitched -10.8, deepest -0.050 along it
        "tango.giro.left follower 3": 0.028, // beat 6.40 sole 0.009 up, free foot pitched -3.7, deepest -0.050 along it
        "tango.giro.right follower 1": 0.030, // beat 3.12 sole 0.010 up, free foot pitched -12.6, deepest -0.044 along it
        "tango.giro.right follower 2": 0.026, // beat 4.82 sole 0.009 up, free foot pitched -4.2, deepest -0.044 along it
        "tango.giro.right follower 3": 0.034, // beat 6.55 sole 0.010 up, free foot pitched -10.6, deepest -0.050 along it
        "tango.giro.right follower 4": 0.033, // beat 7.66 sole 0.008 up, free foot pitched 0.4, deepest -0.044 along it
        "tango.media.luna follower 0": 0.028, // beat 0.40 sole 0.009 up, free foot pitched -8.2, deepest -0.050 along it
        "tango.media.luna follower 1": 0.032, // beat 1.36 sole 0.008 up, free foot pitched -1.8, deepest -0.044 along it
        "tango.media.luna follower 2": 0.031, // beat 3.25 sole 0.009 up, free foot pitched -13.1, deepest 0.094 along it
        "tango.media.luna follower 4": 0.034, // beat 5.38 sole 0.009 up, free foot pitched 0.0, deepest -0.050 along it
        "tango.media.luna follower 5": 0.028, // beat 6.56 sole 0.010 up, free foot pitched -12.6, deepest 0.006 along it
        "tango.media.luna follower 6": 0.034, // beat 7.58 sole 0.009 up, free foot pitched 1.3, deepest -0.050 along it
        "tango.ocho.milonguero follower 2": 0.035, // beat 3.24 sole 0.009 up, free foot pitched 0.0, deepest 0.069 along it
        "tango.ocho.milonguero follower 7": 0.028, // beat 12.80 sole 0.009 up, free foot pitched -8.2, deepest -0.050 along it
        "tango.parada follower 0": 0.034, // beat 0.96 sole 0.010 up, free foot pitched 0.0, deepest -0.050 along it
        "tango.parada follower 2": 0.034, // beat 4.69 sole 0.007 up, free foot pitched -0.4, deepest 0.062 along it
        "tango.parada follower 4": 0.034, // beat 6.88 sole 0.010 up, free foot pitched 0.0, deepest -0.050 along it
        "tango.parada follower 5": 0.034, // beat 9.19 sole 0.009 up, free foot pitched 0.0, deepest -0.050 along it
        "tango.sacada follower 2": 0.034, // beat 5.19 sole 0.009 up, free foot pitched -2.2, deepest 0.075 along it
        "tango.sacada follower 5": 0.034, // beat 8.77 sole 0.009 up, free foot pitched 0.0, deepest -0.050 along it
        "tango.sacada follower 6": 0.035, // beat 11.17 sole 0.009 up, free foot pitched 0.0, deepest 0.075 along it
        "tango.salida.cruzada follower 5": 0.028, // beat 9.27 sole 0.008 up, free foot pitched -13.4, deepest 0.000 along it
        "tango.salida.cruzada follower 7": 0.031, // beat 13.02 sole 0.010 up, free foot pitched 2.4, deepest -0.050 along it
        "tango.sanguchito leader 2": 0.023, // beat 4.31 sole 0.007 up, free foot pitched 0.0, deepest 0.150 along it
        "tango.sanguchito leader 3": 0.023, // beat 5.84 sole 0.002 up, free foot pitched 0.0, deepest 0.181 along it
        "tango.sanguchito leader 4": 0.041, // beat 6.79 sole 0.009 up, free foot pitched -17.3, deepest 0.088 along it
        "tango.sanguchito follower 0": 0.033, // beat 1.32 sole 0.008 up, free foot pitched 0.0, deepest -0.050 along it
        "tango.sanguchito follower 1": 0.032, // beat 2.31 sole 0.002 up, free foot pitched -1.7, deepest 0.056 along it
        "tango.sanguchito follower 6": 0.034, // beat 9.54 sole 0.010 up, free foot pitched 0.0, deepest -0.050 along it
        "tango.sanguchito follower 7": 0.010, // beat 10.83 sole 0.009 up, free foot pitched -8.4, deepest 0.100 along it
        // vals.ochos.back (DG-40, content-r9) is tango.ochos.back's marks on the ones of each bar, so it holds the
        // same three crosses; added, not fixed, with the DG-138 crosses (agent-notes/content-r9.md).
        "vals.turn follower 0": 0.033, // beat 0.50 sole 0.010 up, free foot pitched 0.0, deepest 0.062 along it
        "vals.turn follower 1": 0.033, // beat 1.64 sole 0.007 up, free foot pitched 0.0, deepest -0.044 along it
        "vals.turn follower 2": 0.031, // beat 5.02 sole 0.007 up, free foot pitched -14.6, deepest 0.088 along it
        "vals.turn follower 3": 0.032, // beat 6.97 sole 0.007 up, free foot pitched 6.0, deepest -0.044 along it
        "vals.turn follower 4": 0.031, // beat 9.67 sole 0.007 up, free foot pitched -14.5, deepest 0.088 along it
        "vals.turn follower 5": 0.032, // beat 10.64 sole 0.007 up, free foot pitched 6.1, deepest -0.044 along it
        "vals.turn follower 6": 0.031, // beat 14.02 sole 0.007 up, free foot pitched -14.6, deepest 0.088 along it
        "vals.turn follower 7": 0.032, // beat 15.64 sole 0.007 up, free foot pitched 6.1, deepest -0.044 along it
    ]

    @Test func freeFootPassesBesideTheStandingFoot() {
        let steps = CouplePoseSolverTests.library.sorted { $0.id < $1.id }
        #expect(steps.count >= 20)
        var seen = Set<String>(), closest = (gap: Double.infinity, at: "")
        for step in steps {
            for role in Role.allCases {
                for i in step.movements.indices {
                    let w = worstDrawn(step, role, movement: i)
                    guard w.gap.isFinite else { continue }
                    let k = Self.key(step.id, role, i)
                    seen.insert(k)
                    let message: Comment = "\(k): free \(w.free) foot \(Self.f(-w.gap)) m into the standing foot at beat \(Self.f(w.beat, 2)), sole \(Self.f(w.lift)) m up"
                    if Self.throughToday[k] != nil {
                        // DEFER(DG-138): the 73 movements held here, one TODO item for the whole table.
                        withKnownIssue("\(k) passes through the standing foot from its marks") {
                            #expect(w.gap >= 0, message)
                        }
                    } else {
                        #expect(w.gap >= 0, message)
                        if w.gap < closest.gap { closest = (w.gap, "\(k) beat \(Self.f(w.beat, 2))") }
                    }
                }
            }
        }
        #expect(Set(Self.throughToday.keys).isSubset(of: seen))
        print("OWN-FEET-3D \(seen.count) movements, \(Self.throughToday.count) held; closest clear \(Self.f(closest.gap)) m outside at \(closest.at)")
    }

    /// DG-127: the side step's rock turn step 6 (his left, beat 11 to 12). Without a via his left brushes past his
    /// right heel at 0.059 m; the 5985ff7 via, on the far side of his right foot, swung it round behind that heel to
    /// 0.000 m. The near side via in author_steps_ballroom.py (ROCK6_VIA_FROM_RIGHT) passes at 0.065 m.
    @Test func sideStepRockSixPassesBesideHisRightHeel() throws {
        let step = try #require(CouplePoseSolverTests.library.first { $0.id == "ballroom.tango.side.step" })
        let i = try #require(step.movements.firstIndex { abs($0.startBeat - 11) < 1e-9 }, "a movement starts on beat 11")
        let w = worst(step, .leader, movement: i)
        print("OWN-FEET side step rock 6 leader \(Self.f(w.gap)) m at beat \(Self.f(w.beat, 2)), free \(w.free) lift \(Self.f(w.lift))")
        #expect(w.gap >= Self.minimumGap,
                "side step rock 6: his free \(w.free) \(Self.f(w.gap)) m from his standing foot at beat \(Self.f(w.beat, 2))")
    }
}
