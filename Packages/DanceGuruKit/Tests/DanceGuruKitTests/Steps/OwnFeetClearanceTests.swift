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
/// The check is per movement, so one bad step cannot hide behind another in the same figure. Movements that already
/// pass through the standing foot from their marks and the solver's straight swing are held as known issues
/// (`throughToday`), each with the gap measured at da02c23 on 2026-12-04 (agent-notes/content-r5.md). A held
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
    /// the centreline gap measured when the list was made (da02c23, 2026-12-04). They come from the solver's swing
    /// path and from charted crosses, pivots and closes, not from an authored via: see agent-notes/content-r5.md.
    static let throughToday: [String: Double] = [
        "ballroom.tango.back.corte leader 1": 0.008, // beat 2.73 free right lift 0.003
        "ballroom.tango.back.corte leader 2": 0.000, // beat 3.58 free left lift 0.021
        "ballroom.tango.back.corte leader 3": 0.001, // beat 4.84 free right lift 0.024
        "ballroom.tango.back.corte follower 1": 0.000, // beat 2.54 free left lift 0.023
        "ballroom.tango.back.corte follower 2": 0.000, // beat 3.46 free right lift 0.025
        "ballroom.tango.open.reverse.turn leader 0": 0.000, // beat 0.73 free left lift 0.003
        "ballroom.tango.open.reverse.turn leader 1": 0.000, // beat 1.43 free right lift 0.024
        "ballroom.tango.open.reverse.turn leader 2": 0.000, // beat 3.09 free left lift 0.023
        "ballroom.tango.open.reverse.turn leader 3": 0.002, // beat 4.38 free right lift 0.021
        "ballroom.tango.open.reverse.turn leader 4": 0.000, // beat 5.50 free left lift 0.025
        "ballroom.tango.open.reverse.turn leader 5": 0.000, // beat 6.85 free right lift 0.024
        "ballroom.tango.open.reverse.turn follower 0": 0.011, // beat 0.63 free right lift 0.016
        "ballroom.tango.open.reverse.turn follower 1": 0.000, // beat 1.47 free left lift 0.025
        "ballroom.tango.open.reverse.turn follower 2": 0.011, // beat 2.73 free right lift 0.020
        "ballroom.tango.open.reverse.turn follower 3": 0.000, // beat 4.57 free left lift 0.021
        "ballroom.tango.open.reverse.turn follower 4": 0.000, // beat 5.37 free right lift 0.021
        "ballroom.tango.promenade leader 0": 0.000, // beat 0.73 free left lift 0.003
        "ballroom.tango.promenade leader 1": 0.000, // beat 1.22 free right lift 0.003
        "ballroom.tango.promenade leader 3": 0.007, // beat 4.56 free right lift 0.022
        "ballroom.tango.promenade leader 4": 0.001, // beat 5.47 free left lift 0.025
        "ballroom.tango.promenade follower 0": 0.000, // beat 0.73 free right lift 0.003
        "ballroom.tango.promenade follower 1": 0.000, // beat 1.43 free left lift 0.024
        "ballroom.tango.promenade follower 2": 0.044, // beat 2.56 free right lift 0.011
        "ballroom.tango.promenade follower 3": 0.005, // beat 4.52 free left lift 0.024
        "ballroom.tango.promenade follower 4": 0.000, // beat 5.47 free right lift 0.025
        "ballroom.tango.rock.turn leader 0": 0.012, // beat 1.26 free left lift 0.016
        "ballroom.tango.rock.turn leader 1": 0.019, // beat 2.58 free right lift 0.012
        "ballroom.tango.rock.turn leader 2": 0.017, // beat 4.42 free left lift 0.024
        "ballroom.tango.rock.turn follower 0": 0.012, // beat 1.26 free right lift 0.016
        "ballroom.tango.rock.turn follower 1": 0.013, // beat 2.59 free left lift 0.013
        "ballroom.tango.rock.turn follower 3": 0.039, // beat 5.38 free left lift 0.021
        "ballroom.tango.rock.turn follower 6": 0.043, // beat 9.34 free right lift 0.018
        "ballroom.tango.side.step leader 0": 0.005, // beat 0.62 free left lift 0.017
        "ballroom.tango.side.step leader 1": 0.000, // beat 1.43 free right lift 0.024
        "ballroom.tango.side.step leader 2": 0.000, // beat 3.27 free left lift 0.015
        "ballroom.tango.side.step leader 3": 0.000, // beat 4.65 free right lift 0.016
        "ballroom.tango.side.step leader 4": 0.027, // beat 6.45 free left lift 0.025
        "ballroom.tango.side.step follower 0": 0.033, // beat 0.60 free right lift 0.019
        "ballroom.tango.side.step follower 1": 0.012, // beat 1.37 free left lift 0.021
        "ballroom.tango.side.step follower 2": 0.029, // beat 3.23 free right lift 0.017
        "ballroom.tango.side.step follower 3": 0.016, // beat 4.61 free left lift 0.014
        "ballroom.tango.side.step follower 5": 0.038, // beat 7.38 free left lift 0.021
        "ballroom.tango.side.step follower 8": 0.043, // beat 11.34 free right lift 0.018
        "ballroom.tango.walks leader 0": 0.045, // beat 1.31 free left lift 0.013
        "ballroom.tango.walks leader 1": 0.000, // beat 3.13 free right lift 0.022
        "ballroom.tango.walks leader 2": 0.001, // beat 4.73 free left lift 0.003
        "ballroom.tango.walks leader 3": 0.001, // beat 5.22 free right lift 0.003
        "ballroom.tango.walks leader 5": 0.006, // beat 8.56 free right lift 0.022
        "ballroom.tango.walks leader 6": 0.000, // beat 9.47 free left lift 0.025
        "ballroom.tango.walks follower 0": 0.029, // beat 1.28 free right lift 0.015
        "ballroom.tango.walks follower 1": 0.000, // beat 3.03 free left lift 0.024
        "ballroom.tango.walks follower 2": 0.001, // beat 4.73 free right lift 0.003
        "ballroom.tango.walks follower 3": 0.000, // beat 5.29 free left lift 0.012
        "ballroom.tango.walks follower 5": 0.005, // beat 8.52 free left lift 0.024
        "ballroom.tango.walks follower 6": 0.000, // beat 9.46 free right lift 0.025
        "tango.baldosa leader 2": 0.001, // beat 5.25 free right lift 0.009
        "tango.baldosa leader 3": 0.000, // beat 6.59 free left lift 0.008
        "tango.baldosa leader 4": 0.000, // beat 8.90 free right lift 0.010
        "tango.basic8 leader 2": 0.001, // beat 5.25 free right lift 0.009
        "tango.basic8 leader 3": 0.001, // beat 6.61 free left lift 0.008
        "tango.basic8 leader 4": 0.004, // beat 8.65 free right lift 0.009
        "tango.basic8 follower 4": 0.001, // beat 9.42 free left lift 0.008
        "tango.basic8 follower 5": 0.001, // beat 11.20 free right lift 0.010
        "tango.basic8 follower 6": 0.000, // beat 12.97 free left lift 0.010
        "tango.cruzada follower 2": 0.000, // beat 5.51 free left lift 0.007
        "tango.cruzada follower 3": 0.000, // beat 6.83 free right lift 0.010
        "tango.giro.left follower 0": 0.000, // beat 0.89 free left lift 0.010
        "tango.giro.left follower 1": 0.000, // beat 2.36 free right lift 0.005
        "tango.giro.left follower 2": 0.000, // beat 5.15 free left lift 0.010
        "tango.giro.left follower 3": 0.000, // beat 6.36 free right lift 0.005
        "tango.giro.left follower 4": 0.000, // beat 9.28 free left lift 0.009
        "tango.giro.left follower 5": 0.000, // beat 10.37 free right lift 0.005
        "tango.giro.left follower 6": 0.000, // beat 13.15 free left lift 0.010
        "tango.giro.left follower 7": 0.000, // beat 14.19 free right lift 0.006
        "tango.giro.right leader 0": 0.000, // beat 0.69 free right lift 0.009
        "tango.giro.right leader 1": 0.000, // beat 2.98 free right lift 0.010
        "tango.giro.right leader 2": 0.000, // beat 4.47 free right lift 0.007
        "tango.giro.right leader 3": 0.000, // beat 6.97 free right lift 0.010
        "tango.giro.right leader 4": 0.000, // beat 8.46 free right lift 0.007
        "tango.giro.right leader 5": 0.000, // beat 10.52 free right lift 0.007
        "tango.giro.right leader 6": 0.000, // beat 12.58 free right lift 0.008
        "tango.giro.right leader 7": 0.000, // beat 14.26 free right lift 0.007
        "tango.giro.right follower 1": 0.000, // beat 3.13 free right lift 0.010
        "tango.giro.right follower 2": 0.000, // beat 4.42 free left lift 0.006
        "tango.giro.right follower 3": 0.000, // beat 7.18 free right lift 0.010
        "tango.giro.right follower 4": 0.000, // beat 8.45 free left lift 0.006
        "tango.giro.right follower 5": 0.000, // beat 11.17 free right lift 0.010
        "tango.giro.right follower 6": 0.000, // beat 12.42 free left lift 0.006
        "tango.giro.right follower 7": 0.000, // beat 14.59 free right lift 0.010
        "tango.giro.right follower 8": 0.003, // beat 15.54 free left lift 0.010
        "tango.media.luna leader 0": 0.041, // beat 0.39 free right lift 0.009
        "tango.media.luna leader 1": 0.041, // beat 1.39 free right lift 0.009
        "tango.media.luna leader 2": 0.041, // beat 2.78 free right lift 0.009
        "tango.media.luna leader 3": 0.000, // beat 4.49 free right lift 0.010
        "tango.media.luna leader 4": 0.000, // beat 5.20 free right lift 0.006
        "tango.media.luna leader 5": 0.000, // beat 6.18 free right lift 0.005
        "tango.media.luna follower 0": 0.000, // beat 0.25 free left lift 0.007
        "tango.media.luna follower 1": 0.000, // beat 1.20 free right lift 0.006
        "tango.media.luna follower 2": 0.000, // beat 2.98 free left lift 0.010
        "tango.media.luna follower 4": 0.000, // beat 5.24 free left lift 0.007
        "tango.media.luna follower 5": 0.000, // beat 6.54 free right lift 0.010
        "tango.media.luna follower 6": 0.003, // beat 7.61 free left lift 0.009
        "tango.ocho.cortado follower 0": 0.034, // beat 0.59 free left lift 0.008
        "tango.ocho.cortado follower 2": 0.000, // beat 4.51 free left lift 0.007
        "tango.ocho.milonguero follower 2": 0.000, // beat 3.24 free right lift 0.009
        "tango.ocho.milonguero follower 3": 0.001, // beat 4.67 free left lift 0.009
        "tango.ocho.milonguero follower 4": 0.001, // beat 6.67 free right lift 0.009
        "tango.ocho.milonguero follower 5": 0.001, // beat 8.67 free left lift 0.009
        "tango.ocho.milonguero follower 7": 0.001, // beat 12.74 free right lift 0.009
        "tango.ochos.back follower 0": 0.000, // beat 0.45 free left lift 0.006
        "tango.ochos.back follower 1": 0.000, // beat 2.80 free right lift 0.010
        "tango.ochos.back follower 2": 0.000, // beat 4.66 free left lift 0.009
        "tango.ochos.back follower 3": 0.028, // beat 7.32 free right lift 0.009
        "tango.ochos.forward follower 0": 0.034, // beat 0.61 free left lift 0.008
        "tango.ochos.forward follower 1": 0.012, // beat 3.06 free right lift 0.010
        "tango.ochos.forward follower 2": 0.000, // beat 4.84 free left lift 0.010
        "tango.parada follower 0": 0.000, // beat 0.97 free left lift 0.010
        "tango.parada follower 1": 0.000, // beat 2.36 free right lift 0.005
        "tango.parada follower 2": 0.000, // beat 4.43 free left lift 0.010
        "tango.parada follower 4": 0.000, // beat 6.92 free left lift 0.010
        "tango.parada follower 5": 0.000, // beat 8.94 free right lift 0.010
        "tango.sacada follower 1": 0.000, // beat 2.92 free right lift 0.010
        "tango.sacada follower 2": 0.000, // beat 4.61 free left lift 0.008
        "tango.sacada follower 5": 0.001, // beat 8.77 free left lift 0.009
        "tango.sacada follower 6": 0.000, // beat 11.06 free right lift 0.010
        "tango.salida.cruzada follower 5": 0.001, // beat 9.29 free left lift 0.009
        "tango.salida.cruzada follower 6": 0.001, // beat 11.25 free right lift 0.009
        "tango.salida.cruzada follower 7": 0.000, // beat 12.97 free left lift 0.010
        "tango.sanguchito leader 2": 0.000, // beat 4.36 free right lift 0.009
        "tango.sanguchito leader 3": 0.000, // beat 5.87 free left lift 0.004
        "tango.sanguchito leader 4": 0.000, // beat 6.24 free right lift 0.004
        "tango.sanguchito leader 7": 0.000, // beat 11.03 free left lift 0.010
        "tango.sanguchito leader 8": 0.031, // beat 13.08 free right lift 0.010
        "tango.sanguchito follower 0": 0.000, // beat 1.51 free left lift 0.007
        "tango.sanguchito follower 1": 0.000, // beat 2.13 free right lift 0.002
        "tango.sanguchito follower 5": 0.026, // beat 8.07 free right lift 0.002
        "tango.sanguchito follower 6": 0.000, // beat 9.49 free right lift 0.010
        "tango.sanguchito follower 7": 0.000, // beat 10.65 free left lift 0.009
        "vals.turn follower 0": 0.000, // beat 0.49 free left lift 0.010
        "vals.turn follower 1": 0.000, // beat 1.40 free right lift 0.006
        "vals.turn follower 2": 0.000, // beat 4.67 free left lift 0.010
        "vals.turn follower 3": 0.000, // beat 6.54 free right lift 0.005
        "vals.turn follower 4": 0.000, // beat 9.64 free left lift 0.009
        "vals.turn follower 5": 0.000, // beat 10.37 free right lift 0.005
        "vals.turn follower 6": 0.000, // beat 14.02 free left lift 0.009
        "vals.turn follower 7": 0.000, // beat 15.38 free right lift 0.006
    ]

    @Test func freeFootPassesBesideTheStandingFoot() {
        let steps = CouplePoseSolverTests.library.sorted { $0.id < $1.id }
        #expect(steps.count >= 20)
        var seen = Set<String>()
        for step in steps {
            for role in Role.allCases {
                for i in step.movements.indices {
                    let w = worst(step, role, movement: i)
                    guard w.gap.isFinite else { continue }
                    let k = Self.key(step.id, role, i)
                    seen.insert(k)
                    let message: Comment = "\(k): free \(w.free) foot \(Self.f(w.gap)) m from the standing foot at beat \(Self.f(w.beat, 2)), sole \(Self.f(w.lift)) m up"
                    if Self.throughToday[k] != nil {
                        // DEFER(DG-138): the 146 movements held here, one TODO item for the whole table.
                        withKnownIssue("\(k) passes through the standing foot from its marks") {
                            #expect(w.gap >= Self.minimumGap, message)
                        }
                    } else {
                        #expect(w.gap >= Self.minimumGap, message)
                    }
                }
            }
        }
        #expect(Set(Self.throughToday.keys).isSubset(of: seen))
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
