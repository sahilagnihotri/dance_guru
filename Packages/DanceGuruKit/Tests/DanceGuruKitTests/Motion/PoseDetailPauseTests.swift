import Foundation
import Testing
@testable import DanceGuruKit

/// Pose detail limits named in DG-121 (agent-notes/pose-detail.md, known limits): a released heel through a
/// pause, and the partner clearance bisection changing the shown pitch between frames.
@Suite("Pose detail through pauses and clearance")
struct PoseDetailPauseTests {
    let solver = CouplePoseSolver()

    /// A pause settles the feet: in every movement where a dancer keeps the weight and the free foot does
    /// not travel, both feet are flat (within 0.5 degree) from `flattenBeats` (0.5 beat) after it starts, as
    /// a led foot flattens after landing. Generated sequences of every style on seeds 1 to 7. Before, the
    /// free foot's released heel eased down on the foot clock across the whole pause: the ballroom tango
    /// pause held -25 degrees untouched for 0.4 beat and lowered it only by beat 1.5, and a 3 beat vals pause
    /// lowered its -20 only by beat 2.25.
    @Test func releasedHeelSettlesInAPause() throws {
        var worst = (0.0, ""), pauses = 0, released = 0
        for style in Style.allCases {
            for seed in 1...7 {
                let seq = try SequenceGenerator.generate(
                    SequenceRequest(style: style, level: .advanced, phrases: 4, seed: UInt64(seed)),
                    library: CouplePoseSolverTests.library)
                for placed in seq.placed {
                    var before = placed.step.start
                    for m in placed.step.movements {
                        defer { before = m.end }
                        for role in Role.allCases {
                            let from = before.pose(for: role), to = m.end.pose(for: role), free = from.weight.other
                            guard to.weight == from.weight,
                                  StepValidator.distance(from.placement(free).pos, to.placement(free).pos)
                                    < PoseDetail.strideMetres else { continue }
                            pauses += 1
                            let start = placed.startBeat + m.startBeat
                            if abs(PoseDetail.at(sequence: seq, atBeat: start, role: role).pitch(free)) > 5 {
                                released += 1
                            }
                            var beat = start + PoseDetail.flattenBeats
                            while beat < start + m.beats - 1e-6 {
                                let detail = PoseDetail.at(sequence: seq, atBeat: beat, role: role)
                                for foot in Foot.allCases where abs(detail.pitch(foot)) > worst.0 {
                                    worst = (abs(detail.pitch(foot)), "\(style) seed \(seed) \(placed.step.id) \(role) "
                                             + "\(foot) at beat \(beat), \(beat - start) into the pause")
                                }
                                beat += 0.05
                            }
                        }
                    }
                }
            }
        }
        print("PAUSE-SETTLE \(pauses) pauses, \(released) start with a released foot, worst pitch after half a beat "
              + "\(FeetMotionTests.f3(worst.0)) degrees \(worst.1)")
        #expect(released >= 20, "too few pauses after a released heel")
        #expect(worst.0 <= 0.5, "pitch \(worst.0) degrees in a pause, \(worst.1)")
    }

    /// The pair grounding's clearance bisection (`PoseDetail.grounded(leader:...)`) scales both partners'
    /// pitches by one shared fraction wherever their legs would come within 6 cm. It engages most in the
    /// Argentine styles (622 frames on the mannequin in tango, seeds 1 to 7, 2026-12-04), which
    /// `ballroomGroundingNeverJumps` does not cover, and it used to be checked only every 0.05 beat.
    /// Measured every 0.01 beat on generated
    /// Argentine sequences, seeds 1 to 7, mannequin legs: the shown pitch changes by no more than the 3
    /// degrees `pitchNeverJumps` allows the asked pitch, so engaging the bisection never snaps a foot.
    @Test(arguments: [Style.tango, .milonga, .vals])
    func clearanceNeverSnapsTheShownPitch(style: Style) throws {
        let d = solver.dimensions
        let legs = PoseDetail.Legs(foot: FootShape(ankleHeight: d.ankleHeight), thigh: d.thigh, shin: d.shin)
        var worst = (0.0, ""), reduced = 0
        for seed in 1...7 {
            let seq = try SequenceGenerator.generate(
                SequenceRequest(style: style, level: .advanced, phrases: 4, seed: UInt64(seed)),
                library: CouplePoseSolverTests.library)
            var last: [Double]?, beat = 0.0
            while beat <= seq.durationBeats + 1e-9 {
                let ld = PoseDetail.at(sequence: seq, atBeat: beat, role: .leader)
                let fd = PoseDetail.at(sequence: seq, atBeat: beat, role: .follower)
                let g = PoseDetail.grounded(
                    leader: solver.pose(sequence: seq, atBeat: beat, role: .leader), ld, legs: legs,
                    follower: solver.pose(sequence: seq, atBeat: beat, role: .follower), fd, legs: legs, style: seq.style)
                let shown = [g.leader.detail, g.follower.detail].flatMap { x in Foot.allCases.map { x.pitch($0) } }
                let asked = [ld, fd].flatMap { x in Foot.allCases.map { x.pitch($0) } }
                if zip(shown, asked).contains(where: { abs($0) < abs($1) - 0.5 }) { reduced += 1 }
                if let last {
                    for (i, (a, b)) in zip(last, shown).enumerated() where abs(b - a) > worst.0 {
                        worst = (abs(b - a), "seed \(seed) beat \(FeetMotionTests.f3(beat)) foot \(i)")
                    }
                }
                last = shown
                beat += 0.01
            }
        }
        print("CLEARANCE-PITCH \(style) worst shown change \(FeetMotionTests.f3(worst.0)) degrees per 0.01 beat "
              + "\(worst.1), \(reduced) frames reduced")
        if style == .tango { #expect(reduced > 100, "the bisection never engaged") }
        #expect(worst.0 <= 3, "\(style): shown pitch jumps \(worst.0) degrees, \(worst.1)")
    }
}
