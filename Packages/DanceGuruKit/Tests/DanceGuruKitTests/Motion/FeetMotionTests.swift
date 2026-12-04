import Foundation
import Testing
@testable import DanceGuruKit

/// How the feet move inside a movement, measured on the poses the solver gives for every bundled step on
/// its own, against teaching sources (DG-108, agent-notes/movement-audit.md and agent-notes/feet.md).
@Suite("Feet motion per style")
struct FeetMotionTests {
    let solver = CouplePoseSolver()

    /// One movement of one role, sampled every hundredth of its length.
    struct Track {
        var stepID: String
        var style: Style
        var index: Int
        var role: Role
        /// The moving foot's travel from mark to mark, metres.
        var travel: Double
        /// Moving ankle and standing ankle on the floor plan (x, -z), and the moving ankle's height
        /// above its resting height, at t = k / 100.
        var moving: [SIMD2<Double>]
        var standing: [SIMD2<Double>]
        var lift: [Double]
        var standingYaw: [Double]
        var pelvisHeight: [Double]
        /// The standing foot's turn from its start mark to its end mark, degrees.
        var pivot: Double
    }

    static let samples = 100

    func tracks() -> [Track] {
        var out: [Track] = []
        for step in CouplePoseSolverTests.library {
            let seq = CouplePoseSolverTests.single(step)
            for role in Role.allCases {
                var before = step.start
                for (index, m) in step.movements.enumerated() {
                    let from = before.pose(for: role), to = m.end.pose(for: role)
                    before = m.end
                    let movingFoot = from.weight.other
                    var track = Track(stepID: step.id, style: step.style, index: index, role: role,
                                      travel: StepValidator.distance(from.placement(movingFoot).pos,
                                                                     to.placement(movingFoot).pos),
                                      moving: [], standing: [], lift: [], standingYaw: [], pelvisHeight: [],
                                      pivot: CouplePoseSolver.wrap(to.placement(from.weight).angle
                                                                   - from.placement(from.weight).angle))
                    for k in 0...Self.samples {
                        // The last sample sits a hair inside the movement, so it is not the next one's start.
                        let t = min(Double(k) / Double(Self.samples), 1 - 1e-6)
                        let b = solver.pose(sequence: seq, atBeat: m.startBeat + t * m.beats, role: role)
                        let (mv, sd, yaw) = movingFoot == .left ? (b.leftFoot, b.rightFoot, b.rightFootYaw)
                                                                : (b.rightFoot, b.leftFoot, b.leftFootYaw)
                        track.moving.append(SIMD2(mv.x, -mv.z))
                        track.standing.append(SIMD2(sd.x, -sd.z))
                        track.lift.append(mv.y - solver.dimensions.ankleHeight)
                        track.standingYaw.append(yaw)
                        track.pelvisHeight.append(b.pelvis.y)
                    }
                    out.append(track)
                }
            }
        }
        return out
    }

    /// The fraction of the movement in which the moving foot goes faster than a fifth of its own peak
    /// speed over the floor (the audit's "moving fraction").
    static func movingFraction(_ track: Track) -> Double {
        let speeds = zip(track.moving, track.moving.dropFirst()).map { StepValidator.distance($0, $1) }
        guard let peak = speeds.max(), peak > 0 else { return 0 }
        return Double(speeds.filter { $0 > 0.2 * peak }.count) / Double(speeds.count)
    }

    static func f3(_ x: Double) -> String { String(format: "%.3f", x) }

    // MARK: rank 9, ballroom tango staccato

    /// Ballroom tango is staccato: "Take the step sharply and hold it", "step, delay the movement of the
    /// non-supporting foot, and then quickly take that second step"
    /// (https://www.rounddancing.net/dance/articles/tangogostop.html), and the feet "pick up and place onto
    /// the floor" (https://ballroomdancers.com/Dances/dance_overview.asp?Dance=ATA). So the moving foot
    /// waits, travels in at most half of the movement, and holds. The Argentine styles are not staccato
    /// and keep moving through most of the movement (the audit measured 0.68 for tango).
    @Test func ballroomTangoFootMovesSharplyThenHolds() {
        var ballroom: [Double] = [], argentine: [Double] = []
        for track in tracks() where track.travel > 0.001 {
            let fraction = Self.movingFraction(track)
            if track.style == .ballroomTango {
                ballroom.append(fraction)
                #expect(fraction <= 0.5, "\(track.stepID) m\(track.index) \(track.role): moving \(Self.f3(fraction))")
            } else {
                argentine.append(fraction)
            }
        }
        let mean = { (v: [Double]) in v.reduce(0, +) / Double(max(v.count, 1)) }
        print("FEET-STACCATO ballroom n \(ballroom.count) mean \(Self.f3(mean(ballroom))) max \(Self.f3(ballroom.max() ?? 0))"
              + " | argentine n \(argentine.count) mean \(Self.f3(mean(argentine))) min \(Self.f3(argentine.min() ?? 0))")
        #expect(ballroom.count > 30)
        // Argentine keeps its continuous walk: the moving foot is in motion for most of the movement.
        #expect(mean(argentine) > 0.6)
    }
}
